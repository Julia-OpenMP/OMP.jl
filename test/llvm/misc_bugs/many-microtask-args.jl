# Translated to Julia from openmp/runtime/test/misc_bugs/many-microtask-args.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# All platforms should support at least 32 microtask arguments.
# On some platforms that is the limit. See too-many-microtask-args.c
using OMP, Test

function main()
    i1 = 0
    i2 = 1
    i3 = 2
    i4 = 3
    i5 = 4
    i6 = 6
    i7 = 7
    i8 = 8
    i9 = 9
    i10 = 10
    i11 = 11
    i12 = 12
    i13 = 13
    i14 = 14
    i15 = 15
    i16 = 16
    i17 = 17
    i18 = 18
    i19 = 19
    i20 = 20
    i21 = 21
    i22 = 22
    i23 = 23
    i24 = 24
    i25 = 25
    i26 = 26
    i27 = 27
    i28 = 28
    i29 = 29
    i30 = 30
    i31 = 31

    r = 0
    @pragma "omp parallel for firstprivate(i1, i2, i3, i4, i5, i6, i7, i8, i9, i10, i11, i12, i13, i14, i15, i16, i17, i18, i19, i20, i21, i22, i23, i24, i25, i26, i27, i28, i29, i30, i31) reduction(+: r)" for i in 0:i16-1
        r += i + i1 + i2 + i3 + i4 + i5 + i6 + i7 + i8 + i9 + i10 + i11 + i12 +
             i13 + i14 + i15 + i16 + i17 + i18 + i19 + i20 + i21 + i22 + i23 + i24 +
             i25 + i26 + i27 + i28 + i29 + i30 + i31
    end

    rf = 7976
    if r != rf
        return 1
    end

    return 0
end

@test main() == 0
