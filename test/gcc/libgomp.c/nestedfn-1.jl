# Translated to Julia from libgomp/testsuite/libgomp.c/nestedfn-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    a = 1; b = 2; c = 3
    function foo()
        l = false
        @pragma "omp parallel shared(a) private(b) firstprivate(c) num_threads(2) reduction(||: l)" begin
            if a != 1 || c != 3
                l = true
            end
            @pragma "omp barrier"
            if omp_get_thread_num() == 0
                a = 4
                b = 5
                c = 6
            end
            @pragma "omp barrier"
            if omp_get_thread_num() == 1
                if a != 4 || c != 3
                    l = true
                end
                a = 7
                b = 8
                c = 9
            elseif omp_get_num_threads() == 1
                a = 7
            end
            @pragma "omp barrier"
            if omp_get_thread_num() == 0
                if a != 7 || b != 5 || c != 6
                    l = true
                end
            end
            @pragma "omp barrier"
            if omp_get_thread_num() == 1
                if a != 7 || b != 8 || c != 9
                    l = true
                end
            end
        end
        @test !l
    end
    foo()
    @test a == 7
    return 0
end

main()
