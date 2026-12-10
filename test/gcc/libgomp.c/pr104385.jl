# Translated to Julia from libgomp/testsuite/libgomp.c/pr104385.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/104385
using OMP, Test

function main()
    j = 0
    @pragma "omp parallel shared(j) num_threads(2)" begin
        @pragma "omp barrier"
        @pragma "omp masked" begin
            @pragma "omp task shared(j)" begin
                @pragma "omp task depend(out: j) shared(j)" begin
                    Libc.systemsleep(0.01)
                    j = 1
                end

                @pragma "omp task depend(inout: j) shared(j)" j += 1
            end
        end
    end
    @test j == 2
end

main()
