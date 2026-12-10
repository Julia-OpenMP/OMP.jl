# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

g::Int = 0
const a = zeros(Int, 1024)

function f1(x)
    @pragma "omp taskloop firstprivate(x) lastprivate(x)" for i in 0:63
        x != 74 && abort()
        if i == 63
            x = i + 4
        end
    end
    return x
end

function f2()
    global g
    @pragma "omp taskloop firstprivate(g) lastprivate(g) nogroup" for i in 0:63
        g != 77 && abort()
        if i == 63
            g = i + 9
        end
    end
end

function f3(a, b, c)
    local i, l
    @pragma "omp taskloop default(none) lastprivate(i, l)" for outer i in a:c:b-1
        l = i
    end
    return l * 7 + i
end

function f4(a, b, c, d, e, f, k)
    local i, j, l
    @pragma "omp taskloop default(none) collapse(2) \
                          firstprivate(k) lastprivate(i, j, k, l)" for outer i in a:e:b-1
        for outer j in c:f:d-1
            k != 73 && abort()
            if i == 31 && j == 46
                k = i
            end
            l = j
        end
    end
    return i + 5 * j + 11 * k + 17 * l
end

function main()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            f1(74) != 63 + 4 && abort()
            global g = 77
            f2()
            @pragma "omp taskwait"
            g != 63 + 9 && abort()
            # Julia's loop variables end at the last value of their range (C: past the end)
            f3(7, 12, 2) != 11 * 7 + 11 && abort()
            f4(0, 32, 16, 48, 1, 2, 73) != 31 + 5 * 46 + 11 * 31 + 17 * 46 && abort()
        end
    end
end

main()
@test aborts[] == 0
