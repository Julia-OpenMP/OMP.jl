# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const u = zeros(Int, 64)
v::Int = 0

function test(a, b, c, d, fn, num_tasks, min_iters, max_iters)
    t = 0
    fill!(u, 0)
    global v = 0
    fn(a, b, c, d)
    min_iters[] = 0
    max_iters[] = 0
    num_tasks[] = v
    if v != 0
        min_iters[] = u[1]
        max_iters[] = u[1]
        t = u[1]
        for i in 1:v-1
            if min_iters[] > u[i+1]
                min_iters[] = u[i+1]
            end
            if max_iters[] < u[i+1]
                max_iters[] = u[i+1]
            end
            t += u[i+1]
        end
    end
    return t
end

function grainsize(a, b, c, d)
    global v
    j = 0
    k = 0
    @pragma "omp taskloop firstprivate(j, k) grainsize(d)" for i in a:c:b-1
        if j == 0
            @pragma "omp atomic capture" begin k = v; v += 1 end
            k >= 64 && abort()
        end
        u[k+1] = (j += 1)
    end
end

function num_tasks(a, b, c, d)
    global v
    j = 0
    k = 0
    @pragma "omp taskloop firstprivate(j, k) num_tasks(d)" for i in a:c:b-1
        if j == 0
            @pragma "omp atomic capture" begin k = v; v += 1 end
            k >= 64 && abort()
        end
        u[k+1] = (j += 1)
    end
end

function main()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            min_iters = Ref{Int}()
            max_iters = Ref{Int}()
            ntasks = Ref{Int}()
            # If grainsize is present, # of task loop iters is >= grainsize && < 2 * grainsize,
            # unless # of loop iterations is smaller than grainsize.
            if test(0, 79, 1, 17, grainsize, ntasks, min_iters, max_iters) != 79 ||
               min_iters[] < 17 || max_iters[] >= 17 * 2
                abort()
            end
            if test(-49, 2541, 7, 28, grainsize, ntasks, min_iters, max_iters) != 370 ||
               min_iters[] < 28 || max_iters[] >= 28 * 2
                abort()
            end
            if test(7, 21, 2, 15, grainsize, ntasks, min_iters, max_iters) != 7 ||
               ntasks[] != 1 || min_iters[] != 7 || max_iters[] != 7
                abort()
            end
            # If num_tasks is present, # of tasks is min (# of loop iters, num_tasks)
            # and each task has at least one iteration.
            if test(-51, 2500, 48, 9, num_tasks, ntasks, min_iters, max_iters) != 54 ||
               ntasks[] != 9
                abort()
            end
            if test(0, 25, 2, 17, num_tasks, ntasks, min_iters, max_iters) != 13 ||
               ntasks[] != 13
                abort()
            end
        end
    end
end

main()
@test aborts[] == 0
