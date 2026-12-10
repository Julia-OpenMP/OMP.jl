# Translated to Julia from libgomp/testsuite/libgomp.c/loop-18.c of GCC.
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
const k = zeros(Int, 11, 101)

function main()
    global x, i, j, a, b, c, d, e, f, g, h
    for i in 1:10, j in 1:10 * i
        k[i+1, j+1] = 1
    end
    a = 1; b = 11; c = 1; d = 0; e = 1; f = 10; g = 1; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 1:10
        for outer j in 1:10 * i
            if i < 1 || i > 10 || j < 1 || j > 10 * i || k[i+1, j+1] != 1
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    # Julia: i and j keep the last values of their ranges (C: past the end)
    @test i == 10 && j == 100 && x == 10340 && niters == 550
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 1 || i > 10 || j < 1 || j > 10 * i || k[i+1, j+1] != 2
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 10 && j == 100 && x == 10340 && niters == 550
    for i in 1:10, j in 1:10 * i
        @test k[i+1, j+1] == 3
        k[i+1, j+1] = 0
    end
    for i in 0:10, j in 0:100
        @test k[i+1, j+1] == 0
    end
    for i in 0:9, j in 0:10 * i - 1
        k[i+1, j+1] = 1
    end
    a = 0; b = 10; c = 1; d = 0; e = 0; f = 10; g = 0; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 0:9
        for outer j in 0:10 * i - 1
            if i < 0 || i >= 10 || j < 0 || j >= 10 * i || k[i+1, j+1] != 1
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 9 && j == 89 && x == 9305 && niters == 450
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 0 || i >= 10 || j < 0 || j >= 10 * i || k[i+1, j+1] != 2
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 9 && j == 89 && x == 9305 && niters == 450
    for i in 0:9, j in 0:10 * i - 1
        @test k[i+1, j+1] == 3
        k[i+1, j+1] = 0
    end
    for i in 0:10, j in 0:100
        @test k[i+1, j+1] == 0
    end
    for i in 4:9, j in -9 + 2 * i:i - 1
        k[i+1, j+1+1] = 1
    end
    a = 4; b = 10; c = 1; d = 2; e = -9; f = 1; g = 0; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 4:9
        for outer j in -9 + 2 * i:i - 1
            if i < 4 || i >= 10 || j < -9 + 2 * i || j >= i || k[i+1, j+1+1] != 1
                abort()
            end
            k[i+1, j+1+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == 9 && j == 7 && =# x == 8199 && niters == 15
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 4 || i >= 10 || j < -9 + 2 * i || j >= i || k[i+1, j+1+1] != 2
                abort()
            end
            k[i+1, j+1+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == 9 && j == 7 && =# x == 8199 && niters == 15
    for i in 4:9, j in -9 + 2 * i:i - 1
        @test k[i+1, j+1+1] == 3
        k[i+1, j+1+1] = 0
    end
    for i in 0:10, j in 0:100
        @test k[i+1, j+1] == 0
    end
    for i in 1:2:9, j in 1:i + 1 - 1
        k[i+1, j+1] = 1
    end
    a = 1; b = 10; c = 2; d = 0; e = 1; f = 1; g = 1; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 1:2:9
        for outer j in 1:i + 1 - 1
            if i < 1 || i >= 10 || j < 1 || j >= i + 1 || k[i+1, j+1] != 1
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 9 && j == 9 && x == 9225 && niters == 25
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 1 || i >= 10 || j < 1 || j >= i + 1 || k[i+1, j+1] != 2
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 9 && j == 9 && x == 9225 && niters == 25
    for i in 1:2:9, j in 1:i + 1 - 1
        @test k[i+1, j+1] == 3
        k[i+1, j+1] = 0
    end
    for i in 0:10, j in 0:100
        @test k[i+1, j+1] == 0
    end
    for j in -11:-15:-41
        k[1, -j+1] = 1
    end
    a = 4; b = 8; c = 12; d = -8; e = -9; f = -3; g = 6; h = 15
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 4:12:7
        for outer j in -8 * i - 9:15:i * -3 + 6 - 1
            if i != 4 || j < -41 || j > -11 || k[1, -j+1] != 1
                abort()
            end
            k[1, -j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 4 && j == -11 && x == 5109 && niters == 3
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i != 4 || j < -41 || j > -11 || k[1, -j+1] != 2
                abort()
            end
            k[1, -j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 4 && j == -11 && x == 5109 && niters == 3
    for j in -11:-15:-41
        @test k[1, -j+1] == 3
        k[1, -j+1] = 0
    end
    for j in -11:-1:-41
        @test k[1, -j+1] == 0
    end
    for j in -34:-7
        k[1, -j+1] = 1
    end
    a = -13; b = 7; c = 12; d = 3; e = 5; f = 0; g = -6; h = 1
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in -13:12:6
        for outer j in 3 * i + 5:-7
            if i != -13 || j < -34 || j > -7 || k[1, -j+1] != 1
                abort()
            end
            k[1, -j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == -1 && j == -7 && =# x == -12295 && niters == 28
    niters = 0; i = -100; j = -100; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i != -13 || j < -34 || j > -7 || k[1, -j+1] != 2
                abort()
            end
            k[1, -j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test #= i == -1 && j == -7 && =# x == -12295 && niters == 28
    for j in -34:-7
        @test k[1, -j+1] == 3
        k[1, -j+1] = 0
    end
    return 0
end

main()
@test aborts[] == 0
