# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-reduction-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 1024
const u = zeros(Clong, N)
m::Clong = 0
n::Clong = 0

function foo()
    @pragma "omp taskloop simd reduction(+: m) grainsize(64)" for i in 0:N-1
        global m += u[i+1]
    end
end

function bar(x)
    @pragma "omp taskloop simd in_reduction(+: n) grainsize(64) nogroup" for i in (x & 1) * (N ÷ 2):(x & 1) * (N ÷ 2) + (N ÷ 2) - 1
        global n += 2 * u[i+1]
    end
end

function main()
    for i in 0:N-1
        u[i+1] = i
    end
    @pragma "omp parallel masked" begin
        foo()
        @pragma "omp taskgroup task_reduction(+: n)" begin
            bar(0)
            bar(1)
        end
    end
    @test m == (N - 1) * (N ÷ 2) && n == (N - 1) * N
end

main()
