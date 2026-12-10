# Translated to Julia from openmp/runtime/test/worksharing/for/omp_collapse_many_GTGEGT_int.c and collapse_test.inc of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

# Non-rectangular loop collapsing.
#
# Nested loops conform to OpenMP 5.2 standard,
# inner loops bounds may depend on outer loops induction variables.
using OMP, Test

const MAX_THREADS = 256

iLB::Int = 0
iUB::Int = 0
jA0::Int = 0
jB0::Int = 0
kA0::Int = 0
kB0::Int = 0

iStep::Int = 0
jA1::Int = 0
jB1::Int = 0
jStep::Int = 0
kA1::Int = 0
kB1::Int = 0
kStep::Int = 0

mutable struct spaceType
    i::Int
    j::Int
    k::Int
end

AllocSpace(size) = [spaceType(0, 0, 0) for _ in 1:size]

# record an iteration
function Set!(space, count, trueCount, i, j, k)
    if count > trueCount
        # number of iterations exceeded
        # will be reported with checks
        return
    end
    space[count].i = i
    space[count].j = j
    space[count].k = k
end

function test()
    pass = 1

    trueCount = 0
    openmpCount = Cuint(0)
    scalarCount = 0
    uselessThreadsOpenMP = 0

    # Use half of the available threads/logical processors.
    num_threads = omp_get_max_threads() ÷ 2

    # Make sure num_threads is not 0 after the division in case
    # omp_get_max_threads() returns 1.
    if num_threads == 0
        num_threads = 1
    end

    if num_threads > MAX_THREADS
        num_threads = MAX_THREADS
    end

    chunkSizesOpenmp = zeros(Culong, num_threads)

    # count iterations and allocate space
    for i in iLB:iStep:iUB+1
        for j in jA0:jStep:jB0
            for k in kA0:kStep:kB0+1
                trueCount += 1
            end
        end
    end

    openmpSpace = AllocSpace(trueCount)
    scalarSpace = AllocSpace(trueCount)

    # fill the scalar (compare) space
    for i in iLB:iStep:iUB+1
        for j in jA0:jStep:jB0
            for k in kA0:kStep:kB0+1
                scalarCount += 1
                Set!(scalarSpace, scalarCount, trueCount, i, j, k)
            end
        end
    end

    # test run body:
    # perform and record OpenMP iterations and thread use
    @pragma "omp parallel num_threads(num_threads)" begin
        gtid = omp_get_thread_num()
        @pragma "omp for collapse(3) private(i, j, k)" for i in iLB:iStep:iUB+1
            for j in jA0:jStep:jB0
                for k in kA0:kStep:kB0+1
                    @pragma "omp atomic update" chunkSizesOpenmp[gtid+1] += 1
                    @pragma "omp atomic capture" count = (openmpCount += Cuint(1))
                    Set!(openmpSpace, count, trueCount, i, j, k)
                end
            end
        end
    end

    # check for the right number of iterations processed
    # (only need to check for less, greater is checked when recording)
    if openmpCount < trueCount
        pass = 0
    elseif openmpCount > trueCount
        pass = 0
    end

    # check openMP for iteration correctnes against scalar
    for i in 0:trueCount-1
        j = 0
        while j < openmpCount
            if (scalarSpace[i+1].i == openmpSpace[j+1].i) &&
               (scalarSpace[i+1].j == openmpSpace[j+1].j) &&
               (scalarSpace[i+1].k == openmpSpace[j+1].k)
                break
            end
            j += 1
        end
        if j == openmpCount
            pass = 0
        end
    end

    # check for efficient thread use
    for i in 0:num_threads-1
        if chunkSizesOpenmp[i+1] == 0
            uselessThreadsOpenMP += 1
        end
    end

    # a check to see if at least more than one thread was used (weakish)
    if (uselessThreadsOpenMP == num_threads - 1) && (trueCount > 1)
        pass = 0
    end

    return pass
end

function main()
    global iLB, iUB, jA0, jA1, jB0, jB1, kA0, kA1, kB0, kB1, iStep, jStep, kStep

    iLB = 3
    iUB = -2
    jA0 = -3
    jA1 = 0
    jB0 = -6
    jB1 = 0
    kA0 = -2
    kA1 = 0
    kB0 = -4
    kB1 = 0
    iStep = -1
    jStep = -1
    kStep = -4
    fail = (test() == 0)

    if !fail
        for outer iStep in -3:-2:-6
            for outer jA0 in -3:3:10
                for outer jB0 in -6:3:6
                    for outer jStep in -1:-2:-10
                        for outer kA0 in -2:4
                            for outer kB0 in -4:2
                                for outer kStep in -2:-4:-10
                                    fail = fail || (test() == 0)
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    return fail
end

@test !main()
