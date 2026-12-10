# Translated to Julia from libgomp/testsuite/libgomp.c/pr46032.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const nEvents = 1000

function init(results, pData)
    for i in Cuint(0):Cuint(nEvents)-Cuint(1)
        pData[i+1] = i % 3
    end
end

function check(results)
    sum = Cuint(0)
    for idx in 0:Cint(nEvents)-1
        sum += results[idx+1]
    end

    @test sum == 1998
end

function main()
    results = Vector{Cuint}(undef, nEvents)
    pData = Vector{Cuint}(undef, nEvents)
    coeff = Cuint(2)

    init(results, pData)

    @pragma "omp parallel for" for idx in 0:Cint(nEvents)-1
        results[idx+1] = coeff * pData[idx+1]
    end

    check(results)

    return 0
end

main()
