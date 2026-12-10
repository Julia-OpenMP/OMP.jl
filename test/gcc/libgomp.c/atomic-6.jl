# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-6.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# PR middle-end/36106
using OMP, Test

# union { unsigned long long l; double d; } u: its double member, from the bits of l
u::Float64 = reinterpret(Float64, 0x7ff0000000072301)

function do_test()
    global u
    @pragma "omp atomic" u += 1.0
    return 0
end

function main()
    do_test()
    return 0
end

main()
