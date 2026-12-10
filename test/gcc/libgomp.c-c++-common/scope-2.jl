# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/scope-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    a = zeros(Int, 64)
    r = 0
    r2 = 0
    local i
    n = 64
    @pragma "omp parallel" begin
        @pragma "omp scope nowait" begin
            @pragma "omp scope nowait firstprivate(n)" begin
                @pragma "omp for" for i in 0:63
                    a[i+1] += 1
                end
            end
        end
        @pragma "omp scope reduction(+: r) nowait firstprivate(n)" begin
            @pragma "omp for nowait" for i in 0:63
                r += i
                a[i+1] != 1 && abort()
            end
            @pragma "omp barrier"
            if n != 64
                abort()
            else
                n = 128
            end
        end
        @pragma "omp barrier"
        r != 64 * 63 ÷ 2 && abort()
        @pragma "omp scope nowait private(i)" begin
            @pragma "omp scope reduction(+: r2)" begin
                @pragma "omp for nowait" for i in 0:63
                    r2 += 2 * i
                    a[i+1] += i
                end
            end
        end
        r2 != 64 * 63 && abort()
        @pragma "omp for nowait" for i in 0:63
            a[i+1] != i + 1 && abort()
        end
    end
end

main()
@test aborts[] == 0
