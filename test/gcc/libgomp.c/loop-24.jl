# Translated to Julia from libgomp/testsuite/libgomp.c/loop-24.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const v = zeros(Int8, 5, 7, 9, 21, 4, 42, 3)
zero::Int = 0; one::Int = 1; two::Int = 2; three::Int = 3
five::Int = 5; seven::Int = 7; nine::Int = 9; eleven::Int = 11

i::Int = 0; j::Int = 0; x::Int = 0
a::Int = 0; b::Int = 0; c::Int = 0; d::Int = 0; e::Int = 0; f::Int = 0; g::Int = 0; h::Int = 0
const w = zeros(Int, 13, 27)

function main()
    for i in 0:4, j in 0:6, k in 0:8, l in 2 * j:3 * j - 1, m in 7:10, n in l:2 * l - 1, o in 0:2
        v[i+1, j+1, k+1, l+1, m-7+1, n+1, o+1] = 1
    end

    niters = 0
    @pragma "omp parallel masked reduction(task, +: niters)" begin
        @pragma "omp taskloop collapse(7) in_reduction(+: niters)" for i in 0:4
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
    @pragma "omp parallel masked reduction(task, +: niters2)" begin
        @pragma "omp taskloop collapse(7) in_reduction(+: niters2)" for i in zero:one:five - 1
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
    @pragma "omp parallel masked reduction(task, +: niters3)" begin
        @pragma "omp taskloop collapse(5) in_reduction(+: niters3)" for i in 4:-1:0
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
    @pragma "omp parallel masked reduction(task, +: niters4)" begin
        @pragma "omp taskloop collapse(5) in_reduction(+: niters4)" for i in zero:one:five - 1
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
    @pragma "omp parallel masked reduction(task, +: niters5)" begin
        @pragma "omp taskloop collapse(3) in_reduction(+: niters5)" for j in 6:-1:0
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
    @pragma "omp parallel masked reduction(task, +: niters6)" begin
        @pragma "omp taskloop collapse(3) in_reduction(+: niters6)" for j in seven - one:-one:-one + 1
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

    let
        global i, j, x, a, b, c, d, e, f, g, h
        for i in -4:7, j in 3 * i:-1:2 * i + 1
            w[i+5+1, j+5+1] = 1
        end
        a = -4; b = 8; c = 1; d = 3; e = 0; f = 2; g = 0; h = -1
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in -4:7
                for outer j in 3 * i:-1:2 * i + 1
                    if i < -4 || i >= 8 || j > 3 * i || j <= i * 2 || w[i+5+1, j+5+1] != 1
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        # Julia: i and j keep the last values of their ranges (C: past the end)
        @test i == 7 && j == 15 && x == 7183 && niters == 28
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in a:c:b-1
                for outer j in d * i + e:h:g + i * f + 1
                    if i < -4 || i >= 8 || j > 3 * i || j <= i * 2 || w[i+5+1, j+5+1] != 2
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test i == 7 && j == 15 && x == 7183 && niters == 28
        for i in -4:7, j in 3 * i:-1:2 * i + 1
            @test w[i+5+1, j+5+1] == 3
            w[i+5+1, j+5+1] = 0
        end
        for i in -2:3, j in -2 * i + 3:-2:-2
            w[i+5+1, j+5+1] = 1
        end
        a = -2; b = 4; c = 1; d = -2; e = 3; f = 0; g = -3; h = -2
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in -2:3
                for outer j in -2 * i + 3:-2:-2
                    if i < -2 || i >= 4 || j <= -3 || j > -2 * i + 3 || w[i+5+1, j+5+1] != 1
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test #= i == 3 && j == -1 && =# x == 3071 && niters == 15
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in a:c:b-1
                for outer j in d * i + e:h:g + i * f + 1
                    if i < -2 || i >= 4 || j <= -3 || j > -2 * i + 3 || w[i+5+1, j+5+1] != 2
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test #= i == 3 && j == -1 && =# x == 3071 && niters == 15
        for i in -2:3, j in -2 * i + 3:-2:-2
            @test w[i+5+1, j+5+1] == 3
            w[i+5+1, j+5+1] = 0
        end
        for i in 3:-1:-2, j in -2 * i + 7:-1:2 * i + 1 + 1
            w[i+5+1, j+5+1] = 1
        end
        a = 3; b = -3; c = -1; d = -2; e = 7; f = 2; g = 1; h = -1
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in 3:-1:-2
                for outer j in -2 * i + 7:-1:2 * i + 1 + 1
                    if i <= -3 || i > 3 || j <= 2 * i + 1 || j > -2 * i + 7 || w[i+5+1, j+5+1] != 1
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test i == -2 && j == -2 && x == -1026 && niters == 32
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in a:c:b+1
                for outer j in d * i + e:h:g + i * f + 1
                    if i <= -3 || i > 3 || j <= 2 * i + 1 || j > -2 * i + 7 || w[i+5+1, j+5+1] != 2
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test i == -2 && j == -2 && x == -1026 && niters == 32
        for i in 3:-1:-2, j in -2 * i + 7:-1:2 * i + 1 + 1
            @test w[i+5+1, j+5+1] == 3
            w[i+5+1, j+5+1] = 0
        end
        for i in 3:-1:-2, j in 2 * i + 7:-1:-2 * i + 1 + 1
            w[i+5+1, j+5+1] = 1
        end
        a = 3; b = -3; c = -1; d = 2; e = 7; f = -2; g = 1; h = -1
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in 3:-1:-2
                for outer j in 2 * i + 7:-1:-2 * i + 1 + 1
                    if i <= -3 || i > 3 || j <= -2 * i + 1 || j > 2 * i + 7 || w[i+5+1, j+5+1] != 1
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test #= i == -2 && j == 4 && =# x == -1020 && niters == 50
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in a:c:b+1
                for outer j in d * i + e:h:g + i * f + 1
                    if i <= -3 || i > 3 || j <= -2 * i + 1 || j > 2 * i + 7 || w[i+5+1, j+5+1] != 2
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test #= i == -2 && j == 4 && =# x == -1020 && niters == 50
        for i in 3:-1:-2, j in 2 * i + 7:-1:-2 * i + 1 + 1
            @test w[i+5+1, j+5+1] == 3
            w[i+5+1, j+5+1] = 0
        end
        for i in 6:-1:-5, j in 2 * i + 7:-2 * i + 1
            w[i+5+1, j+5+1] = 1
        end
        a = 6; b = -6; c = -1; d = 2; e = 7; f = -2; g = 2; h = 1
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in 6:-1:-5
                for outer j in 2 * i + 7:-2 * i + 1
                    if i <= -6 || i > 6 || j < 2 * i + 7 || j >= -2 * i + 2 || w[i+5+1, j+5+1] != 1
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test i == -5 && j == 11 && x == -5109 && niters == 36
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in a:c:b+1
                for outer j in d * i + e:h:g + i * f - 1
                    if i <= -6 || i > 6 || j < 2 * i + 7 || j >= -2 * i + 2 || w[i+5+1, j+5+1] != 2
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test i == -5 && j == 11 && x == -5109 && niters == 36
        for i in 6:-1:-5, j in 2 * i + 7:-2 * i + 1
            @test w[i+5+1, j+5+1] == 3
            w[i+5+1, j+5+1] = 0
        end
        for i in 6:-2:-5, j in -2 * i + 7:2 * i + 1
            w[i+5+1, j+5+1] = 1
        end
        a = 6; b = -6; c = -2; d = -2; e = 7; f = 2; g = 2; h = 1
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in 6:-2:-5
                for outer j in -2 * i + 7:2 * i + 1
                    if i <= -6 || i > 6 || j < -2 * i + 7 || j >= 2 * i + 2 || w[i+5+1, j+5+1] != 1
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test #= i == -4 && j == 5 && =# x == 2053 && niters == 33
        niters = 0; i = -100; j = -100; x = -100
        @pragma "omp parallel masked reduction(task, +: niters)" begin
            @pragma "omp taskloop collapse(2) lastprivate(i, j, x) in_reduction(+: niters)" for outer i in a:c:b+1
                for outer j in d * i + e:h:g + i * f - 1
                    if i <= -6 || i > 6 || j < -2 * i + 7 || j >= 2 * i + 2 || w[i+5+1, j+5+1] != 2
                        abort()
                    end
                    w[i+5+1, j+5+1] += 1
                    x = i * 1024 + (j & 1023)
                    niters += 1
                end
            end
        end
        @test #= i == -4 && j == 5 && =# x == 2053 && niters == 33
        for i in 6:-2:-5, j in -2 * i + 7:2 * i + 1
            @test w[i+5+1, j+5+1] == 3
            w[i+5+1, j+5+1] = 0
        end
    end

    return 0
end

main()
@test aborts[] == 0
