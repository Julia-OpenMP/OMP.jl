# Julia ports of the OpenMP benchmarks

Ports of `../c++` to Julia, parallelized with OMP.jl's `@pragma`, in the same tree:

| suite | content |
|---|---|
| `bots/` | independent host tasks |
| `kastors/` | dependent host tasks |
| `jlesc/` | dependent device tasks: the `target ... nowait depend(...)` path only, optionally recorded with `taskgraph` |
| `parallel-for/` | host `parallel for`: PolyBench (the C kernels have no pragmas: only the ports are parallelized), HPCCG, LULESH, CloverLeaf |

Each ported binary is a script with the options of the C binary, e.g. from `OMP.jl/`:
```bash
julia --project=benchmarks/julia benchmarks/julia/bots/fib/fib.jl -n 30 -c
```

Compile-time variants of the C are environment variables read at load time:

| variable | values (default first) | suite |
|---|---|---|
| `BOTS_CUTOFF` | `none`, `manual`, `if`, `final` | bots |
| `USE_TASKGRAPH` | `0`, `1` | jlesc |
| `KR_THREADS` | `512` | jlesc/krylov |
| `NB_STEPS`, `UNROLL`, `SEQUENCE_SIZE`, `BATCH_SIZE`, `GRAN_TMP`, `DATASET`, `LLMC_DIR` | see `llm.c/gpt2.jl`, `llm.c/train_gpt2.jl` | jlesc/llm.c |
| `POLYBENCH_DATASET` | `LARGE`, `MINI`, `SMALL`, `MEDIUM`, `EXTRALARGE` | polybench |
| `POLYBENCH_DATA_TYPE`, `POLYBENCH_DUMP_ARRAYS`, `POLYBENCH_TIME` | kernel's type, `0`, `1` | polybench |
| `WALL` | `0`, `1` | HPCCG |

## Checking
```bash
julia --project=benchmarks/julia benchmarks/julia/check.jl [dir|file]...                 # parse every directive
julia --project=benchmarks/julia benchmarks/julia/check.jl --serial script.jl [args]...  # run without the directives
```
