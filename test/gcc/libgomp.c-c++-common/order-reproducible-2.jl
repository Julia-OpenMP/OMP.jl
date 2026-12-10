# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/order-reproducible-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    a = Vector{Int}(undef, 128)
    @pragma "omp parallel num_threads(8)" begin
        @pragma "omp barrier"
        @pragma "omp for nowait schedule(dynamic, 2) order(reproducible: concurrent)" for i in 0:127
            a[i+1] = i
            if i == 0
                Libc.systemsleep(20e-6)
            elseif i == 17
                Libc.systemsleep(40e-6)
            end
        end
        @pragma "omp for nowait schedule(dynamic, 2) order(reproducible: concurrent)" for i in 0:127
            a[i+1] += i
        end
    end
    for i in 0:127
        @test a[i+1] == 2 * i
    end
end

main()
