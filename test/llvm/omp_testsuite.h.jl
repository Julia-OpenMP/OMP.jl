# Translated to Julia from openmp/runtime/test/omp_testsuite.h and omp_my_sleep.h of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception

const LOOPCOUNT = 1000   # number of iterations to split amongst threads
const REPETITIONS = 10   # number of times to run each test

# seconds
const SLEEPTIME = 1

const NUM_TASKS = 25
const MAX_TASKS_PER_THREAD = 5

# a sleep with a better resolution, which only stops the calling thread
my_sleep(sleeptime) = Libc.systemsleep(sleeptime)
