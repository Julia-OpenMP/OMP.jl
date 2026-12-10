# Translated to Julia from libgomp/testsuite/libgomp.c/omp-single-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

struct X
    a::Cint
    b::Int8
    c::Cint
end

function main()
    i = 0
    local x::X
    bad = 0

    @pragma "omp parallel private(i, x) shared(bad)" begin
        i = 5

        @pragma "omp single copyprivate(i, x)" begin
            i += 1
            x = X(23, 42, 26)  # C sets the fields of the uninitialized private struct
        end

        if i != 6 || x.a != 23 || x.b != 42 || x.c != 26
            bad = 1
        end
    end

    @test bad == 0

    return 0
end

main()
