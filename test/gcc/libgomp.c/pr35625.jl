# Translated to Julia from libgomp/testsuite/libgomp.c/pr35625.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/35625
using OMP, Test

function main()
    @pragma "omp parallel" begin
        @pragma "omp for schedule(guided, 10)" for i in 0:10:1825
        end
        @pragma "omp for schedule(guided, 10)" for i in 0:-10:-1825
        end
    end
    return 0
end

main()
