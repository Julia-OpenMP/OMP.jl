# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/order-reproducible-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    a = Vector{Int}(undef, 128)
    @pragma "omp teams num_teams(5)" begin
        @pragma "omp loop bind(teams)" for i in 0:127
            a[i+1] = i
            if i == 0
                Libc.systemsleep(20e-6)
            elseif i == 17
                Libc.systemsleep(40e-6)
            end
        end
        @pragma "omp loop bind(teams)" for i in 0:127
            a[i+1] += i
        end
    end
    for i in 0:127
        @test a[i+1] == 2 * i
    end
    @pragma "omp teams num_teams(5)" begin
        @pragma "omp loop bind(teams) order(concurrent)" for i in 0:127
            a[i+1] *= 2
            if i == 1
                Libc.systemsleep(20e-6)
            elseif i == 13
                Libc.systemsleep(40e-6)
            end
        end
        @pragma "omp loop bind(teams) order(concurrent)" for i in 0:127
            a[i+1] += i
        end
    end
    for i in 0:127
        @test a[i+1] == 5 * i
    end
    @pragma "omp teams num_teams(5)" begin
        @pragma "omp loop bind(teams) order(reproducible: concurrent)" for i in 0:127
            a[i+1] *= 2
            if i == 2
                Libc.systemsleep(20e-6)
            elseif i == 105
                Libc.systemsleep(40e-6)
            end
        end
        @pragma "omp loop bind(teams) order(reproducible: concurrent)" for i in 0:127
            a[i+1] += i
        end
    end
    for i in 0:127
        @test a[i+1] == 11 * i
    end
end

main()
