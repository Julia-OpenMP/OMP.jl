# Translated to Julia from libgomp/testsuite/libgomp.c/teams-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

@noinline function foo(x, y, z, a, b)
    if x == 0
        for i in 0:63
            @pragma "omp parallel for shared(a, b)" for j in 0:31
                foo(3, i, j, a, b)
            end
        end
    elseif x == 1
        @pragma "omp distribute dist_schedule(static, 1)" for i in 0:63
            @pragma "omp parallel for shared(a, b)" for j in 0:31
                foo(3, i, j, a, b)
            end
        end
    elseif x == 2
        @pragma "omp parallel for shared(a, b)" for j in 0:31
            foo(3, y, j, a, b)
        end
    else
        @pragma "omp atomic" b[y+1] += z
        @pragma "omp atomic" a[] += 1
    end
end

@noinline function bar(x, y, z)
    a = Ref(8)
    b = Vector{Int}(undef, 64)
    for i in 0:63
        b[i+1] = i
    end
    foo(x, y, z, a, b)
    if x == 0
        if a[] != 8 + 64 * 32
            return 1
        end
        for i in 0:63
            if b[i+1] != i + 31 * 32 ÷ 2
                return 1
            end
        end
    elseif x == 1
        c = omp_get_num_teams()
        d = omp_get_team_num()
        e = d
        f = 0
        for i in 0:63
            if i == e
                if b[i+1] != i + 31 * 32 ÷ 2
                    return 1
                end
                f += 1
                e = e + c
            elseif b[i+1] != i
                return 1
            end
        end
        if a[] < 8 || a[] > 8 + f * 32
            return 1
        end
    elseif x == 2
        if a[] != 8 + 32
            return 1
        end
        for i in 0:63
            if b[i+1] != i + (i == y ? 31 * 32 ÷ 2 : 0)
                return 1
            end
        end
    elseif x == 3
        if a[] != 8 + 1
            return 1
        end
        for i in 0:63
            if b[i+1] != i + (i == y ? z : 0)
                return 1
            end
        end
    end
    return 0
end

function main()
    err = 0
    @pragma "omp teams reduction(+: err)" err += bar(0, 0, 0)
    @test err == 0
    @pragma "omp teams reduction(+: err)" err += bar(1, 0, 0)
    @test err == 0
    @pragma "omp teams reduction(+: err)" begin
        @pragma "omp distribute" for i in 0:63
            err += bar(2, i, 0)
        end
    end
    @test err == 0
    @pragma "omp teams reduction(+: err)" begin
        @pragma "omp distribute" for i in 0:63
            @pragma "omp parallel for reduction(+: err)" for j in 0:31
                err += bar(3, i, j)
            end
        end
    end
    @test err == 0
end

main()
