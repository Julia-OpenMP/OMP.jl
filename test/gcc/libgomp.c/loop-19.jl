# Translated to Julia from libgomp/testsuite/libgomp.c/loop-19.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

x::Int = 0
i::Int = 0
j::Int = 0
a::Int = 0
b::Int = 0
c::Int = 0
d::Int = 0
e::Int = 0
f::Int = 0
g::Int = 0
h::Int = 0
const k = zeros(Int, 16, 67)

function main()
    global x, i, j, a, b, c, d, e, f, g, h
    for i in 0:15, j in i * 2 + 1:4 * i + 3 - 1
        k[i+1, j+1] = 1
    end
    a = 0; b = 16; c = 1; d = 2; e = 1; f = 4; g = 3; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 0:15
        for outer j in i * 2 + 1:4 * i + 3 - 1
            if i < 0 || i >= 16 || j < 2 * i + 1 || j >= 3 + i * 4 || k[i+1, j+1] != 1
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    # Julia: i and j keep the last values of their ranges (C: past the end)
    @test i == 15 && j == 62 && x == 15422 && niters == 272
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 0 || i >= 16 || j < 2 * i + 1 || j >= 3 + i * 4 || k[i+1, j+1] != 2
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 15 && j == 62 && x == 15422 && niters == 272
    for i in 0:15, j in i * 2 + 1:4 * i + 3 - 1
        @test k[i+1, j+1] == 3
        k[i+1, j+1] = 0
    end
    for i in 0:15, j in i * 2 + 1:2 * i + 7 - 1
        k[i+1, j+1] = 1
    end
    a = 0; b = 16; c = 1; d = 2; e = 1; f = 2; g = 7; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 0:15
        for outer j in i * 2 + 1:2 * i + 7 - 1
            if i < 0 || i >= 16 || j < 2 * i + 1 || j >= 7 + i * 2 || k[i+1, j+1] != 1
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 15 && j == 36 && x == 15396 && niters == 96
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 0 || i >= 16 || j < 2 * i + 1 || j >= 7 + i * 2 || k[i+1, j+1] != 2
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 15 && j == 36 && x == 15396 && niters == 96
    for i in 0:15, j in i * 2 + 1:2 * i + 7 - 1
        @test k[i+1, j+1] == 3
        k[i+1, j+1] = 0
    end
    return 0
end

main()
@test aborts[] == 0
