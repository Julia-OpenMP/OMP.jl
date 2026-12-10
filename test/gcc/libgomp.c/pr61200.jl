# Translated to Julia from libgomp/testsuite/libgomp.c/pr61200.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR libgomp/61200
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

x::Cint = 0

function foo()
    var = 1

    for i in 0:1
        if i == 1
            @pragma "omp parallel num_threads(2)" if x != 0
                var += 1
            else
                @pragma "omp single" Libc.systemsleep(2)
            end
        else
            @pragma "omp task shared(var)" begin
                Libc.systemsleep(1)
                var = 2
            end
        end
    end
    @pragma "omp taskwait"
    if var != 2
        abort()
    end
end

function bar()
    var = 1

    for i in 0:1
        if i == 0
            @pragma "omp task shared(var)" begin
                Libc.systemsleep(1)
                var = 2
            end
        else
            @pragma "omp parallel num_threads(2)" if x != 0
                var += 1
            else
                @pragma "omp single" Libc.systemsleep(2)
            end
        end
    end
    @pragma "omp taskwait"
    if var != 2
        abort()
    end
end

function main()
    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested(1), removed in OpenMP 6.1
    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" foo()
    end
    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" bar()
    end
    return 0
end

main()
@test aborts[] == 0
