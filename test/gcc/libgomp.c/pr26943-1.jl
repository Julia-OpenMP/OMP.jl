# Translated to Julia from libgomp/testsuite/libgomp.c/pr26943-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c++/26943
using OMP, Test

n::Int = 6

function main()
    x = 0
    omp_set_dynamic(0)
    @pragma "omp parallel for num_threads(16) firstprivate(n) lastprivate(n) schedule(static, 1) reduction(+: x)" for i in 0:15
        if n != 6
            x += 1
        end
        global n = i
    end
    @test x == 0 && n == 15
    return 0
end

main()
