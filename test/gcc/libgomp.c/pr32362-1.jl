# Translated to Julia from libgomp/testsuite/libgomp.c/pr32362-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/32362
using OMP, Test

# static variables of main
a::Int = 2
b::Int = 4

function main()
    n = [-1, -1, -1, -1]
    omp_set_num_threads(4)
    omp_set_dynamic(0)
    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested(1), removed in OpenMP 6.1
    @pragma "omp parallel private(b)" begin
        global b = omp_get_thread_num()
        @pragma "omp parallel firstprivate(a)" begin
            global a = (omp_get_thread_num() + a) + 1
            if b == omp_get_thread_num()
                n[omp_get_thread_num()+1] = a + (b << 4)
            end
        end
    end
    @test n[1] == 3
    @test !(n[4] != -1 &&
            (n[2] != 0x14 || n[3] != 0x25 || n[4] != 0x36))
    return 0
end

main()
