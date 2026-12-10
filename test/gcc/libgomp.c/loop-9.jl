# Translated to Julia from libgomp/testsuite/libgomp.c/loop-9.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# pointers into buf and buf2 are indices of them
const buf = collect("01234567")
const buf2 = collect("23456789")

function main()
    local p, q
    sum = 0
    @pragma "omp parallel for collapse(2) reduction(+: sum) lastprivate(p, q)" for outer p in 0:7
        for outer q in 0:7
            sum += (buf[p+1] - '0') + (buf2[q+1] - '0')
        end
    end
    # Julia's loop variables keep the last value of their range, not C's past-the-end value
    @test p == 7 && q == 7 && sum == 576
    return 0
end

main()
