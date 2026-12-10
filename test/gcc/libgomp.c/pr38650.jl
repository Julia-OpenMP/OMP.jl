# Translated to Julia from libgomp/testsuite/libgomp.c/pr38650.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c++/38650
using OMP, Test

e::Int = 0

function main()
    j = 10
    global e = 0
    @pragma "omp parallel for reduction(+: e)" for i in 0:j-1
        global e += 1
    end
    @test e == 10
    global e = 0
    @pragma "omp parallel for reduction(+: e)" for i in 0:j-1
        global e += 1
    end
    @test e == 10
    global e = 0
    @pragma "omp parallel for reduction(+: e)" for i in 0:j-1
        global e += 1
    end
    @test e == 10
    global e = 0
    @pragma "omp parallel for reduction(+: e)" for i in 0:9
        global e += 1
    end
    @test e == 10
    global e = 0
    @pragma "omp parallel for reduction(+: e)" for i in 0:9
        global e += 1
    end
    @test e == 10
    global e = 0
    @pragma "omp parallel for reduction(+: e)" for i in 0:9
        global e += 1
    end
    @test e == 10
    return 0
end

main()
