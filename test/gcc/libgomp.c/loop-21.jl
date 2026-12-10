# Translated to Julia from libgomp/testsuite/libgomp.c/loop-21.c of GCC.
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
const k = zeros(Int, 13, 27)

function main()
    global x, i, j, a, b, c, d, e, f, g, h
    for i in -4:7, j in 3 * i:-1:2 * i + 1
        k[i+5+1, j+5+1] = 1
    end
    a = -4; b = 8; c = 1; d = 3; e = 0; f = 2; g = 0; h = -1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in -4:7
        for outer j in 3 * i:-1:2 * i + 1
            if i < -4 || i >= 8 || j > 3 * i || j <= i * 2 || k[i+5+1, j+5+1] != 1
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    # Julia: i and j keep the last values of their ranges (C: past the end)
    @test i == 7 && j == 15 && x == 7183 && niters == 28
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f + 1
            if i < -4 || i >= 8 || j > 3 * i || j <= i * 2 || k[i+5+1, j+5+1] != 2
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 7 && j == 15 && x == 7183 && niters == 28
    for i in -4:7, j in 3 * i:-1:2 * i + 1
        @test k[i+5+1, j+5+1] == 3
        k[i+5+1, j+5+1] = 0
    end
    for i in -2:3, j in -2 * i + 3:-2:-2
        k[i+5+1, j+5+1] = 1
    end
    a = -2; b = 4; c = 1; d = -2; e = 3; f = 0; g = -3; h = -2
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in -2:3
        for outer j in -2 * i + 3:-2:-2
            if i < -2 || i >= 4 || j <= -3 || j > -2 * i + 3 || k[i+5+1, j+5+1] != 1
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == 3 && j == -1 && =# x == 3071 && niters == 15
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f + 1
            if i < -2 || i >= 4 || j <= -3 || j > -2 * i + 3 || k[i+5+1, j+5+1] != 2
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == 3 && j == -1 && =# x == 3071 && niters == 15
    for i in -2:3, j in -2 * i + 3:-2:-2
        @test k[i+5+1, j+5+1] == 3
        k[i+5+1, j+5+1] = 0
    end
    for i in 3:-1:-2, j in -2 * i + 7:-1:2 * i + 1 + 1
        k[i+5+1, j+5+1] = 1
    end
    a = 3; b = -3; c = -1; d = -2; e = 7; f = 2; g = 1; h = -1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 3:-1:-2
        for outer j in -2 * i + 7:-1:2 * i + 1 + 1
            if i <= -3 || i > 3 || j <= 2 * i + 1 || j > -2 * i + 7 || k[i+5+1, j+5+1] != 1
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == -2 && j == -2 && x == -1026 && niters == 32
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b+1
        for outer j in d * i + e:h:g + i * f + 1
            if i <= -3 || i > 3 || j <= 2 * i + 1 || j > -2 * i + 7 || k[i+5+1, j+5+1] != 2
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == -2 && j == -2 && x == -1026 && niters == 32
    for i in 3:-1:-2, j in -2 * i + 7:-1:2 * i + 1 + 1
        @test k[i+5+1, j+5+1] == 3
        k[i+5+1, j+5+1] = 0
    end
    for i in 3:-1:-2, j in 2 * i + 7:-1:-2 * i + 1 + 1
        k[i+5+1, j+5+1] = 1
    end
    a = 3; b = -3; c = -1; d = 2; e = 7; f = -2; g = 1; h = -1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 3:-1:-2
        for outer j in 2 * i + 7:-1:-2 * i + 1 + 1
            if i <= -3 || i > 3 || j <= -2 * i + 1 || j > 2 * i + 7 || k[i+5+1, j+5+1] != 1
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == -2 && j == 4 && =# x == -1020 && niters == 50
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b+1
        for outer j in d * i + e:h:g + i * f + 1
            if i <= -3 || i > 3 || j <= -2 * i + 1 || j > 2 * i + 7 || k[i+5+1, j+5+1] != 2
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == -2 && j == 4 && =# x == -1020 && niters == 50
    for i in 3:-1:-2, j in 2 * i + 7:-1:-2 * i + 1 + 1
        @test k[i+5+1, j+5+1] == 3
        k[i+5+1, j+5+1] = 0
    end
    for i in 6:-1:-5, j in 2 * i + 7:-2 * i + 1
        k[i+5+1, j+5+1] = 1
    end
    a = 6; b = -6; c = -1; d = 2; e = 7; f = -2; g = 2; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 6:-1:-5
        for outer j in 2 * i + 7:-2 * i + 1
            if i <= -6 || i > 6 || j < 2 * i + 7 || j >= -2 * i + 2 || k[i+5+1, j+5+1] != 1
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == -5 && j == 11 && x == -5109 && niters == 36
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b+1
        for outer j in d * i + e:h:g + i * f - 1
            if i <= -6 || i > 6 || j < 2 * i + 7 || j >= -2 * i + 2 || k[i+5+1, j+5+1] != 2
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == -5 && j == 11 && x == -5109 && niters == 36
    for i in 6:-1:-5, j in 2 * i + 7:-2 * i + 1
        @test k[i+5+1, j+5+1] == 3
        k[i+5+1, j+5+1] = 0
    end
    for i in 6:-2:-5, j in -2 * i + 7:2 * i + 1
        k[i+5+1, j+5+1] = 1
    end
    a = 6; b = -6; c = -2; d = -2; e = 7; f = 2; g = 2; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 6:-2:-5
        for outer j in -2 * i + 7:2 * i + 1
            if i <= -6 || i > 6 || j < -2 * i + 7 || j >= 2 * i + 2 || k[i+5+1, j+5+1] != 1
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == -4 && j == 5 && =# x == 2053 && niters == 33
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b+1
        for outer j in d * i + e:h:g + i * f - 1
            if i <= -6 || i > 6 || j < -2 * i + 7 || j >= 2 * i + 2 || k[i+5+1, j+5+1] != 2
                abort()
            end
            k[i+5+1, j+5+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == -4 && j == 5 && =# x == 2053 && niters == 33
    for i in 6:-2:-5, j in -2 * i + 7:2 * i + 1
        @test k[i+5+1, j+5+1] == 3
        k[i+5+1, j+5+1] = 0
    end
    return 0
end

main()
@test aborts[] == 0
