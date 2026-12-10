# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depend-inoutset-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function main()
    a = zeros(Int, 8)
    local d1::omp_depend_t, d2::omp_depend_t
    @pragma "omp depobj init(inoutset(a): d1)"
    @pragma "omp depobj init(inout(a): d2)"
    @pragma "omp depobj update(inoutset: d2)"
    @pragma "omp parallel" begin
        @pragma "omp barrier"
        @pragma "omp masked" begin
            @pragma "omp task shared(a) depend(out: a)" begin
                Libc.systemsleep(0.005)
                a[1] = 1; a[2] = 2; a[3] = 3; a[4] = 4
            end
            # The above task needs to finish first.
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 1 || a[2] != 2 || a[3] != 3 || a[4] != 4
                    abort()
                end
                Libc.systemsleep(0.005)
                a[5] = 42
            end
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 1 || a[2] != 2 || a[3] != 3 || a[4] != 4
                    abort()
                end
                Libc.systemsleep(0.005)
                a[6] = 43
            end
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 1 || a[2] != 2 || a[3] != 3 || a[4] != 4
                    abort()
                end
                Libc.systemsleep(0.005)
                a[7] = 44
            end
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 1 || a[2] != 2 || a[3] != 3 || a[4] != 4
                    abort()
                end
                Libc.systemsleep(0.005)
                a[8] = 45
            end
            # The above 4 tasks can be scheduled in any order but need to wait
            # for the depend(out: a) task.
            @pragma "omp task shared(a) depend(inoutset: a)" begin
                if a[5] != 42 || a[6] != 43 || a[7] != 44 || a[8] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[1] = 42
            end
            @pragma "omp task shared(a) depend(iterator(i = 1:2:2), inoutset: a)" begin
                if a[5] != 42 || a[6] != 43 || a[7] != 44 || a[8] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[2] = 43
            end
            @pragma "omp task shared(a) depend(depobj: d1)" begin
                if a[5] != 42 || a[6] != 43 || a[7] != 44 || a[8] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[3] = 44
            end
            @pragma "omp task shared(a) depend(depobj: d2)" begin
                if a[5] != 42 || a[6] != 43 || a[7] != 44 || a[8] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[4] = 45
            end
            # The above 4 tasks can be scheduled in any order but need to wait
            # for all the above depend(in: a) tasks.
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 42 || a[2] != 43 || a[3] != 44 || a[4] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[5] = 46
            end
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 42 || a[2] != 43 || a[3] != 44 || a[4] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[6] = 47
            end
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 42 || a[2] != 43 || a[3] != 44 || a[4] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[7] = 48
            end
            @pragma "omp task shared(a) depend(in: a)" begin
                if a[1] != 42 || a[2] != 43 || a[3] != 44 || a[4] != 45
                    abort()
                end
                Libc.systemsleep(0.005)
                a[8] = 49
            end
            # The above 4 tasks can be scheduled in any order but need to wait
            # for all the above depend(inoutset: a),
            # depend(iterator(i=1:3:2), inoutset: a), depend(depobj: d1) and
            # depend(depobj: d2) tasks.
            @pragma "omp task shared(a) depend(inoutset: a)" begin
                if a[5] != 46 || a[6] != 47 || a[7] != 48 || a[8] != 49
                    abort()
                end
                Libc.systemsleep(0.005)
                a[1] = 50
            end
            # The above task needs to wait for all the above 4 depend(in: a)
            # tasks.
            @pragma "omp task shared(a) depend(out: a)" begin
                if a[1] != 50 || a[5] != 46 || a[6] != 47 || a[7] != 48 || a[8] != 49
                    abort()
                end
                Libc.systemsleep(0.005)
                a[1] = 51
            end
            # The above task needs to wait for the above depend(inoutset: a) task.
            @pragma "omp task shared(a) depend(inoutset: a)" begin
                if a[1] != 51 || a[5] != 46 || a[6] != 47 || a[7] != 48 || a[8] != 49
                    abort()
                end
                Libc.systemsleep(0.005)
                a[1] = 52
            end
            # The above task needs to wait for the above depend(out: a) task.
            @pragma "omp task shared(a) depend(mutexinoutset: a)" begin
                if a[1] != 52 || a[5] != 46 || a[6] != 47 || a[7] != 48 || a[8] != 49
                    abort()
                end
                Libc.systemsleep(0.005)
                a[1] = 53
            end
            # The above task needs to wait for the above depend(inoutset: a) task.
            @pragma "omp task shared(a) depend(inoutset: a)" begin
                if a[1] != 53 || a[5] != 46 || a[6] != 47 || a[7] != 48 || a[8] != 49
                    abort()
                end
                Libc.systemsleep(0.005)
                a[1] = 54
            end
            # The above task needs to wait for the above
            # depend(mutexinoutset: a) task.
        end
    end
    @test (a[1] == 54 && a[2] == 43 && a[3] == 44 && a[4] == 45
           && a[5] == 46 && a[6] == 47 && a[7] == 48 && a[8] == 49)
end

main()
@test aborts[] == 0
