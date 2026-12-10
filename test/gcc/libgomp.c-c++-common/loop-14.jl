# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/loop-14.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

ji::Int = 100
ki::Int = 2
ju::Cuint = 100
ku::Cuint = 2
jll::Clonglong = 100
kll::Clonglong = 2
jull::Culonglong = 100
kull::Culonglong = 2
l::Culonglong = 0

function f0()
    @pragma "omp for reduction(+: l) schedule(static, 2)" for i in ji:ki-1
        global l += 1
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) schedule(static, 2)" for i in ji:ki-1
        global l += 1
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j in 0:3
        for i in ji:ki-1
            for k in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in 0:3
        for i in ji:ki-1
            for k in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in Cuint(0):Cuint(3)
        for i in ji:ki-1
            for k2 in Cuint(0):Cuint(2):Cuint(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in Cuint(0):Cuint(3)
        for i in ji:ki-1
            for k2 in Cuint(0):Cuint(2):Cuint(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in 0:3
        for i in ji:ki-1
            for k in ki+10:2:ji-10-1
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in ki+10:ji-10-1
        for i in ji:ki-1
            for k in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
end

function f1()
    @pragma "omp for reduction(+: l) schedule(static, 2)" for i in ju:ku-Cuint(1)
        global l += 1
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) schedule(static, 2)" for i in ju:ku-Cuint(1)
        global l += 1
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j in Cuint(0):Cuint(3)
        for i in ju:ku-Cuint(1)
            for k in Cuint(0):Cuint(2):Cuint(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in Cuint(0):Cuint(3)
        for i in ju:ku-Cuint(1)
            for k in Cuint(0):Cuint(2):Cuint(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in 0:3
        for i in ju:ku-Cuint(1)
            for k2 in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in 0:3
        for i in ju:ku-Cuint(1)
            for k2 in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in Cuint(0):Cuint(3)
        for i in ju:ku-Cuint(1)
            for k in ku:Cuint(2):ju-Cuint(1)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in ku:ju-Cuint(1)
        for i in ju:ku-Cuint(1)
            for k in Cuint(0):Cuint(2):Cuint(4)
                global l += 1
            end
        end
    end
    @test l == 0
end

function f2()
    @pragma "omp for reduction(+: l) schedule(static, 2)" for i in jll:kll-1
        global l += 1
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) schedule(static, 2)" for i in jll:kll-1
        global l += 1
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j in 0:3
        for i in jll:kll-1
            for k in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in 0:3
        for i in jll:kll-1
            for k in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in Culonglong(0):Culonglong(3)
        for i in jll:kll-1
            for k2 in Culonglong(0):Culonglong(2):Culonglong(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in Culonglong(0):Culonglong(3)
        for i in jll:kll-1
            for k2 in Culonglong(0):Culonglong(2):Culonglong(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in 0:3
        for i in jll:kll-1
            for k in kll:2:jll-1
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in kll:jll-1
        for i in jll:kll-1
            for k in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
end

function f3()
    @pragma "omp for reduction(+: l) schedule(static, 2)" for i in jull:kull-Culonglong(1)
        global l += 1
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) schedule(static, 2)" for i in jull:kull-Culonglong(1)
        global l += 1
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j in Culonglong(0):Culonglong(3)
        for i in jull:kull-Culonglong(1)
            for k in Culonglong(0):Culonglong(2):Culonglong(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in Culonglong(0):Culonglong(3)
        for i in jull:kull-Culonglong(1)
            for k in Culonglong(0):Culonglong(2):Culonglong(4)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in 0:3
        for i in jull:kull-Culonglong(1)
            for k2 in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j2 in 0:3
        for i in jull:kull-Culonglong(1)
            for k2 in 0:2:4
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in Culonglong(0):Culonglong(3)
        for i in jull:kull-Culonglong(1)
            for k in kull:Culonglong(2):jull-Culonglong(1)
                global l += 1
            end
        end
    end
    @test l == 0
    @pragma "omp parallel for reduction(+: l) collapse(3) schedule(static, 2)" for j in kull:jull-Culonglong(1)
        for i in jull:kull-Culonglong(1)
            for k in Culonglong(0):Culonglong(2):Culonglong(4)
                global l += 1
            end
        end
    end
    @test l == 0
end

function main()
    f0()
    f1()
    f2()
    f3()
end

main()
