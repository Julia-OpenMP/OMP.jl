# Translated to Julia from libgomp/testsuite/libgomp.c/pr35130.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/35130
using OMP, Test

function f1()
    a = Vector{Int}(undef, 4)
    function nested(x)
        a[x+1] = 42
    end

    for k in 0:3
        a[k+1] = 0
    end
    @pragma "omp parallel for" for k in 0:3
        nested(k)
    end

    @test !(a[1] != 42 || a[2] != 42 || a[3] != 42 || a[4] != 42)
end

function f2()
    a = Vector{Int}(undef, 4)
    function nested()
        function nested2(x)
            a[x+1] = 42
        end
        @pragma "omp parallel for" for l in 0:3
            nested2(l)
        end
    end

    for k in 0:3
        a[k+1] = 0
    end

    nested()

    @test !(a[1] != 42 || a[2] != 42 || a[3] != 42 || a[4] != 42)
end

function f3()
    a = Vector{Int}(undef, 4); b = Vector{Int}(undef, 4); c = Vector{Int}(undef, 4)
    function nested(x)
        a[x+1] = b[x+1] = c[x+1] = 42
    end

    for k in 0:3
        a[k+1] = b[k+1] = c[k+1] = 0
    end
    nested(0)

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            a[2] = 43
            b[2] = 43
        end
        @pragma "omp parallel" begin
            @pragma "omp single" begin
                b[3] = 44
                c[3] = 44
            end
        end
    end

    @test !(a[1] != 42 || a[2] != 43 || a[3] != 0 || a[4] != 0)
    @test !(b[1] != 42 || b[2] != 43 || b[3] != 44 || b[4] != 0)
    @test !(c[1] != 42 || c[2] != 0 || c[3] != 44 || c[4] != 0)
end

function f4()
    a = Vector{Int}(undef, 4); b = Vector{Int}(undef, 4); c = Vector{Int}(undef, 4)
    function nested()
        @pragma "omp parallel" begin
            @pragma "omp single" begin
                a[2] = 43
                b[2] = 43
            end
            @pragma "omp parallel" begin
                @pragma "omp single" begin
                    b[3] = 44
                    c[3] = 44
                end
            end
        end
    end

    for k in 0:3
        a[k+1] = b[k+1] = c[k+1] = k == 0 ? 42 : 0
    end
    nested()

    @test !(a[1] != 42 || a[2] != 43 || a[3] != 0 || a[4] != 0)
    @test !(b[1] != 42 || b[2] != 43 || b[3] != 44 || b[4] != 0)
    @test !(c[1] != 42 || c[2] != 0 || c[3] != 44 || c[4] != 0)
end

function main()
    f1()
    f2()
    f3()
    f4()
    return 0
end

main()
