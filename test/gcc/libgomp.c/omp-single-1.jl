# Translated to Julia from libgomp/testsuite/libgomp.c/omp-single-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    i = 0

    @pragma "omp parallel shared(i)" begin
        @pragma "omp single" begin
            i += 1
        end
    end

    @test i == 1

    return 0
end

main()
