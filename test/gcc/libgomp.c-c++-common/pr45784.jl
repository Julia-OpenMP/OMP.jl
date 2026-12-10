# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/pr45784.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/45784
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# char *p: index into the VLA

function foo(n)
    vla = Vector{Cchar}(undef, 2 * n)
    @pragma "omp parallel for" for p in 0:(sizeof(vla) ÷ sizeof(vla[1]))-1
        vla[p+1] = Cchar(' ')
    end
    @pragma "omp parallel for" for i in 0:2*n-1
        if vla[i+1] != Cchar(' ')
            abort()
        end
    end
end

function bar(n)
    vla1 = Vector{Cchar}(undef, n)
    vla2 = Vector{Cchar}(undef, n * 2)
    vla3 = Vector{Cchar}(undef, n * 3)
    vla4 = Vector{Cchar}(undef, n * 4)
    fill!(vla4, Cchar(' '))
    @pragma "omp parallel for" for p in sizeof(vla1):(sizeof(vla4) ÷ sizeof(vla4)):(sizeof(vla3) - sizeof(vla2) + sizeof(vla1))-1
        vla4[p+1] = Cchar('!')
    end
    @pragma "omp parallel for" for i in 0:n*4-1
        if vla4[i+1] != ((i >= n && i < 2 * n) ? Cchar('!') : Cchar(' '))
            abort()
        end
    end
end

function main()
    n = 128
    foo(n)
    bar(n)
end

main()
@test aborts[] == 0
