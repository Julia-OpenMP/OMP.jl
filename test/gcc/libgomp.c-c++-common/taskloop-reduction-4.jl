# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-reduction-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const N = 1024
const u = zeros(Clong, N)
m::Clong = 0
n::Clong = 0
o::Clong = 0

# Julia's loop variables end at the last value of their range (C: past the end)
function foo()
    i = -1
    @pragma "omp masked taskloop simd reduction(+: m) grainsize(64)" for outer i in 0:N-1
        global m += u[i+1]
    end
    i != (omp_get_thread_num() != 0 ? -1 : N - 1) && abort()
end

function bar(x)
    i = -1
    @pragma "omp masked taskloop simd in_reduction(+: n) grainsize(64)" for outer i in (x & 1) * (N ÷ 2):(x & 1) * (N ÷ 2) + (N ÷ 2) - 1
        global n += 2 * u[i+1]
    end
    i != (omp_get_thread_num() != 0 ? -1 : (x & 1) * (N ÷ 2) + (N ÷ 2) - 1) && abort()
end

function baz()
    local i
    @pragma "omp parallel masked taskloop simd reduction(+: o) grainsize(64)" for outer i in 0:N-1
        global o += u[i+1]
    end
    @test i == N - 1
end

function main()
    for i in 0:N-1
        u[i+1] = i
    end
    @pragma "omp parallel" begin
        foo()
        @pragma "omp taskgroup task_reduction(+: n)" begin
            bar(0)
            bar(1)
        end
    end
    baz()
    @test m == (N - 1) * (N ÷ 2) && n == (N - 1) * N && o == m
end

main()
@test aborts[] == 0
