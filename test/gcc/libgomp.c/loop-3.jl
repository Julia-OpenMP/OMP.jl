# Translated to Julia from libgomp/testsuite/libgomp.c/loop-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

count::Int = 0
function test()
    global count += 1
    return count > 0
end

i::Int = 0

function main()
    global i
    @pragma "omp for lastprivate(i)" for outer i in 0:9
        if test()
            continue
        end
        abort()
    end
    # Julia's loop variable keeps the last value of its range, not C's past-the-end value
    @test i == count - 1
end

main()
@test aborts[] == 0
