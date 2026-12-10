# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr66199-13.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/66199
using OMP, Test

const u = zeros(Int, 1024)
const v = zeros(Int, 1024)
const w = zeros(Int, 1024)

function f1(a, b)
    local d
    @pragma "omp teams default(none) shared(a, b, d, u, v, w)" begin
        @pragma "omp distribute simd firstprivate(a, b)" for outer d in a:b-1
            u[d+1] = v[d+1] + w[d+1]
        end
    end
    return d
end

function f2(a, b, c)
    local d, e
    @pragma "omp teams default(none) firstprivate(a, b, c) shared(d, e, u, v, w)" begin
        @pragma "omp distribute simd linear(d) lastprivate(e)" for outer d in a:b-1
            u[d+1] = v[d+1] + w[d+1]
            e = c + d * 5
        end
    end
    return d + e
end

function f3(a1, b1, a2, b2)
    local d1, d2
    @pragma "omp teams default(none) shared(a1, b1, a2, b2, d1, d2, u, v, w)" begin
        @pragma "omp distribute simd firstprivate(a1, b1, a2, b2) lastprivate(d1, d2) collapse(2)" for outer d1 in a1:b1-1
            for outer d2 in a2:b2-1
                u[d1*32+d2+1] = v[d1*32+d2+1] + w[d1*32+d2+1]
            end
        end
    end
    return d1 + d2
end

function f4(a1, b1, a2, b2)
    local d1, d2
    @pragma "omp teams default(none) firstprivate(a1, b1, a2, b2) shared(d1, d2, u, v, w)" begin
        @pragma "omp distribute simd collapse(2)" for outer d1 in a1:b1-1
            for outer d2 in a2:b2-1
                u[d1*32+d2+1] = v[d1*32+d2+1] + w[d1*32+d2+1]
            end
        end
    end
    return d1 + d2
end

function main()
    # Julia loop variables end at the last value of their range (b - 1), not at b
    @test f1(0, 1024) == 1024 - 1 &&
          f2(0, 1024, 17) == 1024 - 1 + (17 + 5 * 1023) &&
          f3(0, 32, 0, 32) == 64 - 2 &&
          f4(0, 32, 0, 32) == 64 - 2
end

main()
