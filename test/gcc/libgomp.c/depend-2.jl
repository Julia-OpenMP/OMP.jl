# Translated to Julia from libgomp/testsuite/libgomp.c/depend-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function foo(do_sleep)
    a = Vector{Int}(undef, 64)
    p = view(a, 5:64)
    x = 0
    for i in 0:63
        a[i+1] = i + 8
    end
    @pragma "omp parallel private(i)" begin
        @pragma "omp single nowait" begin
            for i in 0:7
                @pragma "omp task depend(out: a[i*8+1:i*8+4])" a[i*8+1] += (i + 2) * 9
                @pragma "omp task depend(out: p[i*8+1:i*8+2])" p[i*8+1] += (i + 3) * 10
                @pragma "omp task depend(out: x)" x = 1
            end
            for i in 0:7
                @pragma "omp task depend(in: a[i*8+1:i*8+4]) depend(inout: a[i*8+5:i*8+6]) depend(in: a[1:4]) depend(in: x)" begin
                    (a[1] != 8 + 2 * 9 || x != 1) && abort()
                    a[i*8+1] != i * 8 + 8 + (i + 2) * 9 && abort()
                    a[4+i*8+1] != 4 + i * 8 + 8 + (i + 3) * 10 && abort()
                    p[i*8+1] += a[i*8+1]
                end
            end
            for i in 0:7
                @pragma "omp task depend(inout: a[i*8+1:i*8+4]) depend(in: p[i*8+1:i*8+2]) depend(in: p[1:2], x)" begin
                    (p[1] != 4 + 8 + 3 * 10 + 0 + 8 + 2 * 9 || x != 1) && abort()
                    a[i*8+1] != i * 8 + 8 + (i + 2) * 9 && abort()
                    a[4+i*8+1] != (4 + i * 8 + 8 + (i + 3) * 10 +
                                   i * 8 + 8 + (i + 2) * 9) && abort()
                    a[i*8+1] += 2
                end
            end
            for i in 0:3
                @pragma "omp task depend(in: a[i*16+1:i*16+4], a[i*16+9:i*16+12], x)" begin
                    (a[i*16+1] != i * 16 + 8 + (2 * i + 2) * 9 + 2 || x != 1) && abort()
                    p[i*16+4+1] != i * 16 + 8 + 8 + (2 * i + 1 + 2) * 9 + 2 && abort()
                end
            end
        end
        if do_sleep != 0
            Libc.systemsleep(1)
        end
    end
end

function main()
    foo(1)
    foo(0)
    return 0
end

main()
@test aborts[] == 0
