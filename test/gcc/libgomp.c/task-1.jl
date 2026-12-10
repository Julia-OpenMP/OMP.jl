# Translated to Julia from libgomp/testsuite/libgomp.c/task-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

a::Int = 18

function f1(i, j, k)
    l, m, n = 6, 7, 8
    @pragma "omp task private(j, m) shared(k, n)" begin
        j = 6
        m = 5
        if (global a += 1) != 19 || (i += 1) != 9 || j != 6 || (l += 1) != 7 || m != 5 || (n += 1) != 9
            @pragma "omp atomic" k += 1
        end
    end
    @pragma "omp taskwait"
    if a != 19 || i != 8 || j != 26 || k != 0 || l != 6 || m != 7 || n != 9
        abort()
    end
end

v1::Int = 1
v2::Int = 2
v5::Int = 5
e::Int = 0

function f2()
    v3 = 3
    @pragma "omp sections private(v1) firstprivate(v2)" begin
        @pragma "omp section" begin
            v4 = 4
            v1 = 7
            @pragma "omp task" begin
                if (v1 += 1) != 8 || (v2 += 1) != 3 || (v3 += 1) != 4 || (v4 += 1) != 5 || (global v5 += 1) != 6
                    global e = 1
                end
            end
            @pragma "omp taskwait"
            if v1 != 7 || v2 != 2 || v3 != 3 || v4 != 4 || v5 != 6
                abort()
            end
            if e != 0
                abort()
            end
        end
    end
end

function f3(i, j, k)
    l, m, n = 6, 7, 8
    @pragma "omp task private(j, m) shared(k, n) untied" begin
        j = 6
        m = 5
        if (global a += 1) != 19 || (i += 1) != 9 || j != 6 || (l += 1) != 7 || m != 5 || (n += 1) != 9
            @pragma "omp atomic" k += 1
        end
    end
    @pragma "omp taskwait"
    if a != 19 || i != 8 || j != 26 || k != 0 || l != 6 || m != 7 || n != 9
        abort()
    end
end

function main()
    f1(8, 26, 0)
    f2()
    global a = 18
    f3(8, 26, 0)
    global a = 18
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp masked" begin
            f1(8, 26, 0)
            global a = 18
            f3(8, 26, 0)
        end
    end
end

main()
@test aborts[] == 0
