# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/taskgroup-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const v = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16]

function main()
    @pragma "omp parallel num_threads(4)" begin
        @pragma "omp single" begin
            @pragma "omp taskgroup" begin
                for i in 0:2:15
                    @pragma "omp task" begin
                        @pragma "omp task" v[i+1] += 1
                        @pragma "omp task" v[i+2] += 1
                    end
                end
            end
            for i in 0:15
                v[i+1] != i + 2 && abort()
            end
            @pragma "omp taskgroup" begin
                for i in 0:2:15
                    @pragma "omp task" begin
                        @pragma "omp task" v[i+1] += 1
                        @pragma "omp task" v[i+2] += 1
                        @pragma "omp taskwait"
                    end
                end
            end
            for i in 0:15
                v[i+1] != i + 3 && abort()
            end
            @pragma "omp taskgroup" begin
                for i in 0:2:15
                    @pragma "omp task" begin
                        @pragma "omp task" v[i+1] += 1
                        v[i+2] += 1
                    end
                end
                @pragma "omp taskwait"
                for i in 0:2:15
                    @pragma "omp task" v[i+2] += 1
                end
            end
            for i in 0:15
                v[i+1] != i + 4 + (i & 1) && abort()
            end
            @pragma "omp taskgroup" begin
                for i in 0:2:15
                    @pragma "omp taskgroup" begin
                        @pragma "omp task" v[i+1] += 1
                        @pragma "omp task" v[i+2] += 1
                    end
                    (v[i+1] != i + 5 || v[i+2] != i + 7) && abort()
                    @pragma "omp task" v[i+1] += 1
                end
            end
            for i in 0:15
                v[i+1] != i + 6 && abort()
            end
        end
    end
end

main()
@test aborts[] == 0
