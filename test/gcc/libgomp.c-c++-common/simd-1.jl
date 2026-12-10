# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/simd-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const N = 1024
const a = zeros(Int, N)
const b = zeros(Int, N)

function f1()
    local i
    @pragma "omp simd private(i)" for i in 0:N-1
        a[i+1] = b[i+1] * 2
    end
    @pragma "omp simd lastprivate(i)" for outer i in 0:N-1
        a[i+1] += b[i+1] * 2
    end
    return i
end

function f2()
    local i, j
    @pragma "omp simd private(i), collapse(2), lastprivate(j)" for i in 0:31
        for outer j in 0:31
            a[i*32+j+1] += b[i*32+j+1] * 2
        end
    end
    return j
end

f3_i::Int = 0

function f3()
    global f3_i
    @pragma "omp for simd private(f3_i)" for f3_i in 0:N-1
        a[f3_i+1] = b[f3_i+1] * 2
    end
    @pragma "omp for simd lastprivate(f3_i)" for outer f3_i in 0:N-1
        a[f3_i+1] += b[f3_i+1] * 2
    end
    return f3_i
end

f4_i::Int = 0
f4_j::Int = 0

function f4()
    global f4_i, f4_j
    @pragma "omp for simd private(f4_i) collapse(2) lastprivate(f4_j)" for f4_i in 0:31
        for outer f4_j in 0:31
            a[f4_i*32+f4_j+1] += b[f4_i*32+f4_j+1] * 2
        end
    end
    return f4_j
end

function main()
    for i in 0:N-1
        a[i+1] = b[i+1] = i
    end
    # Julia's loop variables end at the last value of their range (C: past the end)
    @test f1() == 1023 && f2() == 31
    @pragma "omp parallel num_threads(4)" if f3() != 1023 || f4() != 31
        abort()
    end
    for i in 0:N-1
        @test a[i+1] == 6 * i && b[i+1] == i
    end
end

main()
@test aborts[] == 0
