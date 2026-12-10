# jlesc llm.c: port of jlesc/openmp/llm.c/train_gpt2.c (MIT)
# The training driver (sampler and main); the model is in gpt2.jl.
include(joinpath(@__DIR__, "gpt2.jl"))
include(joinpath(@__DIR__, "timer.jl"))

const NB_STEPS = envint("NB_STEPS", 10)
"Steps folded into one taskgraph instance; must divide NB_STEPS."
const UNROLL = envint("UNROLL", 1)
NB_STEPS % UNROLL == 0 ||
    error("UNROLL must divide NB_STEPS: a shorter last taskgraph instance is a different graph and would not replay")
const NB_INSTANCES = NB_STEPS ÷ UNROLL
"TINYSHAKESPEARE or TINYSTORIES."
const DATASET = get(ENV, "DATASET", "TINYSHAKESPEARE")

function GET_NUM_CPUS()
    num_cpus = Cint(0)
    @pragma "omp parallel" begin
        num_cpus = omp_get_num_threads()
    end
    return num_cpus
end

# ----------------------------------------------------------------------------
# sampler (unused by the C main)

function random_u32(state::Base.RefValue{UInt64})::UInt32
    # xorshift rng: https://en.wikipedia.org/wiki/Xorshift#xorshift.2A
    state[] ⊻= state[] >> 12
    state[] ⊻= state[] << 25
    state[] ⊻= state[] >> 27
    return (state[] * 0x2545F4914F6CDD1D) >> 32
end

random_f32(state::Base.RefValue{UInt64}) = (random_u32(state) >> 8) / 16777216.0f0  # random float32 in [0,1)

function sample_mult(probabilities, probabilities_o::Int, n::Int, coin::Float32)
    # sample index from probabilities (they must sum to 1!)
    cdf = 0.0f0
    for i in 0:n-1
        cdf += probabilities[probabilities_o+i+1]
        coin < cdf && return i
    end
    return n - 1  # in case of rounding errors
end

# ----------------------------------------------------------------------------
# main training loop

function main(args::Vector{String})
    runtimes = zeros(NB_INSTANCES)
    tok_s = zeros(NB_INSTANCES)
    cpu_count = GET_NUM_CPUS()

    B = BATCH_SIZE
    T = SEQUENCE_SIZE
    @assert T % MT_SUBSIZE == 0

    model = gpt2_build_from_checkpoint(llmc_path("gpt2_124M.bin"))

    # build the DataLoaders from tokens files
    sets = if DATASET == "TINYSHAKESPEARE"
        ("dev/data/tinyshakespeare/tiny_shakespeare_train.bin", "dev/data/tinyshakespeare/tiny_shakespeare_val.bin")
    elseif DATASET == "TINYSTORIES"
        ("dev/data/tinystories/TinyStories_train.bin", "dev/data/tinystories/TinyStories_val.bin")
    else
        print(stderr, "Wrong training/validation dataset given\n")
        exit(1)
    end
    train_tokens, val_tokens = llmc_path.(sets)
    if !ispath(train_tokens) || !ispath(val_tokens)
        print(stderr, "Can't access to dataset\n")
        exit(1)
    end
    train_loader = dataloader_init(train_tokens, B, T, 0, 1, false)
    val_loader = dataloader_init(val_tokens, B, T, 0, 1, false)
    @printf(stderr, "train dataset num_batches: %d\n", train_loader.num_tokens ÷ (B * T))
    @printf(stderr, "val dataset num_batches: %d\n", val_loader.num_tokens ÷ (B * T))

    tokenizer = tokenizer_init(llmc_path("gpt2_tokenizer.bin"))
    mpi_cpu_count = cpu_count

    step = Int32[1]
    flush(stdout)

    # every buffer resident on the device: only the weights and first tokens go H2D, then per
    # iteration the new tokens H2D and the scalar loss D2H
    gpt2_allocate(model, B, T)
    params_memory = model.params_memory
    grads_memory = model.grads_memory
    m_memory = model.m_memory
    v_memory = model.v_memory
    acts_memory = model.acts_memory
    grads_acts_memory = model.grads_acts_memory
    model_inputs = model.inputs
    model_targets = model.targets
    mean_loss = model.mean_loss
    @pragma """omp target enter data map(to: params_memory, model_inputs, model_targets, step, mean_loss)
               map(alloc: grads_memory, m_memory, v_memory, acts_memory, grads_acts_memory)"""

    timers_init(2)  # with the TICK below, missing in the C (timer 1 is never initialized nor started)
    start = omp_get_wtime()
    timers_tick(1)

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            loader_inputs = train_loader.inputs
            loader_targets = train_loader.targets

            # ONE training step, the recorded body: it takes no step index (the step counter
            # lives on the device and is incremented inside gpt2_update)
            llmc_step = () -> begin
                @pragma """omp task replayable(USE_TASKGRAPH) shared(train_loader)
                           depend(iterator(i = 0:GRAN_TMP:B*T-1), out: loader_targets[i+1:i+GRAN_TMP])
                           depend(iterator(i = 0:GRAN_TMP:B*T-1), out: loader_inputs[i+1:i+GRAN_TMP])""" begin
                    dataloader_next_batch(train_loader)
                end
                gpt2_forward(model, loader_inputs, loader_targets, B, T)
                gpt2_zero_grad(model)
                gpt2_backward(model)
                gpt2_update(model, 1.0f-4, 0.9f0, 0.999f0, 1.0f-8, 0.0f0, step)
                return nothing
            end

            llmc_report = (inst, nstep) -> begin
                time_elapsed_it_s = timers_tock(1) / nstep
                tokens_per_seconds = BATCH_SIZE * SEQUENCE_SIZE / time_elapsed_it_s
                runtimes[inst+1] = time_elapsed_it_s
                tok_s[inst+1] = tokens_per_seconds
                @printf(stderr, "Step %d :\tIteration runtime : %0.1f ms, \t\t tokens/s : %0.1f, \t\t tokens/(s.cpus) : %0.2f, \t\t Loss : %f \t\t MFU : %0.2f %%\n",
                        (inst + 1) * nstep, time_elapsed_it_s * 1000, tokens_per_seconds,
                        tokens_per_seconds / mpi_cpu_count, mean_loss[1],
                        100 * gpt2_estimate_mfu(model, B * T, time_elapsed_it_s, mpi_cpu_count))
                flush(stdout)
                timers_tick(1)
                return nothing
            end

            # metrics of one taskgraph instance (`nstep` steps), outside the recorded region
            llmc_metrics = (inst, nstep) -> begin
                if INSTANCE_DRAINED
                    @pragma "omp target update from(mean_loss) depend(inout: mean_loss[1])"
                    llmc_report(inst, nstep)
                else
                    @pragma "omp target update from(mean_loss) nowait depend(inout: mean_loss[1])"
                    @pragma "omp task depend(in: mean_loss[1]) firstprivate(inst, nstep)" begin
                        llmc_report(inst, nstep)
                    end
                end
                return nothing
            end

            taskgraph_loop(llmc_step, UNROLL, done -> done < NB_STEPS, (inst, done) -> llmc_metrics(inst, UNROLL))
        end
    end

    # final D2H of the trained weights (and last loss), then release the device buffers
    @pragma "omp target update from(params_memory, mean_loss)"
    @pragma """omp target exit data map(release: params_memory, grads_memory, m_memory, v_memory, acts_memory,
                                                 grads_acts_memory, model_inputs, model_targets, step, mean_loss)"""

    end_ = omp_get_wtime()
    total_time = end_ - start
    @printf("Took %f s\n", total_time)

    # instance 0 records the graph and instance 1 is the first replay: the steady state starts at 2
    average_mask_offset = NB_INSTANCES > 2 ? 2 : 0
    if NB_INSTANCES > average_mask_offset
        average_runtime_s = 0.0
        average_tok_s = 0.0
        for i in average_mask_offset+1:NB_INSTANCES
            average_runtime_s += runtimes[i] / (NB_INSTANCES - average_mask_offset)
            average_tok_s += tok_s[i] / (NB_INSTANCES - average_mask_offset)
        end
        worldsize = 1
        @printf(stderr, "\n\nAverage runtime per iteration : \t%0.1f ms\n", average_runtime_s * 1000 / worldsize)
        @printf(stderr, "Average tokens/s : \t\t\t%0.1f toks/s\n", average_tok_s / worldsize)
        @printf(stderr, "Average tokens/(s.cpus) : \t\t%0.2f toks/(s.cpus)\n", average_tok_s / (mpi_cpu_count * worldsize))
        @printf(stderr, "Average MFU : \t\t\t\t%0.2f %%\n",
                100 * gpt2_estimate_mfu(model, B * T, average_runtime_s / worldsize, mpi_cpu_count))
    end

    dataloader_free(train_loader)
    dataloader_free(val_loader)

    application_time = omp_get_wtime()
    @printf(stderr, "Application total runtime : \t\t%0.1f ms\n\n", application_time * 1000)
    flush(stdout)
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
