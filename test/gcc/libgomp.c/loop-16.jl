# Translated to Julia from libgomp/testsuite/libgomp.c/loop-16.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

count::Int = 0
test() = (global count += 1) > 0

i::Int = 0

function main()
    global i
    @pragma "omp for lastprivate(i)" for outer i in 0:9
        # `int *p = &i;`: Julia cannot take the address of a variable
        if test()
            continue
        end
        abort()
    end
    @test i == count - 1  # Julia: i is the last value of the range (C: past the end)
end

main()
@test aborts[] == 0
