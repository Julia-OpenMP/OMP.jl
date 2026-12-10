# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.2.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    x = 2
    bad = 0
    @pragma "omp parallel num_threads(2) shared(x, bad)" begin
        if omp_get_thread_num() == 0
            i = Threads.Atomic{Int}(0)
            while i[] < 100000000
                x = 5
                i[] += 1
            end
        else
            # Print 1: the following read of x has a race
            if x != 2 && x != 5
                bad = 1
            end
        end
        @pragma "omp barrier"
        if omp_get_thread_num() == 0
            # x must be 5 now.
            if x != 5
                bad = 1
            end
        else
            # x must be 5 now.
            if x != 5
                bad = 1
            end
        end
    end

    @test bad == 0

    return 0
end

main()
