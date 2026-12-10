# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/master-combined-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const N = 64

function main()
    local p, i, l
    a = Vector{Int}(undef, N)
    q = a
    @pragma "omp parallel masked num_threads(4) private(p) shared(a)" begin
        p = omp_get_thread_num()
        p != 0 && abort()
        @pragma "omp taskloop nogroup" for i in 0:N-1
            omp_get_thread_num() >= 4 && abort()
            a[i+1] = i
        end
    end
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp masked taskloop lastprivate(i, l) firstprivate(q)" for outer i in 0:N-1
            l = q[i+1]
        end
    end
    # Julia loop variables end at the last value of their range: N - 1, not N
    @test i == N - 1 && l == N - 1
    @pragma "omp parallel masked taskloop num_threads(4) lastprivate(i, l) firstprivate(q)" for outer i in 0:2:N-5-1
        if q[i+1] != i
            abort()
        else
            l = q[i+1]
        end
    end
    # C: i == N - 4 after the loop
    @test i == N - 6 && l == N - 6
    @pragma "omp parallel masked taskloop simd num_threads(4)" for outer i in 0:N-1
        a[i+1] = 2 * a[i+1]
    end
    @test i == N - 1
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp masked taskloop simd collapse(2)" for i in 0:2:2-1
            for j in 0:N-1
                a[j+1] = a[j+1] + 1
            end
        end
    end
    for i in 0:N-1
        @test a[i+1] == 2 * i + 1
    end
end

main()
@test aborts[] == 0
