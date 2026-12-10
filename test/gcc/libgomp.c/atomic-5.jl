# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# PR middle-end/36106
using OMP, Test

function do_test()
    d = 0.0
    @pragma "omp parallel for shared(d)" for i in 0:9
        @pragma "omp atomic" d += 1.0
    end
    @test d == 10.0
    return 0
end

function main()
    do_test()
    return 0
end

main()
