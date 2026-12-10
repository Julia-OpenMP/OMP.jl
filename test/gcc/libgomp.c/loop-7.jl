# Translated to Julia from libgomp/testsuite/libgomp.c/loop-7.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const LLONG_MAX = typemax(Clonglong)
const ULLONG_MAX = LLONG_MAX * UInt64(2) + 1
const INT_MAX = typemax(Cint)

v::Int = 0

function test1()
    e = 0; cnt = 0

    @pragma "omp for schedule(dynamic, 1) collapse(2) nowait" for i in LLONG_MAX-30001:10000:LLONG_MAX-10001
        for j in UInt64(20):LLONG_MAX+UInt64(50):UInt64(LLONG_MAX-70)
            if (i != LLONG_MAX - 30001 &&
                i != LLONG_MAX - 20001 &&
                i != LLONG_MAX - 10001) ||
               j != 20
                e = 1
            else
                cnt += 1
            end
        end
    end
    @test e == 0 && cnt == 3
    cnt = 0

    @pragma "omp for schedule(guided, 1) collapse(2) nowait" for i in -LLONG_MAX+30000:-10000:-LLONG_MAX+10000
        for j in StepRange(ULLONG_MAX - 3, -(Int128(LLONG_MAX) + 50), LLONG_MAX + UInt64(70))
            if (i != -LLONG_MAX + 30000 &&
                i != -LLONG_MAX + 20000 &&
                i != -LLONG_MAX + 10000) ||
               j != ULLONG_MAX - 3
                e = 1
            else
                cnt += 1
            end
        end
    end
    @test e == 0 && cnt == 3
    cnt = 0

    @pragma "omp for schedule(static, 1) collapse(2) nowait" for i in LLONG_MAX-30001:10000:LLONG_MAX-10001
        for j in UInt64(20):LLONG_MAX+UInt64(50):UInt64(LLONG_MAX-70+v)
            if (i != LLONG_MAX - 30001 &&
                i != LLONG_MAX - 20001 &&
                i != LLONG_MAX - 10001) ||
               j != 20
                e = 1
            else
                cnt += 1
            end
        end
    end
    @test e == 0 && cnt == 3
    cnt = 0

    @pragma "omp for schedule(static) collapse(2) nowait" for i in -LLONG_MAX+30000+v:-10000:-LLONG_MAX+10000
        for j in StepRange(ULLONG_MAX - 3, -(Int128(LLONG_MAX) + 50), LLONG_MAX + UInt64(70))
            if (i != -LLONG_MAX + 30000 &&
                i != -LLONG_MAX + 20000 &&
                i != -LLONG_MAX + 10000) ||
               j != ULLONG_MAX - 3
                e = 1
            else
                cnt += 1
            end
        end
    end
    @test e == 0 && cnt == 3
    cnt = 0

    # pointers into buf (char buf[6]) are indices of buf
    @pragma "omp for schedule(runtime) collapse(2) nowait" for i in 10:29
        for p in 0:2:4
            if i < 10 || i >= 30 || (p != 0 && p != 0 + 2 && p != 0 + 4)
                e = 1
            else
                cnt += 1
            end
        end
    end
    @test e == 0 && cnt == 60
    cnt = 0

    return 0
end

function main()
    if 2 * sizeof(Cint) != sizeof(Clonglong)
        return 0
    end
    omp_set_schedule(omp_sched_dynamic, 1)
    test1()
    return 0
end

main()
