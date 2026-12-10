# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr81875.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = Culonglong(32)
const a = zeros(Int, N)

const c = Culonglong(0x7fffffffffffffff)

function f2_tpf_static32()
    @pragma "omp for" for i in c+N:-1:c+1
        a[i - 1 - c + 1] -= 4
    end
end

function test_tpf_static32()
    for i in 0:Int(N)-1
        a[i+1] = i - 25
    end

    f2_tpf_static32()

    for i in 0:Int(N)-1
        if a[i+1] != i - 29
            return 1
        end
    end

    return 0
end

function main()
    @test test_tpf_static32() == 0
end

main()
