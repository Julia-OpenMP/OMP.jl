# Translated to Julia from openmp/runtime/test/tasking/task_reduction3.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

a::Int = 0
b::Int = 1

function main()
    global a, b

    @pragma "omp parallel" begin
        @pragma "omp sections reduction(task, +: a) reduction(task, *: b)" begin
            @pragma "omp section" begin
                @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
                    a += 1
                    b *= 1
                end
            end
            @pragma "omp section" begin
                @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
                    a += 2
                    b *= 2
                end
            end
            @pragma "omp section" begin
                @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
                    a += 3
                    b *= 3
                end
            end
            @pragma "omp section" begin
                @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
                    a += 4
                    b *= 4
                end
            end
            @pragma "omp section" begin
                @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
                    a += 5
                    b *= 5
                end
            end
        end
    end

    if a != 15
        return 1
    end
    if b != 120
        return 1
    end

    return 0
end

@test main() == 0
