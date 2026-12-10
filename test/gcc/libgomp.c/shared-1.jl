# Translated to Julia from libgomp/testsuite/libgomp.c/shared-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

struct Y
    l::Matrix{Int}
end

struct X
    y::Y
    b::Vector{Float32}
end

function parallel(a, b)
    A = [X(Y(Matrix{Int}(undef, 5, 10)), Vector{Float32}(undef, 10)) for i in 1:10, j in 1:5]
    a = b = 3

    for i in 0:9
        for j in 0:4
            A[i+1, j+1].y.l[4, 4] = -10
        end
    end

    @pragma "omp parallel shared(a, b, A) num_threads(5)" begin
        local i, j

        @pragma "omp atomic" a += omp_get_num_threads()

        @pragma "omp atomic" b += omp_get_num_threads()

        @pragma "omp for private(j)" for i in 0:9
            for j in 0:4
                A[i+1, j+1].y.l[4, 4] += 20
            end
        end
    end

    for i in 0:9
        for j in 0:4
            @test A[i+1, j+1].y.l[4, 4] == 10
        end
    end

    @test a == 28

    @test b == 28
end

function main()
    parallel(1, 2)
    return 0
end

main()
