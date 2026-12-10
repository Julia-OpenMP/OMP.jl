# Translated to Julia from libgomp/testsuite/libgomp.c/loop-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const LONG_MAX = typemax(Clong)

function main()
    e = 0
    @pragma "omp parallel num_threads(4) reduction(+: e)" begin
        @pragma "omp for schedule(dynamic, 1)" for i in LONG_MAX-30001:10000:LONG_MAX-10001
            if i != LONG_MAX - 30001 &&
               i != LONG_MAX - 20001 &&
               i != LONG_MAX - 10001
                e = 1
            end
        end
        @pragma "omp for schedule(dynamic, 1)" for i in -LONG_MAX+30000:-10000:-LONG_MAX+10000
            if i != -LONG_MAX + 30000 &&
               i != -LONG_MAX + 20000 &&
               i != -LONG_MAX + 10000
                e = 1
            end
        end
    end
    @test e == 0
end

main()
