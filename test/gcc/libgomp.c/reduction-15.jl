# Translated to Julia from libgomp/testsuite/libgomp.c/reduction-15.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const a = zeros(Int, 16)
const b = zeros(Int, 16)
const c = zeros(Int, 16)
const d = zeros(Int, 5, 2)

function foo(x, y)
    @pragma "omp for schedule(static, 1) reduction(+: a[1:3])" for i in 0:63
        a[1] += i
        a[2] += 2 * i
        a[3] += 3 * i
    end
    @pragma "omp for schedule(guided) reduction(+: b[5:7])" for i in 0:63
        b[5] += i
        b[6] += 2 * i
        b[7] += 3 * i
    end
    @pragma "omp for schedule(static) reduction(+: c[x+1:x+4])" for i in 0:63
        c[10] += i
        c[11] += 2 * i
        c[12] += 3 * i
        c[13] += 4 * i
    end
    @pragma "omp for reduction(+: d[x-7:x-6, y+1:end])" for i in 0:63
        d[2, 1] += i
        d[2, 2] += 2 * i
        d[3, 1] += 3 * i
        d[3, 2] += 4 * i
    end
end

function main()
    @pragma "omp parallel" foo(9, 0)
    for i in 0:15
        @test a[i+1] == (i < 3 ? 64 * 63 ÷ 2 * (i + 1) : 0) &&
              b[i+1] == ((i >= 4 && i < 7) ? 64 * 63 ÷ 2 * (i - 3) : 0) &&
              c[i+1] == ((i >= 9 && i < 13) ? 64 * 63 ÷ 2 * (i - 8) : 0)
    end
    for i in 0:4
        @test d[i+1, 1] == ((i != 0 && i <= 2) ? 64 * 63 ÷ 2 * (2 * i - 1) : 0) &&
              d[i+1, 2] == ((i != 0 && i <= 2) ? 64 * 63 ÷ 2 * (2 * i) : 0)
    end
    return 0
end

main()
