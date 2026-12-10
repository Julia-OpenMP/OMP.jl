# Translated to Julia from libgomp/testsuite/libgomp.c/loop-17.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const v = zeros(Int8, 5, 7, 9, 21, 4, 42, 3)
zero::Int = 0; one::Int = 1; two::Int = 2; three::Int = 3
five::Int = 5; seven::Int = 7; nine::Int = 9; eleven::Int = 11

function main()
    for i in 0:4, j in 0:6, k in 0:8, l in 2 * j:3 * j - 1, m in 7:10, n in l:2 * l - 1, o in 0:2
        v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] = 1
    end

    niters = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(7) reduction(+: niters)" for i in 0:4
            for j in 0:6
                for k in 0:8
                    for l in 2 * j:3 * j - 1
                        for m in 7:10
                            for n in l:2 * l - 1
                                for o in 0:2
                                    niters += 1
                                    if i < 0 || i >= 5 ||
                                       j < 0 || j >= 7 ||
                                       k < 0 || k >= 9 ||
                                       l < 2 * j || l >= 3 * j ||
                                       m < 7 || m >= 11 ||
                                       n < l || n >= 2 * l ||
                                       o < 0 || o >= 3
                                        abort()
                                    end
                                    if v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] != 1
                                        abort()
                                    end
                                    v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] += 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    @test niters == 117180

    niters2 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(7) reduction(+: niters2)" for i in zero:one:five - 1
            for j in seven - one:-one:zero
                for k in nine - one:-one:zero
                    for l in two * j + zero:one:three * j - 1
                        for m in eleven - one:-one:seven
                            for n in two * l - one:-one:one * l - one + 1
                                for o in zero:one:three - 1
                                    niters2 += 1
                                    if i < 0 || i >= 5 ||
                                       j < 0 || j >= 7 ||
                                       k < 0 || k >= 9 ||
                                       l < 2 * j || l >= 3 * j ||
                                       m < 7 || m >= 11 ||
                                       n < l || n >= 2 * l ||
                                       o < 0 || o >= 3
                                        abort()
                                    end
                                    if v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] != 2
                                        abort()
                                    end
                                    v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] += 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    @test niters2 == 117180

    for i in 0:4, j in 0:6, k in 0:8, l in 2 * j:3 * j - 1, m in 7:10, n in l:2 * l - 1, o in 0:2
        @test v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] == 3
    end

    niters3 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(5) reduction(+: niters3)" for i in 4:-1:0
            for j in 6:-1:0
                for l in 3 * j - 1:-1:2 * j
                    for n in 2 * l + -1:-1:l - 1 + 1
                        for o in 2:-1:0
                            niters3 += 1
                            if i < 0 || i >= 5 ||
                               j < 0 || j >= 7 ||
                               l < 2 * j || l >= 3 * j ||
                               n < l || n >= 2 * l ||
                               o < 0 || o >= 3
                                abort()
                            end
                            if v[i+1, j+1, 1, l+1, 1, n+1, o+1] != 3
                                abort()
                            end
                            v[i+1, j+1, 1, l+1, 1, n+1, o+1] += 1
                        end
                    end
                end
            end
        end
    end

    @test niters3 == 3255

    niters4 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(5) reduction(+: niters4)" for i in zero:one:five - 1
            for j in zero:one:seven - one
                for l in j * two:one:three * j + zero - 1
                    for n in one * l:one:l * two - one
                        for o in zero:one:three - 1
                            niters4 += 1
                            if i < 0 || i >= 5 ||
                               j < 0 || j >= 7 ||
                               l < 2 * j || l >= 3 * j ||
                               n < l || n >= 2 * l ||
                               o < 0 || o >= 3
                                abort()
                            end
                            if v[i+1, j+1, 1, l+1, 1, n+1, o+1] != 4
                                abort()
                            end
                            v[i+1, j+1, 1, l+1, 1, n+1, o+1] += 1
                        end
                    end
                end
            end
        end
    end

    @test niters4 == 3255

    for i in 0:4, j in 0:6, l in 2 * j:3 * j - 1, n in l:2 * l - 1, o in 0:2
        @test v[i+1, j+1, 1, l+1, 1, n+1, o+1] == 5
    end

    niters5 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(3) reduction(+: niters5)" for j in 6:-1:0
            for l in 2 * j:3 * j - 1
                for n in 2 * l + -1:-1:l - 1 + 1
                    niters5 += 1
                    if j < 0 || j >= 7 ||
                       l < 2 * j || l >= 3 * j ||
                       n < l || n >= 2 * l
                        abort()
                    end
                    if v[1, j+1, 1, l+1, 1, n+1, 1] != 5
                        abort()
                    end
                    v[1, j+1, 1, l+1, 1, n+1, 1] += 1
                end
            end
        end
    end

    @test niters5 == 217

    niters6 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(3) reduction(+: niters6)" for j in seven - one:-one:-one + 1
            for l in j * three - one:-one:j * two + zero
                for n in two * l - one:-one:l - one + 1
                    niters6 += 1
                    if j < 0 || j >= 7 ||
                       l < 2 * j || l >= 3 * j ||
                       n < l || n >= 2 * l
                        abort()
                    end
                    if v[1, j+1, 1, l+1, 1, n+1, 1] != 6
                        abort()
                    end
                    v[1, j+1, 1, l+1, 1, n+1, 1] += 1
                end
            end
        end
    end

    @test niters6 == 217

    for j in 0:6, l in 2 * j:3 * j - 1, n in l:2 * l - 1
        @test v[1, j+1, 1, l+1, 1, n+1, 1] == 7
    end

    return 0
end

main()
@test aborts[] == 0
