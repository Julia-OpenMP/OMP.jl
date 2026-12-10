# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depend-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function test(ifval)
    a, b = zeros(Int, 8), zeros(Int, 8)
    local d1::omp_depend_t, d2::omp_depend_t
    @pragma "omp depobj init(inout(omp_all_memory): d1)"
    @pragma "omp depobj init(out(omp_all_memory): d2)"
    for i in 0:7
        a[i+1] = i
        b[i+1] = 2 * i
    end
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(a) depend(in: a[1])" begin
                Libc.systemsleep(0.005)
                a[1] = 42
            end
            @pragma "omp task shared(a) depend(out: a[2])" begin
                Libc.systemsleep(0.005)
                a[2] = 43
            end
            @pragma "omp task shared(a) depend(inout: a[3])" begin
                Libc.systemsleep(0.005)
                a[3] = 44
            end
            @pragma "omp task shared(a) depend(mutexinoutset: a[4])" begin
                Libc.systemsleep(0.005)
                a[4] = 45
            end
            @pragma "omp task shared(a)" begin
                Libc.systemsleep(0.015)
                a[5] = 46
            end
            @pragma "omp task shared(b) depend(in: b[1])" begin
                Libc.systemsleep(0.005)
                b[1] = 47
            end
            @pragma "omp task shared(b) depend(in: b[5])" begin
                Libc.systemsleep(0.005)
                b[5] = 48
            end
            @pragma "omp task shared(b) depend(inoutset: b[6])" begin
                Libc.systemsleep(0.005)
                b[6] = 49
            end
            # None of the above tasks depend on each other.
            # The following task depends on all but the a[4] = 46; one.
            @pragma "omp task shared(a, b) depend(depobj: d1) private(i) if(ifval)" begin
                if (a[1] != 42 || a[2] != 43 || a[3] != 44 || a[4] != 45
                    || a[6] != 5 || a[7] != 6 || a[8] != 7
                    || b[1] != 47 || b[2] != 2 || b[3] != 4 || b[4] != 6
                    || b[5] != 48 || b[6] != 49 || b[7] != 12 || b[8] != 14)
                    abort()
                end
                for i in 0:7
                    if i != 4
                        a[i+1] = 3 * i + 7
                    end
                end
                for i in 0:7
                    b[i+1] = 4 * i - 7
                end
            end
            # The following task depends on both b[0] = 47; and
            # above omp_all_memory tasks, but as the latter depends on
            # the former, effectively it is dependent just on the omp_all_memory
            # task.
            @pragma "omp task shared(b) depend(inout: b[1])" begin
                Libc.systemsleep(0.005)
                b[1] = 49
            end
            # The following task depends on all the above except a[4] = 46; one,
            # but it can be reduced to dependency on the above omp_all_memory
            # one and b[0] = 49; one.
            @pragma "omp task shared(a, b) depend(inout: b[7]) depend(depobj: d2) depend(out: b[8]) private(i) if(ifval)" begin
                i = 0
                while i < 8
                    if i != 4
                        if a[i+1] != 3 * i + 7
                            abort()
                        end
                        a[i+1] = 5 * i + 50
                    end
                    i += 1
                end
                if b[1] != 49
                    abort()
                end
                b[1] = 6 * i + 57
                for i in 1:7
                    if b[i+1] != 4 * i - 7
                        abort()
                    end
                    b[i+1] = 6 * i + 57
                end
            end
            @pragma "omp taskwait"
            if a[5] != 46
                abort()
            end
        end
    end
    @pragma "omp depobj destroy(d2)"
    @pragma "omp depobj destroy(d1)"
end

function main()
    test(1)
    test(0)
end

main()
@test aborts[] == 0
