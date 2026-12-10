# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.15.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function work(n)
    # omp_get_nested(), removed in OpenMP 6.0: max-active-levels-var > 1
    println("[$(omp_get_thread_num()) of $(omp_get_num_threads())], nested = $(Int(omp_get_max_active_levels() > 1)), n = $n")
end

function sub3(n)
    work(n)
    @pragma "omp barrier"
    work(n)
end

function sub2(k)
    @pragma "omp parallel shared(k)" sub3(k)
end

function sub1(n)
    @pragma "omp parallel private(i) shared(n)" begin
        @pragma "omp for" for i in 0:n-1
            sub2(i)
        end
    end
end

function main()
    sub1(2)
    sub2(15)
    sub3(20)
    return 0
end

main()
