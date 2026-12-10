# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/ordered-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function foo(i, j)
    @pragma "omp atomic" j[i+1] += 1
    @pragma "omp ordered threads" begin
        local t
        @pragma "omp atomic read" t = j[i+1]
        t != 3 && abort()
        if i > 1
            @pragma "omp atomic read" t = j[i-1+1]
            t == 2 && abort()
        end
        if i < 127
            @pragma "omp atomic read" t = j[i+1+1]
            t == 4 && abort()
        end
    end
    @pragma "omp atomic" j[i+1] += 1
end

function main()
    j = Vector{Int8}(undef, 128)
    @pragma "omp parallel" begin
        @pragma "omp for" for i in 0:127
            j[i+1] = 0
        end
        @pragma "omp for ordered schedule(dynamic, 1)" for i in 0:127
            @pragma "omp atomic" j[i+1] += 1
            @pragma "omp ordered threads" begin
                local t
                @pragma "omp atomic read" t = j[i+1]
                t != 1 && abort()
                if i > 1
                    @pragma "omp atomic read" t = j[i-1+1]
                    t == 0 && abort()
                end
                if i < 127
                    @pragma "omp atomic read" t = j[i+1+1]
                    t == 2 && abort()
                end
            end
            @pragma "omp atomic" j[i+1] += 1
        end
        @pragma "omp for ordered schedule(static, 1)" for i in 0:127
            foo(i, j)
        end
    end
end

main()
@test aborts[] == 0
