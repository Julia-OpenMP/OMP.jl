# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/nonmonotonic-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const a = zeros(Int, 73)

function main()
    local i
    @pragma "omp parallel for schedule(nonmonotonic: dynamic)" for i in 0:73-1
        a[i+1] += 1
    end
    @pragma "omp parallel for schedule(nonmonotonic: dynamic, 5)" for i in 0:73-1
        a[i+1] += 1
    end
    @pragma "omp parallel for schedule(nonmonotonic: guided)" for i in 0:73-1
        a[i+1] += 1
    end
    @pragma "omp parallel for schedule(nonmonotonic: guided, 7)" for i in 0:73-1
        a[i+1] += 1
    end
    @pragma "omp parallel" begin
        cnt = omp_get_num_threads()
        thr = omp_get_thread_num()
        if thr < 73
            a[thr+1] += 1
        end
        @pragma "omp barrier"
        @pragma "omp for schedule(nonmonotonic: dynamic)" for i in 0:73-1
            a[i+1] += 1
        end
        @pragma "omp for schedule(nonmonotonic: dynamic, 7)" for i in 0:73-1
            a[i+1] += 1
        end
        @pragma "omp for schedule(nonmonotonic: guided)" for i in 0:73-1
            a[i+1] += 1
        end
        @pragma "omp for schedule(nonmonotonic: guided, 5)" for i in 0:73-1
            a[i+1] += 1
        end
        @pragma "omp single private(i)" for i in 0:72
            if a[i+1] != 8 + (i < cnt)
                abort()
            end
        end
    end
end

main()
@test aborts[] == 0
