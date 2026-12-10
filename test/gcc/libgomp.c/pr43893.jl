# Translated to Julia from libgomp/testsuite/libgomp.c/pr43893.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/43893
using OMP, Test

const INT_MAX = typemax(Cint)

function main()
    c = 0
    @pragma "omp parallel for reduction(+: c)" for i in Cuint(0):Cuint(1)-Cuint(1)
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for i in Cuint(0):Cuint(0)
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for j in -INT_MAX-Cint(1):-INT_MAX-Cint(1)
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for j in -INT_MAX-Cint(1):-INT_MAX-Cint(1)
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for i in StepRange(Cuint(2) * Cuint(INT_MAX) + Cuint(1), -1, Cuint(2) * Cuint(INT_MAX) + Cuint(1))
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for i in StepRange(Cuint(2) * Cuint(INT_MAX) + Cuint(1), -1, Cuint(2) * Cuint(INT_MAX) + Cuint(1))
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for j in INT_MAX:Cint(-1):INT_MAX-Cint(1)+Cint(1)
        c += 1
    end
    @test c == 1
    c = 0
    @pragma "omp parallel for reduction(+: c)" for j in INT_MAX:Cint(-1):INT_MAX
        c += 1
    end
    @test c == 1
    return 0
end

main()
