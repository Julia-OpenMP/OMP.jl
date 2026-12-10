# Translated to Julia from openmp/runtime/test/misc_bugs/omp_nothing.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

# counts the calls instead of printing "foo"
foo_calls::Int = 0

function foo(x)
    global foo_calls += 1
    return
end

function main()
    x = 4
    # should call foo()
    if x % 2 == 0
        @pragma "omp nothing"
        foo(x)
    end

    # should not call foo()
    x = 3
    if x % 2 == 0
        @pragma "omp nothing"
        foo(x)
    end

    return 0
end

main()
@test foo_calls == 1
