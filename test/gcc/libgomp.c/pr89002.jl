# Translated to Julia from libgomp/testsuite/libgomp.c/pr89002.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR middle-end/89002
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# Julia's loop variables keep the last value of their range, not C's past-the-end value

function foo(x)
    local a
    p = () -> a  # int *p = &a;

    @pragma "omp taskloop lastprivate(a)" for outer a in 0:x-1
    end
    return p()
end

function bar(x)
    local a
    p = () -> a  # int *p = &a;

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp taskloop lastprivate(a)" for outer a in 0:x-1
            end
        end
    end
    return p()
end

function main()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            if foo(4) != 3
                abort()
            end
        end
    end
    @test bar(6) == 5
    return 0
end

main()
@test aborts[] == 0
