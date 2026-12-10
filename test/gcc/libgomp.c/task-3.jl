# Translated to Julia from libgomp/testsuite/libgomp.c/task-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

l::Int = 5

function foo(i)
    j = 7
    k = 8
    @pragma "omp task firstprivate(i) shared(j, l)" begin
        @pragma "omp critical" begin
            j += i
            global l += k
        end
    end
    i += 1
    @pragma "omp task firstprivate(i) shared(j, l)" begin
        @pragma "omp critical" begin
            j += i
            global l += k
        end
    end
    i += 1
    @pragma "omp task firstprivate(i) shared(j, l)" begin
        @pragma "omp critical" begin
            j += i
            global l += k
        end
    end
    i += 1
    @pragma "omp task firstprivate(i) shared(j, l)" begin
        @pragma "omp critical" begin
            j += i
            global l += k
        end
    end
    i += 1
    @pragma "omp taskwait"
    return (i != 8 * omp_get_thread_num() + 4
            || j != 4 * i - 3
            || k != 8)
end

function main()
    r = 0
    @pragma "omp parallel num_threads(4) reduction(+: r)" if omp_get_num_threads() != 4
        @pragma "omp masked" global l = 133
    elseif foo(8 * omp_get_thread_num())
        r += 1
    end
    @test r == 0 && l == 133
end

main()
