# Translated to Julia from openmp/runtime/test/worksharing/for/omp_collapse_one_int.c and collapse_test.inc of the LLVM Project.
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
    for i in iLB:iStep:iUB
        for j in i+jA0:jStep:i+jB0
            for k in j+kA0:kStep:j+kB0
                trueCount += 1
            end
        end
    end

    openmpSpace = AllocSpace(trueCount)
    scalarSpace = AllocSpace(trueCount)

    # fill the scalar (compare) space
    for i in iLB:iStep:iUB
        for j in i+jA0:jStep:i+jB0
            for k in j+kA0:kStep:j+kB0
                scalarCount += 1
                Set!(scalarSpace, scalarCount, trueCount, i, j, k)
            end
        end
    end

    # test run body:
    # perform and record OpenMP iterations and thread use
    @pragma "omp parallel num_threads(num_threads)" begin
        gtid = omp_get_thread_num()
        @pragma "omp for collapse(3) private(i, j, k)" for i in iLB:iStep:iUB
            for j in i+jA0:jStep:i+jB0
                for k in j+kA0:kStep:j+kB0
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
    global iLB, iUB, jA0, jB0, kA0, kB0, iStep, jStep, kStep
    iLB = -2
    iUB = 3
    jA0 = -7
    jB0 = 13
    kA0 = -20
    kB0 = 111
    iStep = 5
    jStep = 9
    kStep = 10
    fail = (test() == 0)
    return fail
end

@test !main()
