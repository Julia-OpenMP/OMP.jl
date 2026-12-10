# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskloop-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const u = zeros(Int, 64)
v::Int = 0
const w = zeros(Int, 64)

function test(a, b, c, d, fn, num_tasks, min_iters, max_iters, sep)
    t = 0
    fill!(u, 0)
    global v = 0
    fn(a, b, c, d)
    min_iters[] = 0
    max_iters[] = 0
    num_tasks[] = v
    sep[] = v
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
        if min_iters[] != max_iters[]
            for i in 0:v-2
                min_idx = i
                for j in i+1:v-1
                    if w[min_idx+1] > w[j+1]
                        min_idx = j
                    end
                end
                if min_idx != i
                    tem = u[i+1]
                    u[i+1] = u[min_idx+1]
                    u[min_idx+1] = tem
                    tem = w[i+1]
                    w[i+1] = w[min_idx+1]
                    w[min_idx+1] = tem
                end
            end
            u[1] != max_iters[] && abort()
            for i in 1:v-1
                if u[i+1] != u[i]
                    (sep[] != v || u[i+1] != min_iters[]) && abort()
                    sep[] = i
                end
            end
        end
    end
    return t
end

function grainsize(a, b, c, d)
    global v
    j = 0
    k = 0
    @pragma "omp taskloop firstprivate(j, k) grainsize(strict: d)" for i in a:c:b-1
        if j == 0
            @pragma "omp atomic capture" begin k = v; v += 1 end
            k >= 64 && abort()
            w[k+1] = i
        end
        u[k+1] = (j += 1)
    end
end

function num_tasks(a, b, c, d)
    global v
    j = 0
    k = 0
    @pragma "omp taskloop firstprivate(j, k) num_tasks(strict: d)" for i in a:c:b-1
        if j == 0
            @pragma "omp atomic capture" begin k = v; v += 1 end
            k >= 64 && abort()
            w[k+1] = i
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
            sep = Ref{Int}()
            # If grainsize is present and has strict modifier, # of task loop iters is == grainsize,
            # except that it can be smaller on the last task.
            if test(0, 79, 1, 17, grainsize, ntasks, min_iters, max_iters, sep) != 79 ||
               ntasks[] != 5 || min_iters[] != 11 || max_iters[] != 17 || sep[] != 4
                abort()
            end
            if test(-49, 2541, 7, 28, grainsize, ntasks, min_iters, max_iters, sep) != 370 ||
               ntasks[] != 14 || min_iters[] != 6 || max_iters[] != 28 || sep[] != 13
                abort()
            end
            if test(7, 21, 2, 15, grainsize, ntasks, min_iters, max_iters, sep) != 7 ||
               ntasks[] != 1 || min_iters[] != 7 || max_iters[] != 7 || sep[] != 1
                abort()
            end
            # If num_tasks is present, # of tasks is min (# of loop iters, num_tasks)
            # and each task has at least one iteration.  If strict modifier is present,
            # first set of tasks has ceil (# of loop iters / num_tasks) iterations,
            # followed by possibly empty set of tasks with floor (# of loop iters / num_tasks)
            # iterations.
            if test(-51, 2500, 48, 9, num_tasks, ntasks, min_iters, max_iters, sep) != 54 ||
               ntasks[] != 9 || min_iters[] != 6 || max_iters[] != 6 || sep[] != 9
                abort()
            end
            if test(0, 57, 1, 9, num_tasks, ntasks, min_iters, max_iters, sep) != 57 ||
               ntasks[] != 9 || min_iters[] != 6 || max_iters[] != 7 || sep[] != 3
                abort()
            end
            if test(0, 25, 2, 17, num_tasks, ntasks, min_iters, max_iters, sep) != 13 ||
               ntasks[] != 13 || min_iters[] != 1 || max_iters[] != 1 || sep[] != 13
                abort()
            end
        end
    end
end

main()
@test aborts[] == 0
