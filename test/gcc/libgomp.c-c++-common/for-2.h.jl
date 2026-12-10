# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/for-2.h of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Included once per instantiation, after defining `F` and `S` (the directive `omp F S`) and
# `N(x)` (the name of function `x` in the instantiation).

if !@isdefined(VARS)
    const VARS = true
    const a = zeros(Int, 1500)
    const b = zeros(Float32, 10, 15, 10)
    function noreturn()
        while true
        end
    end

    const INT_MAX = typemax(Cint)
    const LONG_LONG_MAX = typemax(Clonglong)

    # `@F clause... loop`: the loop with the directive `omp F S clause...`
    macro F(args...)
        directive = join(filter(!isempty, ["omp", F, S, map(string, args[1:end-1])...]), " ")
        return esc(Expr(:macrocall, Symbol("@pragma"), __source__, directive, args[end]))
    end
end

@eval function $(N(:f0))()
    @F for i in 0:1500-1
        a[i+1] += 2
    end
end

@eval function $(N(:f1))()
    @F for i in Cuint(INT_MAX):Cuint(2):Cuint(3000)+Cuint(INT_MAX)-Cuint(1)
        a[((i - Cuint(INT_MAX)) >> 1) + 1] -= 2
    end
end

@eval function $(N(:f2))()
    @F for i in Culonglong(LONG_LONG_MAX)+4500-27:-3:Culonglong(LONG_LONG_MAX)-27+1
        a[(i + 26 - LONG_LONG_MAX) ÷ 3 + 1] -= 4
    end
end

@eval function $(N(:f3))(n1, n2, s3)
    @F for i in n1+23:-s3:n2-25+1
        a[i+48+1] += 7
    end
end

@eval function $(N(:f4))()
    @F for i in Cuint(30):Cuint(2):Cuint(20)-Cuint(1)
        a[i+1] += 10
    end
end

@eval function $(N(:f5))(n11, n12, n21, n22, n31, n32, s1, s2, s3)
    @F collapse(3) for v1 in n11:s1:n12-1
        for v2 in n21:s2:n22-1
            for v3 in n31:s3:n32-1
                b[v1+1, v2+1, v3+1] += 2.5
            end
        end
    end
end

@eval function $(N(:f6))(n11, n12, n21, n22, n31, n32, s1, s2, s3)
    @F collapse(3) for v1 in n11:s1:n12+1
        for v2 in n21:s2:n22+1
            for v3 in n31:s3:n32+1
                b[v1+1, v2÷2+1, v3+1] -= 4.5
            end
        end
    end
end

@eval function $(N(:f7))()
    @F collapse(3) for v1 in Cuint(0):Cuint(2):Cuint(20)-Cuint(1)
        for v2 in Culonglong(LONG_LONG_MAX)+16:-3:Culonglong(LONG_LONG_MAX)-29+1
            for v3 in Cuint(10):-1:Cuint(1)
                b[(v1 >> 1) + 1, (v2 - LONG_LONG_MAX + 64) ÷ 3 - 12 + 1, v3 - 1 + 1] += 5.5
            end
        end
    end
end

@eval function $(N(:f8))()
    @F collapse(3) for v1 in 0:2:20-1
        for v2 in 30:20-1
            for v3 in 10:-1:11  # C: v3 = 10; v3 < 0; v3-- (no iteration)
                b[v1+1, v2+1, v3+1] += 5.5
            end
        end
    end
end

@eval function $(N(:f9))()
    @F for i in 20:10-1
        a[i+1] += 2
        noreturn()
        a[i+1] -= 4
    end
end

@eval function $(N(:f10))()
    @F collapse(3) for i in 0:10-1
        for j in 10:8-1
            for k in -10:10-1
                b[i+1, j+1, k+1] += 4
                noreturn()
                b[i+1, j+1, k+1] -= 8
            end
        end
    end
end

@eval function $(N(:f11))(n)
    @F for i in 20:n-1
        a[i+1] += 8
        noreturn()
        a[i+1] -= 16
    end
end

@eval function $(N(:f12))(n)
    @F collapse(3) for i in 0:10-1
        for j in n:8-1
            for k in -10:10-1
                b[i+1, j+1, k+1] += 16
                noreturn()
                b[i+1, j+1, k+1] -= 32
            end
        end
    end
end

# int *i: index into a
@eval function $(N(:f13))()
    @F for i in 0:1500-1
        a[i+1] += 2
    end
end

# float *i, *j, *k: offsets from &b[0][0][0] in C's row-major layout
@eval function $(N(:f14))()
    @F collapse(3) for i in 0:10-1
        for j in 15*10:-10:0+1
            for k in 10:-1:0+1
                b[i+1, j ÷ 10 - 1 + 1, k - 1 + 1] -= 3.5
            end
        end
    end
end

@eval function $(N(:test))()
    for i in 0:1499
        a[i+1] = i - 25
    end
    $(N(:f0))()
    for i in 0:1499
        a[i+1] != i - 23 && return 1
    end
    $(N(:f1))()
    for i in 0:1499
        a[i+1] != i - 25 && return 1
    end
    $(N(:f2))()
    for i in 0:1499
        a[i+1] != i - 29 && return 1
    end
    $(N(:f3))(1500 - 1 - 23 - 48, -1 + 25 - 48, 1)
    for i in 0:1499
        a[i+1] != i - 22 && return 1
    end
    $(N(:f3))(1500 - 1 - 23 - 48, 1500 - 1, 7)
    for i in 0:1499
        a[i+1] != i - 22 && return 1
    end
    $(N(:f4))()
    for i in 0:1499
        a[i+1] != i - 22 && return 1
    end
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] = i - 2.5 + 1.5 * j - 1.5 * k
    end
    $(N(:f5))(0, 10, 0, 15, 0, 10, 1, 1, 1)
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i + 1.5 * j - 1.5 * k && return 1
    end
    $(N(:f5))(0, 10, 30, 15, 0, 10, 4, 5, 6)
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i + 1.5 * j - 1.5 * k && return 1
    end
    $(N(:f6))(9, -1, 29, 0, 9, -1, -1, -2, -1)
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i - 4.5 + 1.5 * j - 1.5 * k && return 1
    end
    $(N(:f7))()
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i + 1.0 + 1.5 * j - 1.5 * k && return 1
    end
    $(N(:f8))()
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i + 1.0 + 1.5 * j - 1.5 * k && return 1
    end
    $(N(:f9))()
    $(N(:f10))()
    $(N(:f11))(10)
    $(N(:f12))(12)
    for i in 0:1499
        a[i+1] != i - 22 && return 1
    end
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i + 1.0 + 1.5 * j - 1.5 * k && return 1
    end
    $(N(:f13))()
    $(N(:f14))()
    for i in 0:1499
        a[i+1] != i - 20 && return 1
    end
    for i in 0:9, j in 0:14, k in 0:9
        b[i+1, j+1, k+1] != i - 2.5 + 1.5 * j - 1.5 * k && return 1
    end
    return 0
end
