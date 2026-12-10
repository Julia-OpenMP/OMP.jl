# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/atomic-21.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

d::Float64 = 0.0
ld::Float64 = 0.0

function main()
    global d, ld
    e = copysign(0.0, -1.0)
    local v
    le = copysign(0.0, -1.0)
    local lv
    if reinterpret(UInt64, d) != reinterpret(UInt64, e)
        # Verify == comparison for atomics is done as with memcmp.
        @pragma "omp atomic compare" d = d == e ? 5.0 : d
        @pragma "omp atomic read" v = d
        @test v == 0.0
        @pragma "omp atomic compare" d = d == 0.0 ? 5.0 : d
        @pragma "omp atomic read" v = d
        @test v == 5.0
    end
    if reinterpret(UInt64, ld) != reinterpret(UInt64, le)
        ld = reinterpret(Float64, typemax(UInt64))
        @pragma "omp atomic write" ld = 0.0
        # Verify == comparison for atomics is done as with memcmp
        # with __builtin_clear_padding if needed.
        @pragma "omp atomic compare" ld = ld == le ? 5.0 : ld
        @pragma "omp atomic read" lv = ld
        @test lv == 0.0
        @pragma "omp atomic compare" ld = ld == 0.0 ? 5.0 : ld
        @pragma "omp atomic read" lv = ld
        @test lv == 5.0
    end
end

main()
