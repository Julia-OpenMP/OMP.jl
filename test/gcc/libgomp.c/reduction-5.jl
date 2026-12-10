# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# PR middle-end/36506
using OMP, Test

function main()
    sum, prod = 0, 1
    @pragma "omp parallel" begin
        @pragma "omp sections reduction(+: sum)" begin
            @pragma "omp section" begin
                sum += 2
            end
            @pragma "omp section" begin
                sum += 2
            end
            @pragma "omp section" begin
                sum += 2
            end
        end
    end
    @test sum == 6
    sum = 0
    @pragma "omp parallel sections reduction(+: sum)" begin
        @pragma "omp section" begin
            sum += 2
        end
        @pragma "omp section" begin
            sum += 2
        end
        @pragma "omp section" begin
            sum += 2
        end
    end
    @test sum == 6
    sum = 0
    @pragma "omp parallel" begin
        @pragma "omp sections reduction(+: sum) reduction(*: prod)" begin
            @pragma "omp section" begin
                sum += 2
                prod *= 2
            end
            @pragma "omp section" begin
                sum += 2
                prod *= 2
            end
            @pragma "omp section" begin
                sum += 2
                prod *= 2
            end
        end
    end
    @test sum == 6 && prod == 8
    sum = 0
    prod = 1
    @pragma "omp parallel sections reduction(+: sum) reduction(*: prod)" begin
        @pragma "omp section" begin
            sum += 2
            prod *= 2
        end
        @pragma "omp section" begin
            sum += 2
            prod *= 2
        end
        @pragma "omp section" begin
            sum += 2
            prod *= 2
        end
    end
    @test sum == 6 && prod == 8
    return 0
end

main()
