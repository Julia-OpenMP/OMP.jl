# Translated to Julia from libgomp/testsuite/libgomp.c/pr29947-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/29947
using OMP, Test

cnt::Int = 0

function test1(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static)" for i in j1:k1
            if i < j2 || i > k2
                e += 1
            end
            c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test2(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static)" for i in k1:-1:j1
            if i < j2 || i > k2
                e += 1
            end
            c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test3(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static, 1)" for i in j1:k1
            if i < j2 || i > k2
                e += 1
            end
            c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test4(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static, 1)" for i in k1:-1:j1
            if i < j2 || i > k2
                e += 1
            end
            c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test5(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static) ordered" for i in j1:k1
            if i < j2 || i > k2
                e += 1
            end
            @pragma "omp ordered" c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test6(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static) ordered" for i in k1:-1:j1
            if i < j2 || i > k2
                e += 1
            end
            @pragma "omp ordered" c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test7(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static, 1) ordered" for i in j1:k1
            if i < j2 || i > k2
                e += 1
            end
            @pragma "omp ordered" c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test8(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel reduction(+: e, c)" begin
        @pragma "omp for schedule(static, 1) ordered" for i in k1:-1:j1
            if i < j2 || i > k2
                e += 1
            end
            @pragma "omp ordered" c += 1
        end
        @pragma "omp atomic" global cnt += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test9(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static)" for i in j1:k1
        if i < j2 || i > k2
            e += 1
        end
        c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test10(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static)" for i in k1:-1:j1
        if i < j2 || i > k2
            e += 1
        end
        c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test11(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static, 1)" for i in j1:k1
        if i < j2 || i > k2
            e += 1
        end
        c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test12(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static, 1)" for i in k1:-1:j1
        if i < j2 || i > k2
            e += 1
        end
        c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test13(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static) ordered" for i in j1:k1
        if i < j2 || i > k2
            e += 1
        end
        @pragma "omp ordered" c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test14(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static) ordered" for i in k1:-1:j1
        if i < j2 || i > k2
            e += 1
        end
        @pragma "omp ordered" c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test15(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static, 1) ordered" for i in j1:k1
        if i < j2 || i > k2
            e += 1
        end
        @pragma "omp ordered" c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test16(j1, k1, j2, k2)
    e = 0; c = 0
    @pragma "omp parallel for reduction(+: e, c) schedule(static, 1) ordered" for i in k1:-1:j1
        if i < j2 || i > k2
            e += 1
        end
        @pragma "omp ordered" c += 1
    end
    @test !(e != 0 || (c != (j2 > k2) ? 0 : k2 - j2 + 1) != 0)
end

function test(j1, k1, j2, k2)
    test1(j1, k1, j2, k2)
    test2(j1, k1, j2, k2)
    test3(j1, k1, j2, k2)
    test4(j1, k1, j2, k2)
    test5(j1, k1, j2, k2)
    test6(j1, k1, j2, k2)
    test7(j1, k1, j2, k2)
    test8(j1, k1, j2, k2)
    test9(j1, k1, j2, k2)
    test10(j1, k1, j2, k2)
    test11(j1, k1, j2, k2)
    test12(j1, k1, j2, k2)
    test13(j1, k1, j2, k2)
    test14(j1, k1, j2, k2)
    test15(j1, k1, j2, k2)
    test16(j1, k1, j2, k2)
    return cnt
end

function main()
    test(1, 5, 1, 5)
    test(5, 5, 5, 5)
    test(5, 4, 5, 4)
    test(5, 1, 5, 1)
    return 0
end

main()
