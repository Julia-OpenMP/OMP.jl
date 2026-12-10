# Translated to Julia from libgomp/testsuite/libgomp.c/loop-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# pointers into buf are indices of buf
function test1()
    buf = zeros(Int16, 64)
    @pragma "omp parallel for" for p in 10:53
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 3:2:63
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 16:4:50
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 16:4:40
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 53:-1:10
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 63:-2:3
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 48:-4:16
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for" for p in 40:-4:16
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    return 0
end

function test2()
    buf = zeros(Cint, 64)
    @pragma "omp parallel for schedule(static, 3)" for p in 10:53
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 3:2:63
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 16:4:50
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 16:4:40
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 53:-1:10
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 63:-2:3
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 48:-4:16
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(static, 3)" for p in 40:-4:16
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    return 0
end

function test3()
    buf = zeros(Cint, 64)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 10:53
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 3:2:63
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 16:4:50
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 16:4:40
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 53:-1:10
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 63:-2:3
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 48:-4:16
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(dynamic, 3)" for p in 40:-4:16
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    return 0
end

function test4()
    buf = zeros(Cint, 64)
    @pragma "omp parallel for schedule(runtime)" for p in 10:53
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 3:2:63
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 16:4:50
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 16:4:40
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 53:-1:10
        buf[p+1] = 5
    end
    for i in 0:63
        @test buf[i+1] == 5 * (i >= 10 && i < 54)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 63:-2:3
        buf[p-2+1] = 6
    end
    for i in 0:63
        @test buf[i+1] == 6 * ((i & 1) != 0 && i <= 61)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 48:-4:16
        buf[p+2+1] = 7
    end
    for i in 0:63
        @test buf[i+1] == 7 * ((i & 3) == 2 && i >= 18 && i < 53)
    end
    fill!(buf, 0)
    @pragma "omp parallel for schedule(runtime)" for p in 40:-4:16
        buf[p+2+1] = -7
    end
    for i in 0:63
        @test buf[i+1] == -7 * ((i & 3) == 2 && i >= 18 && i <= 42)
    end
    return 0
end

function main()
    test1()
    test2()
    test3()
    omp_set_schedule(omp_sched_static, 0)
    test4()
    omp_set_schedule(omp_sched_static, 3)
    test4()
    omp_set_schedule(omp_sched_dynamic, 5)
    test4()
    omp_set_schedule(omp_sched_guided, 2)
    test4()
    return 0
end

main()
