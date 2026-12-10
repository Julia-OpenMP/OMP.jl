# jlesc llm.c: port of jlesc/openmp/llm.c/test_gpt2.c (MIT)
include(joinpath(@__DIR__, "gpt2.jl"))

# poor man's tensor checker
function check_tensor(a, a_o::Int, b, b_o::Int, n::Int, label::AbstractString)
    print_upto = 5
    ok = true
    maxdiff = 0.0f0
    tol = 2.0f-2
    @printf("%s\n", label)
    for i in 1:n
        diff = abs(a[a_o+i] - b[b_o+i])
        ok = ok && (diff <= tol)
        if diff > maxdiff
            maxdiff = diff
        end
        # pretty print the first few elements of each tensor
        if i <= print_upto
            print(diff <= tol ? "OK " : "NOT OK ")
            @printf("%f %f\n", a[a_o+i], b[b_o+i])
        end
    end
    if ok
        @printf("TENSOR OK, maxdiff = %e\n", maxdiff)
    else
        @printf("TENSOR NOT OK, maxdiff = %e\n", maxdiff)
    end
    return ok
end

function main(args::Vector{String})
    model = gpt2_build_from_checkpoint(llmc_path("gpt2_124M.bin"))

    C = model.config.channels
    V = model.config.vocab_size
    Vp = model.config.padded_vocab_size
    maxT = model.config.max_seq_len
    L = model.config.num_layers

    # load additional information that we will use for debugging and error checking
    state_path = llmc_path("gpt2_124M_debug_state.bin")
    isfile(state_path) || (print("Error opening state file\n"); exit(1))
    state_file = open(state_path, "r")
    state_header = Vector{Int32}(undef, 256)
    @freadCheck(state_header, state_file)
    state_header[1] != 20240327 && (print("Bad magic state file\n"); exit(1))
    if state_header[2] != 2
        print("Bad version in state file\n")
        print("---> HINT: try to re-run `python train_gpt2.py`\n")
        exit(1)
    end
    B = Int(state_header[3])  # batch size, e.g. 4
    T = Int(state_header[4])  # time / sequence length (e.g. 64, up to maxT)

    @printf("B=%d, T=%d, rank_B=%d, rank_T=%d\n", B, T, B, T)
    print("[State]\n")
    @printf("batch_size: %d\n", B)
    @printf("seq_len: %d\n", T)

    expected_grads_memory, expected_grads = malloc_and_point_parameters(model.param_sizes)

    # inputs and expected outputs, only used for error checking
    x = Vector{Int32}(undef, B * T)
    y = Vector{Int32}(undef, B * T)
    expected_logits = Vector{Float32}(undef, B * T * V)
    expected_loss = Vector{Float32}(undef, 1)

    # read reference information from Python
    @freadCheck(x, state_file)
    @freadCheck(y, state_file)
    @freadCheck(expected_logits, state_file)
    @freadCheck(expected_loss, state_file)
    @freadCheck(expected_grads_memory, state_file)
    @fcloseCheck(state_file)

    # overall OK signal for the test
    allok = true

    # let's do 10 training iterations, following the pytorch code
    expected_losses = Float32[5.270007133483887, 4.059706687927246, 3.3751230239868164, 2.8007826805114746,
                              2.315382242202759, 1.8490285873413086, 1.3946564197540283, 0.9991465210914612,
                              0.6240804195404053, 0.37651097774505615]

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            for step in 0:9
                start = time_ns()

                gpt2_forward(model, x, y, B, T)
                gpt2_zero_grad(model)
                gpt2_backward(model)

                @pragma "omp taskwait"

                time_elapsed_s = (time_ns() - start) / 1e9

                if step == 0
                    # error checking at step 0 for reference activations/gradients
                    logits_ok = true
                    calculated_logits = model.acts.logits
                    max_diff = 0.0f0
                    for bt in 0:B*T-1
                        for v in 0:V-1  # note we only loop to V (ignoring padding)
                            i = bt * Vp + v  # linearized index, using Vp
                            if i < 10
                                @printf("%f, %f\n", expected_logits[i+1], model.acts_memory[calculated_logits+i+1])
                            end
                            diff = abs(expected_logits[bt*V+v+1] - model.acts_memory[calculated_logits+i+1])
                            max_diff = diff > max_diff ? diff : max_diff  # fmaxf
                            if diff >= 1.0f-2
                                @printf("MISMATCH AT INDEX %d,%d: ", bt, v)
                                @printf("%f %f\n", expected_logits[bt*V+v+1], model.acts_memory[calculated_logits+i+1])
                                logits_ok = false
                                break
                            end
                        end
                        logits_ok || break
                    end
                    logits_ok || print("NOT ")
                    @printf("OK (LOGITS), max_diff = %e\n", max_diff)
                    allok = allok && logits_ok

                    # compare the achieved loss
                    if abs(model.mean_loss[1] - expected_loss[1]) >= 1e-2
                        @printf("LOSS MISMATCH: %f %f\n", model.mean_loss[1], expected_loss[1])
                        allok = false
                    else
                        @printf("LOSS OK: %f %f\n", model.mean_loss[1], expected_loss[1])
                    end

                    # finally check all the gradients
                    g = model.grads
                    e = expected_grads
                    gm = model.grads_memory
                    em = expected_grads_memory
                    gradoks = (check_tensor(gm, g.wte, em, e.wte, V * C, "dwte"),
                               check_tensor(gm, g.wpe, em, e.wpe, maxT * C, "dwpe"),
                               check_tensor(gm, g.ln1w, em, e.ln1w, L * C, "dln1w"),
                               check_tensor(gm, g.ln1b, em, e.ln1b, L * C, "dln1b"),
                               check_tensor(gm, g.qkvw, em, e.qkvw, L * 3 * C * C, "dqkvw"),
                               check_tensor(gm, g.qkvb, em, e.qkvb, L * 3 * C, "dqkvb"),
                               check_tensor(gm, g.attprojw, em, e.attprojw, L * C * C, "dattprojw"),
                               check_tensor(gm, g.attprojb, em, e.attprojb, L * C, "dattprojb"),
                               check_tensor(gm, g.ln2w, em, e.ln2w, L * C, "dln2w"),
                               check_tensor(gm, g.ln2b, em, e.ln2b, L * C, "dln2b"),
                               check_tensor(gm, g.fcw, em, e.fcw, L * 4 * C * C, "dfcw"),
                               check_tensor(gm, g.fcb, em, e.fcb, L * 4 * C, "dfcb"),
                               check_tensor(gm, g.fcprojw, em, e.fcprojw, L * C * 4 * C, "dfcprojw"),
                               check_tensor(gm, g.fcprojb, em, e.fcprojb, L * C, "dfcprojb"),
                               check_tensor(gm, g.lnfw, em, e.lnfw, C, "dlnfw"),
                               check_tensor(gm, g.lnfb, em, e.lnfb, C, "dlnfb"))
                    allok = allok && all(gradoks)
                end

                step_num = Int32[step + 1]
                gpt2_update(model, 1.0f-4, 0.9f0, 0.999f0, 1.0f-8, 0.01f0, step_num)

                @pragma "omp taskwait"

                # compare the losses
                expected_step_loss = expected_losses[step+1]
                actual_loss = model.mean_loss[1]
                step_loss_ok = abs(expected_step_loss - actual_loss) < 1e-2
                allok = allok && step_loss_ok

                # print the timing information at the end
                @printf("step %d: loss %f (took %f ms) OK = %d\n", step, model.mean_loss[1], time_elapsed_s * 1000,
                        step_loss_ok)
                if !step_loss_ok
                    @printf("\tExpected loss: %f\n\n", expected_step_loss)
                end
            end
        end
    end

    # final judgement
    @printf("overall okay: %d\n", allok)
    return nothing
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
