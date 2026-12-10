# Translated to Julia from libgomp/testsuite/libgomp.c/teams-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/96459
using OMP, Test

function main()
    niters = 0
    @pragma "omp teams reduction(+: niters)" begin
        @pragma "omp distribute collapse(3)" for i in 0:2
            for j in 0:2:7
                for k in 0:3:24
                    niters += 1
                end
            end
        end
    end
    @test niters == 108
end

main()
