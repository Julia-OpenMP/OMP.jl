# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr64868.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/64868
using OMP, Test

f::Float32 = 2.0f0
d::Float64 = 4.0
ld::Float64 = 8.0

function foo()
    global f, d, ld
    @pragma "omp atomic" f = 1.0f0 / f
    @pragma "omp atomic" f = 1 / f
    @pragma "omp atomic" f = f / 2.0f0
    @pragma "omp atomic" f = f / 2
    @pragma "omp atomic" f /= 2.0f0
    @pragma "omp atomic" f /= 2
    @pragma "omp atomic" d = 1.0 / d
    @pragma "omp atomic" d = 1 / d
    @pragma "omp atomic" d = d / 2.0
    @pragma "omp atomic" d = d / 2
    @pragma "omp atomic" d /= 2.0
    @pragma "omp atomic" d /= 2
    @pragma "omp atomic" ld = 1.0 / ld
    @pragma "omp atomic" ld = 1 / ld
    @pragma "omp atomic" ld = ld / 2.0
    @pragma "omp atomic" ld = ld / 2
    @pragma "omp atomic" ld /= 2.0
    @pragma "omp atomic" ld /= 2
    @test f == 0.125f0 && d == 0.25 && ld == 0.5
end

function main()
    foo()
end

main()
