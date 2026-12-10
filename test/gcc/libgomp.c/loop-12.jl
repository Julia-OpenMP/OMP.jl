# Translated to Julia from libgomp/testsuite/libgomp.c/loop-12.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const LLONG_MAX = typemax(Clonglong)
const ULLONG_MAX = typemax(Culonglong)
const INT_MAX = typemax(Cint)

const arr = zeros(Cint, 6 * 5)

function set(loopidx, idx)
    @pragma "omp atomic" arr[loopidx*5+idx+1] += 1
end

function test(loopidx, count)
    for idx in 0:4
        @test arr[loopidx*5+idx+1] == (idx < count)
        arr[loopidx*5+idx+1] = 0
    end
end

function test1()
    e = 0

    @pragma "omp parallel reduction(+: e)" begin
        @pragma "omp for schedule(dynamic, 1) nowait" for i in LLONG_MAX - 30001:10000:LLONG_MAX - 10001
            if i == LLONG_MAX - 30001
                set(0, 0)
            elseif i == LLONG_MAX - 20001
                set(0, 1)
            elseif i == LLONG_MAX - 10001
                set(0, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(dynamic, 1) nowait" for i in -LLONG_MAX + 30000:-10000:-LLONG_MAX + 10000
            if i == -LLONG_MAX + 30000
                set(1, 0)
            elseif i == -LLONG_MAX + 20000
                set(1, 1)
            elseif i == -LLONG_MAX + 10000
                set(1, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(dynamic, 1) nowait" for j in Culonglong(20):LLONG_MAX + Culonglong(50):Culonglong(LLONG_MAX - 70)
            if j == 20
                set(2, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(dynamic, 1) nowait" for j in StepRange{Culonglong,Int128}(ULLONG_MAX - 3, -Int128(LLONG_MAX + Culonglong(50)), LLONG_MAX + Culonglong(70))
            if j == ULLONG_MAX - 3
                set(3, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(dynamic, 1) nowait" for j in LLONG_MAX - Culonglong(20000):Culonglong(10000):LLONG_MAX + Culonglong(10000)
            if j == LLONG_MAX - Culonglong(20000)
                set(4, 0)
            elseif j == LLONG_MAX - Culonglong(10000)
                set(4, 1)
            elseif j == LLONG_MAX
                set(4, 2)
            elseif j == LLONG_MAX + Culonglong(10000)
                set(4, 3)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(dynamic, 1) nowait" for i in -3 * Clonglong(INT_MAX) - 20000:INT_MAX + Clonglong(200):INT_MAX + Clonglong(10000)
            if i == -3 * Clonglong(INT_MAX) - 20000
                set(5, 0)
            elseif i == -2 * Clonglong(INT_MAX) - 20000 + 200
                set(5, 1)
            elseif i == -INT_MAX - Clonglong(20000) + 400
                set(5, 2)
            elseif i == -Clonglong(20000) + 600
                set(5, 3)
            elseif i == INT_MAX - Clonglong(20000) + 800
                set(5, 4)
            else
                e = 1
            end
        end
    end
    @test e == 0
    test(0, 3)
    test(1, 3)
    test(2, 1)
    test(3, 1)
    test(4, 4)
    test(5, 5)
    return 0
end

function test2()
    e = 0

    @pragma "omp parallel reduction(+: e)" begin
        @pragma "omp for schedule(guided, 1) nowait" for i in LLONG_MAX - 30001:10000:LLONG_MAX - 10001
            if i == LLONG_MAX - 30001
                set(0, 0)
            elseif i == LLONG_MAX - 20001
                set(0, 1)
            elseif i == LLONG_MAX - 10001
                set(0, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(guided, 1) nowait" for i in -LLONG_MAX + 30000:-10000:-LLONG_MAX + 10000
            if i == -LLONG_MAX + 30000
                set(1, 0)
            elseif i == -LLONG_MAX + 20000
                set(1, 1)
            elseif i == -LLONG_MAX + 10000
                set(1, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(guided, 1) nowait" for j in Culonglong(20):LLONG_MAX + Culonglong(50):Culonglong(LLONG_MAX - 70)
            if j == 20
                set(2, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(guided, 1) nowait" for j in StepRange{Culonglong,Int128}(ULLONG_MAX - 3, -Int128(LLONG_MAX + Culonglong(50)), LLONG_MAX + Culonglong(70))
            if j == ULLONG_MAX - 3
                set(3, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(guided, 1) nowait" for j in LLONG_MAX - Culonglong(20000):Culonglong(10000):LLONG_MAX + Culonglong(10000)
            if j == LLONG_MAX - Culonglong(20000)
                set(4, 0)
            elseif j == LLONG_MAX - Culonglong(10000)
                set(4, 1)
            elseif j == LLONG_MAX
                set(4, 2)
            elseif j == LLONG_MAX + Culonglong(10000)
                set(4, 3)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(guided, 1) nowait" for i in -3 * Clonglong(INT_MAX) - 20000:INT_MAX + Clonglong(200):INT_MAX + Clonglong(10000)
            if i == -3 * Clonglong(INT_MAX) - 20000
                set(5, 0)
            elseif i == -2 * Clonglong(INT_MAX) - 20000 + 200
                set(5, 1)
            elseif i == -INT_MAX - Clonglong(20000) + 400
                set(5, 2)
            elseif i == -Clonglong(20000) + 600
                set(5, 3)
            elseif i == INT_MAX - Clonglong(20000) + 800
                set(5, 4)
            else
                e = 1
            end
        end
    end
    @test e == 0
    test(0, 3)
    test(1, 3)
    test(2, 1)
    test(3, 1)
    test(4, 4)
    test(5, 5)
    return 0
end

function test3()
    e = 0

    @pragma "omp parallel reduction(+: e)" begin
        @pragma "omp for schedule(static) nowait" for i in LLONG_MAX - 30001:10000:LLONG_MAX - 10001
            if i == LLONG_MAX - 30001
                set(0, 0)
            elseif i == LLONG_MAX - 20001
                set(0, 1)
            elseif i == LLONG_MAX - 10001
                set(0, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static) nowait" for i in -LLONG_MAX + 30000:-10000:-LLONG_MAX + 10000
            if i == -LLONG_MAX + 30000
                set(1, 0)
            elseif i == -LLONG_MAX + 20000
                set(1, 1)
            elseif i == -LLONG_MAX + 10000
                set(1, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static) nowait" for j in Culonglong(20):LLONG_MAX + Culonglong(50):Culonglong(LLONG_MAX - 70)
            if j == 20
                set(2, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static) nowait" for j in StepRange{Culonglong,Int128}(ULLONG_MAX - 3, -Int128(LLONG_MAX + Culonglong(50)), LLONG_MAX + Culonglong(70))
            if j == ULLONG_MAX - 3
                set(3, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static) nowait" for j in LLONG_MAX - Culonglong(20000):Culonglong(10000):LLONG_MAX + Culonglong(10000)
            if j == LLONG_MAX - Culonglong(20000)
                set(4, 0)
            elseif j == LLONG_MAX - Culonglong(10000)
                set(4, 1)
            elseif j == LLONG_MAX
                set(4, 2)
            elseif j == LLONG_MAX + Culonglong(10000)
                set(4, 3)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static) nowait" for i in -3 * Clonglong(INT_MAX) - 20000:INT_MAX + Clonglong(200):INT_MAX + Clonglong(10000)
            if i == -3 * Clonglong(INT_MAX) - 20000
                set(5, 0)
            elseif i == -2 * Clonglong(INT_MAX) - 20000 + 200
                set(5, 1)
            elseif i == -INT_MAX - Clonglong(20000) + 400
                set(5, 2)
            elseif i == -Clonglong(20000) + 600
                set(5, 3)
            elseif i == INT_MAX - Clonglong(20000) + 800
                set(5, 4)
            else
                e = 1
            end
        end
    end
    @test e == 0
    test(0, 3)
    test(1, 3)
    test(2, 1)
    test(3, 1)
    test(4, 4)
    test(5, 5)
    return 0
end

function test4()
    e = 0

    @pragma "omp parallel reduction(+: e)" begin
        @pragma "omp for schedule(static, 1) nowait" for i in LLONG_MAX - 30001:10000:LLONG_MAX - 10001
            if i == LLONG_MAX - 30001
                set(0, 0)
            elseif i == LLONG_MAX - 20001
                set(0, 1)
            elseif i == LLONG_MAX - 10001
                set(0, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static, 1) nowait" for i in -LLONG_MAX + 30000:-10000:-LLONG_MAX + 10000
            if i == -LLONG_MAX + 30000
                set(1, 0)
            elseif i == -LLONG_MAX + 20000
                set(1, 1)
            elseif i == -LLONG_MAX + 10000
                set(1, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static, 1) nowait" for j in Culonglong(20):LLONG_MAX + Culonglong(50):Culonglong(LLONG_MAX - 70)
            if j == 20
                set(2, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static, 1) nowait" for j in StepRange{Culonglong,Int128}(ULLONG_MAX - 3, -Int128(LLONG_MAX + Culonglong(50)), LLONG_MAX + Culonglong(70))
            if j == ULLONG_MAX - 3
                set(3, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static, 1) nowait" for j in LLONG_MAX - Culonglong(20000):Culonglong(10000):LLONG_MAX + Culonglong(10000)
            if j == LLONG_MAX - Culonglong(20000)
                set(4, 0)
            elseif j == LLONG_MAX - Culonglong(10000)
                set(4, 1)
            elseif j == LLONG_MAX
                set(4, 2)
            elseif j == LLONG_MAX + Culonglong(10000)
                set(4, 3)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(static, 1) nowait" for i in -3 * Clonglong(INT_MAX) - 20000:INT_MAX + Clonglong(200):INT_MAX + Clonglong(10000)
            if i == -3 * Clonglong(INT_MAX) - 20000
                set(5, 0)
            elseif i == -2 * Clonglong(INT_MAX) - 20000 + 200
                set(5, 1)
            elseif i == -INT_MAX - Clonglong(20000) + 400
                set(5, 2)
            elseif i == -Clonglong(20000) + 600
                set(5, 3)
            elseif i == INT_MAX - Clonglong(20000) + 800
                set(5, 4)
            else
                e = 1
            end
        end
    end
    @test e == 0
    test(0, 3)
    test(1, 3)
    test(2, 1)
    test(3, 1)
    test(4, 4)
    test(5, 5)
    return 0
end

function test5()
    e = 0

    @pragma "omp parallel reduction(+: e)" begin
        @pragma "omp for schedule(runtime) nowait" for i in LLONG_MAX - 30001:10000:LLONG_MAX - 10001
            if i == LLONG_MAX - 30001
                set(0, 0)
            elseif i == LLONG_MAX - 20001
                set(0, 1)
            elseif i == LLONG_MAX - 10001
                set(0, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(runtime) nowait" for i in -LLONG_MAX + 30000:-10000:-LLONG_MAX + 10000
            if i == -LLONG_MAX + 30000
                set(1, 0)
            elseif i == -LLONG_MAX + 20000
                set(1, 1)
            elseif i == -LLONG_MAX + 10000
                set(1, 2)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(runtime) nowait" for j in Culonglong(20):LLONG_MAX + Culonglong(50):Culonglong(LLONG_MAX - 70)
            if j == 20
                set(2, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(runtime) nowait" for j in StepRange{Culonglong,Int128}(ULLONG_MAX - 3, -Int128(LLONG_MAX + Culonglong(50)), LLONG_MAX + Culonglong(70))
            if j == ULLONG_MAX - 3
                set(3, 0)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(runtime) nowait" for j in LLONG_MAX - Culonglong(20000):Culonglong(10000):LLONG_MAX + Culonglong(10000)
            if j == LLONG_MAX - Culonglong(20000)
                set(4, 0)
            elseif j == LLONG_MAX - Culonglong(10000)
                set(4, 1)
            elseif j == LLONG_MAX
                set(4, 2)
            elseif j == LLONG_MAX + Culonglong(10000)
                set(4, 3)
            else
                e = 1
            end
        end
        @pragma "omp for schedule(runtime) nowait" for i in -3 * Clonglong(INT_MAX) - 20000:INT_MAX + Clonglong(200):INT_MAX + Clonglong(10000)
            if i == -3 * Clonglong(INT_MAX) - 20000
                set(5, 0)
            elseif i == -2 * Clonglong(INT_MAX) - 20000 + 200
                set(5, 1)
            elseif i == -INT_MAX - Clonglong(20000) + 400
                set(5, 2)
            elseif i == -Clonglong(20000) + 600
                set(5, 3)
            elseif i == INT_MAX - Clonglong(20000) + 800
                set(5, 4)
            else
                e = 1
            end
        end
    end
    @test e == 0
    test(0, 3)
    test(1, 3)
    test(2, 1)
    test(3, 1)
    test(4, 4)
    test(5, 5)
    return 0
end

function main()
    2 * sizeof(Cint) != sizeof(Clonglong) && return 0
    test1()
    test2()
    test3()
    test4()
    omp_set_schedule(omp_sched_static, 0)
    test5()
    omp_set_schedule(omp_sched_static, 3)
    test5()
    omp_set_schedule(omp_sched_dynamic, 5)
    test5()
    omp_set_schedule(omp_sched_guided, 2)
    test5()
    return 0
end

main()
