# Translated to Julia from libgomp/testsuite/libgomp.c/sort-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# Test and benchmark of a couple of parallel sorting algorithms.
#   Copyright (C) 2008-2026 Free Software Foundation, Inc.
#
#   GCC is free software; you can redistribute it and/or modify it under
#   the terms of the GNU General Public License as published by the Free
#   Software Foundation; either version 3, or (at your option) any later
#   version.
#
#   GCC is distributed in the hope that it will be useful, but WITHOUT ANY
#   WARRANTY; without even the implied warranty of MERCHANTABILITY or
#   FITNESS FOR A PARTICULAR PURPOSE.  See the GNU General Public License
#   for more details.
#
#   You should have received a copy of the GNU General Public License
#   along with GCC; see the file COPYING3.  If not see
#   <http://www.gnu.org/licenses/>.
using OMP, Test

failures::Int = 0

const THRESHOLD = 100

function verify(name, stime, array, count)
    for i in 1:count-1
        if array[i+1] < array[i]
            println("$name: incorrectly sorted")
            global failures = 1
        end
    end
end

function insertsort(array, s, e)
    for i in s+1:e
        val = array[i+1]
        j = i
        while (j -= 1) >= s && val < array[j+1]
            array[j+2] = array[j+1]
        end
        array[j+2] = val
    end
end

struct int_pair
    lo::Int
    hi::Int
end

const STACK_SIZE = 4 * 8 * sizeof(Cint)  # 4 * CHAR_BIT * sizeof (int)

# top: the index of the top of arr (a pointer in C)
mutable struct int_pair_stack
    @atomic top::Int
    const arr::Vector{int_pair}
end
int_pair_stack() = int_pair_stack(0, Vector{int_pair}(undef, STACK_SIZE))

function init_int_pair_stack(stack)
    @atomic stack.top = 0
end

function push_int_pair_stack(stack, lo, hi)
    stack.arr[(@atomic stack.top)+1] = int_pair(lo, hi)
    @atomic stack.top += 1
end

function pop_int_pair_stack(stack)
    @atomic stack.top -= 1
    p = stack.arr[(@atomic stack.top)+1]
    return p.lo, p.hi
end

size_int_pair_stack(stack) = @atomic stack.top

function busy_wait()
    ccall(:jl_cpu_pause, Cvoid, ())
    GC.safepoint()  # a spinning Julia thread must not block the GC
end

function swap(array, a, b)
    val = array[a+1]
    array[a+1] = array[b+1]
    array[b+1] = val
end

function choose_pivot(array, lo, hi)
    mid = (lo + hi) ÷ 2

    if array[mid+1] < array[lo+1]
        swap(array, lo, mid)
    end
    if array[hi+1] < array[mid+1]
        swap(array, mid, hi)
        if array[mid+1] < array[lo+1]
            swap(array, lo, mid)
        end
    end
    return array[mid+1]
end

function partition(array, lo, hi)
    pivot = choose_pivot(array, lo, hi)
    left = lo
    right = hi

    while true
        while array[(left += 1)+1] < pivot
        end
        while array[(right -= 1)+1] > pivot
        end
        if left >= right
            break
        end
        swap(array, left, right)
    end
    return left
end

function sort1(array, count)
    lock = Ref{omp_lock_t}()
    global_stack = int_pair_stack()
    busy = Threads.Atomic{Int}(1)
    local num_threads

    omp_init_lock(lock)
    init_int_pair_stack(global_stack)
    @pragma "omp parallel firstprivate(array, count)" begin
        lo, hi = 0, 0
        idle = true
        local_stack = int_pair_stack()

        init_int_pair_stack(local_stack)
        if omp_get_thread_num() == 0
            num_threads = omp_get_num_threads()
            hi = count - 1
            idle = false
        end

        while true
            if hi - lo < THRESHOLD
                insertsort(array, lo, hi)
                lo = hi
            end
            if lo >= hi
                if size_int_pair_stack(local_stack) == 0
                    done = false
                    while true  # again: (goto again is `continue`)
                        omp_set_lock(lock)
                        if size_int_pair_stack(global_stack) == 0
                            if !idle
                                busy[] -= 1
                            end
                            if busy[] == 0
                                omp_unset_lock(lock)
                                done = true
                                break
                            end
                            omp_unset_lock(lock)
                            idle = true
                            while size_int_pair_stack(global_stack) == 0 && busy[] != 0
                                busy_wait()
                            end
                            continue
                        end
                        if idle
                            busy[] += 1
                        end
                        lo, hi = pop_int_pair_stack(global_stack)
                        omp_unset_lock(lock)
                        idle = false
                        break
                    end
                    done && break
                else
                    lo, hi = pop_int_pair_stack(local_stack)
                end
            end

            mid = partition(array, lo, hi)
            if mid - lo < hi - mid
                next_lo = mid
                next_hi = hi
                hi = mid - 1
            else
                next_lo = lo
                next_hi = mid - 1
                lo = mid
            end

            if next_hi - next_lo < THRESHOLD
                insertsort(array, next_lo, next_hi)
            else
                if size_int_pair_stack(global_stack) < num_threads - 1
                    omp_set_lock(lock)
                    size = size_int_pair_stack(global_stack)
                    if size < num_threads - 1 && size < STACK_SIZE
                        push_int_pair_stack(global_stack, next_lo, next_hi)
                    else
                        push_int_pair_stack(local_stack, next_lo, next_hi)
                    end
                    omp_unset_lock(lock)
                else
                    push_int_pair_stack(local_stack, next_lo, next_hi)
                end
            end
        end
    end
    omp_destroy_lock(lock)
end

function sort2_1(array, lo, hi, num_threads, busy)
    if hi - lo < THRESHOLD
        insertsort(array, lo, hi)
        return
    end

    mid = partition(array, lo, hi)

    if busy[] >= num_threads
        sort2_1(array, lo, mid - 1, num_threads, busy)
        sort2_1(array, mid, hi, num_threads, busy)
        return
    end

    @pragma "omp atomic" busy[] += 1

    @pragma "omp parallel num_threads(2) firstprivate(array, lo, hi, mid, num_threads, busy)" begin
        if omp_get_thread_num() == 0
            sort2_1(array, lo, mid - 1, num_threads, busy)
        else
            sort2_1(array, mid, hi, num_threads, busy)
            @pragma "omp atomic" busy[] -= 1
        end
    end
end

function sort2(array, count)
    local num_threads
    busy = Ref(1)

    @pragma "omp parallel" begin
        @pragma "omp single nowait" num_threads = omp_get_num_threads()
    end

    sort2_1(array, 0, count - 1, num_threads, busy)
end

function sort3_1(array, lo, hi)
    if hi - lo < THRESHOLD
        insertsort(array, lo, hi)
        return
    end

    mid = partition(array, lo, hi)
    @pragma "omp task" sort3_1(array, lo, mid - 1)
    sort3_1(array, mid, hi)
end

function sort3(array, count)
    @pragma "omp parallel" begin
        @pragma "omp single" sort3_1(array, 0, count - 1)
    end
end

function main(argv::Vector{String} = String[])
    count = 1000000
    local num_threads
    if length(argv) >= 1
        count = parse(Int, argv[1])
    end

    unsorted = Vector{Cint}(undef, count)
    sorted = Vector{Cint}(undef, count)

    Libc.srand(0xdeadbeef)
    for i in 0:count-1
        unsorted[i+1] = Libc.rand()
    end

    omp_set_max_active_levels(omp_get_supported_active_levels())  # omp_set_nested (1), removed in OpenMP 6.0
    omp_set_dynamic(0)
    @pragma "omp parallel" begin
        @pragma "omp single nowait" num_threads = omp_get_num_threads()
    end

    copyto!(sorted, unsorted)
    stime = omp_get_wtime()
    sort1(sorted, count)
    verify("sort1", stime, sorted, count)

    copyto!(sorted, unsorted)
    stime = omp_get_wtime()
    sort2(sorted, count)
    verify("sort2", stime, sorted, count)

    copyto!(sorted, unsorted)
    stime = omp_get_wtime()
    sort3(sorted, count)
    verify("sort3", stime, sorted, count)

    return 0
end

main()
