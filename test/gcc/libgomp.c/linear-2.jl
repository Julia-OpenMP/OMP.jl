# Translated to Julia from libgomp/testsuite/libgomp.c/linear-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/106548.
using OMP, Test

const a = zeros(Int, 256)

function f1(i::Cint)
    @pragma "omp parallel for simd linear(i: 4)" for j in Cint(16):Cint(63)
        a[i+1] = j
        i += Cint(4)
    end
    return i
end

function f2(i::Cshort, k::Cchar)
    @pragma "omp parallel for simd linear(i: k + 1)" for j in Clong(16):Clong(63)
        a[i+1] = j
        i += Cshort(4)
    end
    return i
end

function f3(i::Clonglong, k::Clonglong)
    @pragma "omp parallel for simd linear(i: k)" for j in Cshort(16):Cshort(63)
        a[i+1] = j
        i += 4
    end
    return i
end

function f4(i::Cint)
    @pragma "omp parallel for simd linear(i: 4) schedule(static, 3)" for j in Cint(16):Cint(63)
        a[i+1] = j
        i += Cint(4)
    end
    return i
end

function f5(i::Cshort, k::Cchar)
    @pragma "omp parallel for simd linear(i: k + 1) schedule(static, 5)" for j in Clong(16):Clong(63)
        a[i+1] = j
        i += Cshort(4)
    end
    return i
end

function f6(i::Clonglong, k::Clonglong)
    @pragma "omp parallel for simd linear(i: k) schedule(static, 7)" for j in Cshort(16):Cshort(63)
        a[i+1] = j
        i += 4
    end
    return i
end

function f7(i::Cint)
    @pragma "omp parallel for simd linear(i: 4) schedule(dynamic, 3)" for j in Cint(16):Cint(63)
        a[i+1] = j
        i += Cint(4)
    end
    return i
end

function f8(i::Cshort, k::Cchar)
    @pragma "omp parallel for simd linear(i: k + 1) schedule(dynamic, 5)" for j in Clong(16):Clong(63)
        a[i+1] = j
        i += Cshort(4)
    end
    return i
end

function f9(i::Clonglong, k::Clonglong)
    @pragma "omp parallel for simd linear(i: k) schedule(dynamic, 7)" for j in Cshort(16):Cshort(63)
        a[i+1] = j
        i += 4
    end
    return i
end

function f10(i::Cint, step::Clong)
    @pragma "omp parallel for simd linear(i: 4)" for j in Cint(16):Cint(step):Cint(111)
        a[i+1] = j ÷ 2 + 8
        i += Cint(4)
    end
    return i
end

function f11(i::Cshort, k::Cchar, step::Cchar)
    @pragma "omp parallel for simd linear(i: k + 1)" for j in Clong(16):Clong(step):Clong(111)
        a[i+1] = j ÷ 2 + 8
        i += Cshort(4)
    end
    return i
end

function f12(i::Clonglong, k::Clonglong, step::Cint)
    @pragma "omp parallel for simd linear(i: k)" for j in Cshort(16):Cshort(step):Cshort(111)
        a[i+1] = j ÷ 2 + 8
        i += 4
    end
    return i
end

function f13(i::Cint, step::Clonglong)
    @pragma "omp parallel for simd linear(i: 4) schedule(static, 3)" for j in Cint(16):Cint(step):Cint(111)
        a[i+1] = j ÷ 2 + 8
        i += Cint(4)
    end
    return i
end

function f14(i::Cshort, k::Cchar, step::Cint)
    @pragma "omp parallel for simd linear(i: k + 1) schedule(static, 5)" for j in Clong(16):Clong(step):Clong(111)
        a[i+1] = j ÷ 2 + 8
        i += Cshort(4)
    end
    return i
end

function f15(i::Clonglong, k::Clonglong, step::Clong)
    @pragma "omp parallel for simd linear(i: k) schedule(static, 7)" for j in Cshort(16):Cshort(step):Cshort(111)
        a[i+1] = j ÷ 2 + 8
        i += 4
    end
    return i
end

function f16(i::Cint, step::Clonglong)
    @pragma "omp parallel for simd linear(i: 4) schedule(dynamic, 3)" for j in Cint(16):Cint(step):Cint(111)
        a[i+1] = j ÷ 2 + 8
        i += Cint(4)
    end
    return i
end

function f17(i::Cshort, k::Cchar, step::Cint)
    @pragma "omp parallel for simd linear(i: k + 1) schedule(dynamic, 5)" for j in Clong(16):Clong(step):Clong(111)
        a[i+1] = j ÷ 2 + 8
        i += Cshort(4)
    end
    return i
end

function f18(i::Clonglong, k::Clonglong, step::Clong)
    @pragma "omp parallel for simd linear(i: k) schedule(dynamic, 7)" for j in Cshort(16):Cshort(step):Cshort(111)
        a[i+1] = j ÷ 2 + 8
        i += 4
    end
    return i
end

function TEST(x)
    @test x == 8 + 48 * 4
    for i in 0:255
        @test a[i+1] == (((i & 3) == 0 && i >= 8 && i < 8 + 48 * 4) ? ((i - 8) ÷ 4) + 16 : 0)
    end
    fill!(a, 0)
end

function main()
    TEST(f1(Cint(8)))
    TEST(f2(Cshort(8), Cchar(3)))
    TEST(f3(Clonglong(8), Clonglong(4)))
    TEST(f4(Cint(8)))
    TEST(f5(Cshort(8), Cchar(3)))
    TEST(f6(Clonglong(8), Clonglong(4)))
    TEST(f7(Cint(8)))
    TEST(f8(Cshort(8), Cchar(3)))
    TEST(f9(Clonglong(8), Clonglong(4)))
    TEST(f10(Cint(8), Clong(2)))
    TEST(f11(Cshort(8), Cchar(3), Cchar(2)))
    TEST(f12(Clonglong(8), Clonglong(4), Cint(2)))
    TEST(f13(Cint(8), Clonglong(2)))
    TEST(f14(Cshort(8), Cchar(3), Cint(2)))
    TEST(f15(Clonglong(8), Clonglong(4), Clong(2)))
    TEST(f16(Cint(8), Clonglong(2)))
    TEST(f17(Cshort(8), Cchar(3), Cint(2)))
    TEST(f18(Clonglong(8), Clonglong(4), Clong(2)))
end

main()
