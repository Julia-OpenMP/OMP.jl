# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/declare-variant-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/121922
#
# Failed to re-check the global flag due to tree sharing.
using OMP, Test

flag::Int = 0

function test_with_flag()
    return flag
end

@pragma "omp declare variant(test_with_flag) match(user={condition(score(10): flag > 1)})" function test()
    return 0
end

function doit()
    global flag = 0
    @test test() == 0
    global flag = 1
    @test test() == 0
    global flag = 42
    @test test() == 42
end

function main()
    doit()
end

main()
