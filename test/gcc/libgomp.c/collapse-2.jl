# Translated to Julia from libgomp/testsuite/libgomp.c/collapse-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    l = 0
    f = 0
    m1 = 4
    m2 = -5
    m3 = 17

    @pragma "omp parallel for num_threads(8) collapse(3) schedule(static, 9) reduction(+: l) firstprivate(f)" for i in -2:m1-1
        for j in m2:-3
            for k in 13:m3-1
                if omp_get_num_threads() == 8 &&
                   ((i + 2) * 12 + (j + 5) * 4 + (k - 13) !=
                    omp_get_thread_num() * 9 + ((f += 1) - 1))
                    l += 1
                end
            end
        end
    end
    @test l == 0
    return 0
end

main()
