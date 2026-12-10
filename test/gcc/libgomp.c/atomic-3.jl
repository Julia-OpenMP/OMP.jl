# Translated to Julia from libgomp/testsuite/libgomp.c/atomic-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const e = zeros(Int16, 64)
g::Cint = 0
d::ComplexF64 = 0
f::ComplexF64 = 0
num_threads::Int = 0

function foo(x, y)
    global g, d, f
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp barrier"
        for i in 0:2399
            if i == 0
                global num_threads = omp_get_num_threads()
            end
            @pragma "omp atomic" e[1] += x
            @pragma "omp atomic" e[17] += x
            @pragma "omp atomic" g += y
            # __real__ d += x and __imag__ f += x: Julia has no lvalue for a part of a complex
            @pragma "omp atomic" d += x
            @pragma "omp atomic" f += x * im
        end
    end
end

function main()
    foo(3, Int64(3))
    @test !(g != 3 * 2400 * num_threads ||
            real(d) != g || imag(d) != 0 ||
            real(f) != 0 || imag(f) != g)
    for i in 0:63
        @test e[i+1] == ((i != 0 && i != 16) ? 0 : g)
    end
    return 0
end

main()
