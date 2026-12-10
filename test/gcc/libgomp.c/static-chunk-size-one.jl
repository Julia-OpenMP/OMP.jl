# Translated to Julia from libgomp/testsuite/libgomp.c/static-chunk-size-one.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function bar()
    a = 0

    @pragma "omp parallel for num_threads(3) reduction(+: a) schedule(static, 1)" for i in 0:9
        a += i
    end

    return a
end

function main()
    res = bar()
    @test res == 45
end

main()
