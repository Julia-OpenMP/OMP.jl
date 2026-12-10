# Translated to Julia from libgomp/testsuite/libgomp.c/ordered-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

cnt::Int = 0

function check(x)
    global cnt += 1
    if cnt - 1 != x
        abort()
    end
end

function main()
    global cnt = 0
    @pragma "omp parallel for ordered schedule(static, 1) num_threads(4) if(false)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(static, 1) num_threads(4) if(true)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(runtime) num_threads(4) if(false)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(runtime) num_threads(4) if(true)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(dynamic) num_threads(4) if(false)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(dynamic) num_threads(4) if(true)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(guided) num_threads(4) if(false)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    global cnt = 0
    @pragma "omp parallel for ordered schedule(guided) num_threads(4) if(true)" for j in 0:999
        @pragma "omp ordered" check(j)
    end

    return 0
end

main()
@test aborts[] == 0
