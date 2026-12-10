# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr106981.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/106981
using OMP, Test

function main()
    a = Vector{Cint}(undef, 0x101)
    b = Cuint(0x100)
    if (b % UInt8) != 0 || (b % UInt16) != 0x100
        return
    end
    a[0+1] = 0
    a[0x100+1] = 42
    @pragma "omp atomic update" a[(b % UInt8)+1] = a[(b % UInt16)+1] + a[(b % UInt8)+1]
    @pragma "omp atomic update" a[(b % UInt8)+1] = a[(b % UInt8)+1] + a[(b % UInt16)+1]
    @test a[0+1] == 84 && a[0x100+1] == 42
end

main()
