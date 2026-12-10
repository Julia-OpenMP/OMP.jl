# Translated to Julia from libgomp/testsuite/libgomp.c/pr80809-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/80809
using OMP, Test

function foo(x)
    v = Vector{Int}(undef, x); w = Vector{Int}(undef, 16)
    for i in 0:x-1
        v[i+1] = i
    end
    for i in 0:15
        w[i+1] = 0
    end
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            z = Vector{Int}(undef, x)
            for i in 0:x-1
                z[1] = 0
            end
            for i in 0:15
                @pragma "omp task firstprivate(z) firstprivate(v)" begin
                    z = copy(z); v = copy(v)  # firstprivate copies the references: copy the arrays as C does
                    for j in 0:x-1
                        z[j+1] = i
                    end
                    for j in 0:x-1
                        v[j+1] += z[j+1]
                    end
                    for j in 0:x-1
                        w[i+1] += v[j+1]
                    end
                end
            end
        end
    end
    for i in 0:15
        @test w[i+1] == (x - 1) * x ÷ 2 + x * i
    end
end

function main()
    foo(4)
    foo(27)
    foo(196)
    return 0
end

main()
