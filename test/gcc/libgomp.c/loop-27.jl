# Translated to Julia from libgomp/testsuite/libgomp.c/loop-27.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# pointers into v are indices of v
x::Int = 0
i::Int = 0
j::Int = 0
a::Int = 0
b::Int = 0
c::Int = 0
e::Int = 0
f::Int = 0
g::Int = 0
d::Int = 0
const k = zeros(Cint, 11, 20)
const v = zeros(Int16, 84)

function main()
    global x, i, j, a, b, c, d, e, f, g
    for ii in 1:10
        for jj in 1:ii+5
            k[ii+1, jj+1] = 1
        end
    end
    a = 42 + 1; b = 42 + 11; c = 1; d = 42 + 1; e = 6; f = 1
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 42+1:42+10
        for outer j in 42+1:i+5
            if i < 42 + 1 || i > 42 + 10 || j < 42 + 1 || j > i + 5 || k[i-42+1, j-42+1] != 1
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    # Julia's loop variables keep the last value of their range, not C's past-the-end value
    @test i == 42 + 10 && j == 42 + 15 && x == 10255 && niters == 105
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d:f:e+i-1
            if i < 42 + 1 || i > 42 + 10 || j < 42 + 1 || j > i + 5 || k[i-42+1, j-42+1] != 2
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 10 && j == 42 + 15 && x == 10255 && niters == 105
    for ii in 1:10
        for jj in 1:ii+5
            @test k[ii+1, jj+1] == 3
            k[ii+1, jj+1] = 0
        end
    end
    for ii in 0:10
        for jj in 0:19
            @test k[ii+1, jj+1] == 0
        end
    end
    for ii in 0:9
        for jj in 0:ii-1
            k[ii+1, jj+1] = 1
        end
    end
    a = 42; b = 42 + 10; c = 1; d = 42; e = 0; f = 1
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 42:42+9
        for outer j in 42:i-1
            if i < 42 || i >= 42 + 10 || j < 42 || j >= i || k[i-42+1, j-42+1] != 1
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 9 && j == 42 + 8 && x == 9224 && niters == 45
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d:f:i-e-1
            if i < 42 || i >= 42 + 10 || j < 42 || j >= i || k[i-42+1, j-42+1] != 2
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 9 && j == 42 + 8 && x == 9224 && niters == 45
    for ii in 0:9
        for jj in 0:ii-1
            @test k[ii+1, jj+1] == 3
            k[ii+1, jj+1] = 0
        end
    end
    for ii in 0:10
        for jj in 0:19
            @test k[ii+1, jj+1] == 0
        end
    end
    for ii in 0:9
        for jj in ii+1:ii+3
            k[ii+1, jj+1] = 1
        end
    end
    a = 42; b = 42 + 10; c = 1; e = 1; f = 1; g = -4
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 42:42+9
        for outer j in i+1:i+3
            if i < 42 || i >= 42 + 10 || j < i + 1 || j >= i + 4 || k[i-42+1, j-42+1] != 1
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 9 && j == 42 + 12 && x == 9228 && niters == 30
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in i+e:f:i-g-1
            if i < 42 || i >= 42 + 10 || j < i + 1 || j >= i + 4 || k[i-42+1, j-42+1] != 2
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 9 && j == 42 + 12 && x == 9228 && niters == 30
    for ii in 0:9
        for jj in ii+1:ii+3
            @test k[ii+1, jj+1] == 3
            k[ii+1, jj+1] = 0
        end
    end
    for ii in 0:10
        for jj in 0:19
            @test k[ii+1, jj+1] == 0
        end
    end
    for ii in 1:2:9
        for jj in 1:ii
            k[ii+1, jj+1] = 1
        end
    end
    a = 42 + 1; b = 42 + 10; c = 2; d = 42 + 1; e = 1; f = 1
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in 42+1:2:42+9
        for outer j in 42+1:i
            if i < 42 + 1 || i >= 42 + 10 || j < 42 + 1 || j >= i + 1 || k[i-42+1, j-42+1] != 1
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 9 && j == 42 + 9 && x == 9225 && niters == 25
    niters = 0; i = 0; j = 0; x = -100
    @pragma "omp parallel for collapse(2) lastprivate(i, j, x) reduction(+: niters)" for outer i in a:c:b-1
        for outer j in d:f:i+e-1
            if i < 42 + 1 || i >= 42 + 10 || j < 42 + 1 || j >= i + 1 || k[i-42+1, j-42+1] != 2
                abort()
            end
            k[i-42+1, j-42+1] += 1
            x = (i - 42) * 1024 + ((j - 42) & 1023)
            niters += 1
        end
    end
    @test i == 42 + 9 && j == 42 + 9 && x == 9225 && niters == 25
    for ii in 1:2:9
        for jj in 1:ii
            @test k[ii+1, jj+1] == 3
            k[ii+1, jj+1] = 0
        end
    end
    for ii in 0:10
        for jj in 0:19
            @test k[ii+1, jj+1] == 0
        end
    end
end

main()
@test aborts[] == 0
