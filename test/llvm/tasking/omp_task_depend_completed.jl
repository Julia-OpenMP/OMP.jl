# Translated to Julia from openmp/runtime/test/tasking/omp_task_depend_completed.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# A dependent task must see its predecessor's writes even when the predecessor
# completes before the dependent task is created. Failures on weakly ordered
# machines are intermittent; use several buffers and repeat the handoff.
using OMP, Test

const Pairs = 16
const Elements = 3072
const Regions = 2000
const data = zeros(Cint, Pairs, Elements)
const ready = AtomicMemory{Cint}(undef, Pairs)

function main()
    errors = 0
    omp_set_dynamic(0)
    for region in 1:Regions
        for p in 0:Pairs-1
            @atomic :monotonic ready[p+1] = 0
        end
        @pragma "omp parallel num_threads(4)" begin
            # Bring old buffer contents into each worker's cache.
            old = Threads.Atomic{Cint}()
            for p in 0:Pairs-1
                for i in 0:16:Elements-1
                    old[] = data[p+1, i+1]
                end
            end
            @pragma "omp barrier"
            @pragma "omp single" for p in 0:Pairs-1
                @pragma "omp task firstprivate(p, region) depend(out: data[p+1, :])" begin
                    for i in 0:Elements-1
                        data[p+1, i+1] = region
                    end
                    # Only delay creation of the consumer. A release/acquire handoff
                    # here would hide the missing ordering in dependence processing.
                    @atomic :monotonic ready[p+1] = 1
                end
                while (@atomic :monotonic ready[p+1]) == 0
                end
                @pragma "omp task firstprivate(p, region) shared(errors) depend(inout: data[p+1, :])" begin
                    stale = 0
                    for i in 0:Elements-1
                        stale |= data[p+1, i+1] != region
                    end
                    @pragma "omp atomic update" errors += stale
                end
            end
        end
        if errors != 0
            return 1
        end
    end
    return 0
end

@test main() == 0
