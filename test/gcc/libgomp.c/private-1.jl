# Translated to Julia from libgomp/testsuite/libgomp.c/private-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

a::Int = 18

function f1(i, j, k)
    l, m, n = 6, 7, 8
    @pragma "omp parallel private(j, m) shared(k, n) firstprivate(i, l) num_threads(1)" begin
        global a
        j = 6
        m = 5
        if (a += 1) != 19 || (i += 1) != 9 || j != 6 || (l += 1) != 7 || m != 5 || (n += 1) != 9
            @pragma "omp atomic" k += 1
        end
    end
    @test a == 19 && i == 8 && j == 26 && k == 0 && l == 6 && m == 7 && n == 9
end

v1::Int = 1
v2::Int = 2
v5::Int = 5
e::Int = 0

function f2()
    v3 = 3
    @pragma "omp sections private(v1) firstprivate(v2)" begin
        @pragma "omp section" begin
            global v1
            v4 = 4
            v1 = 7
            @pragma "omp parallel num_threads(1) firstprivate(v1, v2, v3, v4)" begin
                global v1, v2, v5, e
                if (v1 += 1) != 8 || (v2 += 1) != 3 || (v3 += 1) != 4 || (v4 += 1) != 5 || (v5 += 1) != 6
                    e = 1
                end
            end
            if v1 != 7 || v2 != 2 || v3 != 3 || v4 != 4 || v5 != 6
                abort()
            end
            if e != 0
                abort()
            end
        end
    end
end

function main()
    f1(8, 26, 0)
    f2()
    return 0
end

main()
@test aborts[] == 0
