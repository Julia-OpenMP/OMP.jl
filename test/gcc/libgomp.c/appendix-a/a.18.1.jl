# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.18.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const NUMBER_OF_THREADS = 4

const synch = zeros(Int, NUMBER_OF_THREADS)
const work = zeros(Int, NUMBER_OF_THREADS)
const result = zeros(Int, NUMBER_OF_THREADS)

fn1(i) = i * 2

fn2(a, b) = a + b

function main()
    omp_set_num_threads(NUMBER_OF_THREADS)
    @pragma "omp parallel private(iam, neighbor) shared(work, synch)" begin
        iam = omp_get_thread_num()
        synch[iam+1] = 0
        @pragma "omp barrier"
        # Do computation into my portion of work array
        work[iam+1] = fn1(iam)
        # Announce that I am done with my work. The first flush
        # ensures that my work is made visible before synch.
        # The second flush ensures that synch is made visible.
        @pragma "omp flush(work, synch)"
        synch[iam+1] = 1
        @pragma "omp flush(synch)"
        # Wait for neighbor. The first flush ensures that synch is read
        # from memory, rather than from the temporary view of memory.
        # The second flush ensures that work is read from memory, and
        # is done so after the while loop exits.
        neighbor = (iam > 0 ? iam : omp_get_num_threads()) - 1
        while synch[neighbor+1] == 0
            @pragma "omp flush(synch)"
        end
        @pragma "omp flush(work, synch)"
        # Read neighbor's values of work array
        result[iam+1] = fn2(work[neighbor+1], work[iam+1])
    end
    # output result here
    for i in 0:NUMBER_OF_THREADS-1
        neighbor = (i > 0 ? i : NUMBER_OF_THREADS) - 1
        @test result[i+1] == i * 2 + neighbor * 2
    end

    return 0
end

main()
