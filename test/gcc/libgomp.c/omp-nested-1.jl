# Translated to Julia from libgomp/testsuite/libgomp.c/omp-nested-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 1000

function foo()
    i = 0

    @pragma "omp parallel for num_threads(2) shared(i)" for j in 0:N-1
        @pragma "omp parallel num_threads(1) shared(i)" begin
            @pragma "omp atomic" i += 1
        end
    end

    return i
end

function main()
    @test foo() == N
    return 0
end

main()
