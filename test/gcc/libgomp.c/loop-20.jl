# Translated to Julia from libgomp/testsuite/libgomp.c/loop-20.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

x::Culonglong = 0
i::Culonglong = 0
j::Culonglong = 0
a::Culonglong = 0
b::Culonglong = 0
c::Culonglong = 0
d::Culonglong = 0
e::Culonglong = 0
f::Culonglong = 0
g::Culonglong = 0
h::Culonglong = 0
const k = zeros(Int, 4, 206)

function main()
    global x, i, j, a, b, c, d, e, f, g, h
    for j in ~Culonglong(0) ÷ 2 - 32:((~Culonglong(0) ÷ 2) + 6) - 1
        k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] = 1
    end
    a = 1; b = 2; c = 1; d = 0; e = ~Culonglong(0) ÷ 2 - 32; f = ((~Culonglong(0) ÷ 2) + 6); g = 0; h = 1
    niters = 0; i = -100 % Culonglong; j = -100 % Culonglong; x = -100 % Culonglong
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in Culonglong(1):Culonglong(2)-1
        for outer j in ~Culonglong(0) ÷ 2 - 32:i * ((~Culonglong(0) ÷ 2) + 6) - 1
            if i != 1 || j < ~Culonglong(0) ÷ 2 - 32 || j >= ((~Culonglong(0) ÷ 2) + 6) || k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] != 1
                abort()
            end
            k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    # Julia: i and j keep the last values of their ranges (C: past the end)
    @test i == 1 && j == ((~Culonglong(0) ÷ 2) + 5) && x == 1028 && niters == 38
    niters = 0; i = -100 % Culonglong; j = -100 % Culonglong; x = -100 % Culonglong
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i != 1 || j < ~Culonglong(0) ÷ 2 - 32 || j >= ((~Culonglong(0) ÷ 2) + 6) || k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] != 2
                abort()
            end
            k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 1 && j == ((~Culonglong(0) ÷ 2) + 5) && x == 1028 && niters == 38
    for j in ~Culonglong(0) ÷ 2 - 32:((~Culonglong(0) ÷ 2) + 6) - 1
        @test k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] == 3
        k[1, j - ~Culonglong(0) ÷ 2 + 64 + 1] = 0
    end
    for i in Culonglong(1):Culonglong(4)-1, j in Culonglong(64) * i:i * Culonglong(32) + 110 - 1
        k[i+1, j+1] = 1
    end
    a = 1; b = 4; c = 1; d = Culonglong(64); e = 0; f = Culonglong(32); g = Culonglong(110); h = 1
    niters = 0; i = -100 % Culonglong; j = -100 % Culonglong; x = -100 % Culonglong
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in Culonglong(1):Culonglong(4)-1
        for outer j in Culonglong(64) * i:i * Culonglong(32) + 110 - 1
            if i < 1 || i >= 4 || j < Culonglong(64) * i || j >= i * Culonglong(32) + 110 || k[i+1, j+1] != 1
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 3 && j == 205 && x == 3277 && niters == 138
    niters = 0; i = -100 % Culonglong; j = -100 % Culonglong; x = -100 % Culonglong
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d * i + e:h:g + i * f - 1
            if i < 1 || i >= 4 || j < Culonglong(64) * i || j >= i * Culonglong(32) + 110 || k[i+1, j+1] != 2
                abort()
            end
            k[i+1, j+1] += 1
            x = i * 1024 + (j & 1023)
            niters += 1
        end
    end
    @test i == 3 && j == 205 && x == 3277 && niters == 138
    for i in Culonglong(1):Culonglong(4)-1, j in Culonglong(64) * i:i * Culonglong(32) + 110 - 1
        @test k[i+1, j+1] == 3
        k[i+1, j+1] = 0
    end
    return 0
end

main()
@test aborts[] == 0
