# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/metadirective-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const N = 100

function f(a, flag)
    res = 0

    @pragma "omp metadirective when(user={condition(flag == 0)}: target teams distribute parallel for map(from: a[1:N]) private(res)) otherwise(parallel for)" for i in 0:N-1
        a[i+1] = i
        res = 1
    end

    return res
end

function main()
    a = Vector{Int}(undef, N)

    @test f(a, 0) == 0
    @test f(a, 1) != 0
end

main()
