# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr64824.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/64824
using OMP, Test

function main()
    local a::Clonglong
    b::Clonglong = 1
    c::Cint = 3
    @pragma "omp atomic capture" a = (b = c << b)
    @test b == 6 && a == 6
end

main()
