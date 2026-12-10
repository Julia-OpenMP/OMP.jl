# Translated to Julia from libgomp/testsuite/libgomp.c/loop-26.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const v = zeros(Int8, 5, 7, 9, 21, 4, 42, 3)
# pointers into int a[84] -> indices: &a[42] -> 42
zero::Int = 42
two::Int = 42 + 2
three::Int = 42 + 3
five::Int = 42 + 5
seven::Int = 42 + 7
nine::Int = 42 + 9
eleven::Int = 42 + 11
minusone::Int = 42 - 1
zeroi::Int = 0; onei::Int = 1; twoi::Int = 2; threei::Int = 3; fivei::Int = 5

function main()
    for i in 0:4, j in 0:6, k in 0:8, l in j:5 + j - 1, m in 7:10, n in 0:l - 2 - 1, o in 0:2
        v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] = 1
    end

    niters = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(7) reduction(+: niters)" for i in 0:4
            for j in 42:42 + 7 - 1
                for k in 42:42 + 9 - 1
                    for l in j:5 + j - 1
                        for m in 42 + 7:42 + 11 - 1
                            for n in 42:l - 2 - 1
                                for o in 42:42 + 3 - 1
                                    niters += 1
                                    if i < 0 || i >= 5 ||
                                       j - 42 < 0 || j - 42 >= 7 ||
                                       k - 42 < 0 || k - 42 >= 9 ||
                                       l - 42 < 0 || l >= j + 5 ||
                                       m - 42 < 7 || m - 42 >= 11 ||
                                       n - 42 < 0 || n >= l - 2 ||
                                       o - 42 < 0 || o - 42 >= 3
                                        abort()
                                    end
                                    if v[i+1, j-42+1, k-42+1, l-42+1, m-(42+7)+1, n-42+1, o-42+1] != 1
                                        abort()
                                    end
                                    v[i+1, j-42+1, k-42+1, l-42+1, m-(42+7)+1, n-42+1, o-42+1] += 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    @test niters == 58860

    niters2 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(7) reduction(+: niters2)" for i in zero:onei:five - 1
            for j in seven - onei:-onei:zero
                for k in nine - onei:-onei:zero
                    for l in j + zeroi:onei:fivei + j - 1
                        for m in eleven - onei:-onei:seven
                            for n in l - threei:-onei:zero
                                for o in zero:onei:three - 1
                                    niters2 += 1
                                    if i - 42 < 0 || i - 42 >= 5 ||
                                       j - 42 < 0 || j - 42 >= 7 ||
                                       k - 42 < 0 || k - 42 >= 9 ||
                                       l < j || l >= j + 5 ||
                                       m - 42 < 7 || m - 42 >= 11 ||
                                       n - 42 < 0 || n >= l - 2 ||
                                       o - 42 < 0 || o - 42 >= 3
                                        abort()
                                    end
                                    if v[i-42+1, j-42+1, k-42+1, l-42+1, m-(42+7)+1, n-42+1, o-42+1] != 2
                                        abort()
                                    end
                                    v[i-42+1, j-42+1, k-42+1, l-42+1, m-(42+7)+1, n-42+1, o-42+1] += 1
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    @test niters2 == 58860

    for i in 0:4, j in 0:6, k in 0:8, l in j:5 + j - 1, m in 7:10, n in 0:l - 2 - 1, o in 0:2
        @test v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] == 3
    end

    niters3 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(5) reduction(+: niters3)" for i in 42 + 4:-1:42 + 0
            for j in 42 + 6:-1:42 + 0
                for l in j + 4:-1:j
                    for n in l - 3:-1:42
                        for o in 42 + 2:-1:42 + 0
                            niters3 += 1
                            if i - 42 < 0 || i - 42 >= 5 ||
                               j - 42 < 0 || j - 42 >= 7 ||
                               l < j || l >= j + 5 ||
                               n - 42 < 0 || n >= l - 2 ||
                               o - 42 < 0 || o - 42 >= 3
                                abort()
                            end
                            if v[i-42+1, j-42+1, 1, l-42+1, 1, n-42+1, o-42+1] != 3
                                abort()
                            end
                            v[i-42+1, j-42+1, 1, l-42+1, 1, n-42+1, o-42+1] += 1
                        end
                    end
                end
            end
        end
    end

    @test niters3 == 1635

    niters4 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(5) reduction(+: niters4)" for i in zero:onei:five - 1
            for j in zero:onei:seven - onei
                for l in zeroi + j:onei:j + fivei - 1
                    for n in zero:onei:l - threei
                        for o in zeroi:onei:threei - 1
                            niters4 += 1
                            if i - 42 < 0 || i - 42 >= 5 ||
                               j - 42 < 0 || j - 42 >= 7 ||
                               l < j || l >= j + 5 ||
                               n - 42 < 0 || n >= l - 2 ||
                               o < 0 || o >= 3
                                abort()
                            end
                            if v[i-42+1, j-42+1, 1, l-42+1, 1, n-42+1, o+1] != 4
                                abort()
                            end
                            v[i-42+1, j-42+1, 1, l-42+1, 1, n-42+1, o+1] += 1
                        end
                    end
                end
            end
        end
    end

    @test niters4 == 1635

    for i in 0:4, j in 0:6, l in j:j + 5 - 1, n in 0:l - 2 - 1, o in 0:2
        @test v[i+1, j+1, 1, l+1, 1, n+1, o+1] == 5
    end

    niters5 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(3) reduction(+: niters5)" for j in 42 + 6:-1:42
            for l in j + 0:j + 4
                for n in l - 3:-1:42 - 1 + 1
                    niters5 += 1
                    if j - 42 < 0 || j - 42 >= 7 ||
                       l < j || l >= j + 5 ||
                       n < 42 || n >= l - 2
                        abort()
                    end
                    if v[1, j-42+1, 1, l-42+1, 1, n-42+1, 1] != 5
                        abort()
                    end
                    v[1, j-42+1, 1, l-42+1, 1, n-42+1, 1] += 1
                end
            end
        end
    end

    @test niters5 == 109

    niters6 = 0
    @pragma "omp parallel" begin
        @pragma "omp for collapse(3) reduction(+: niters6)" for j in seven - onei:-onei:minusone + 1
            for l in j + threei + onei:-onei:j
                for n in l - threei:-onei:minusone + 1
                    niters6 += 1
                    if j - 42 < 0 || j - 42 >= 7 ||
                       l < j || l >= j + 5 ||
                       n < 42 || n >= l - 2
                        abort()
                    end
                    if v[1, j-42+1, 1, l-42+1, 1, n-42+1, 1] != 6
                        abort()
                    end
                    v[1, j-42+1, 1, l-42+1, 1, n-42+1, 1] += 1
                end
            end
        end
    end

    @test niters6 == 109

    for j in 0:6, l in j:j + 5 - 1, n in 0:l - 2 - 1
        @test v[1, j+1, 1, l+1, 1, n+1, 1] == 7
    end

    return 0
end

main()
@test aborts[] == 0
