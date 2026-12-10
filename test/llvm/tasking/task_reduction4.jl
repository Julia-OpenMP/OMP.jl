# Translated to Julia from openmp/runtime/test/tasking/task_reduction4.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

a::Int = 0
b::Int = 1

function main()
    global a, b

    @pragma "omp parallel reduction(task, +: a) reduction(task, *: b)" begin
        @pragma "omp single" begin
            for i in 1:5
                @pragma "omp task in_reduction(+: a) in_reduction(*: b)" begin
                    a += i
                    b *= i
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
