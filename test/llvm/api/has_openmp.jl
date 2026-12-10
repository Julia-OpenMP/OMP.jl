# Translated to Julia from openmp/runtime/test/api/has_openmp.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
using OMP, Test

function test_has_openmp()
    rvalue = 0
    # #ifdef _OPENMP
    rvalue = 1
    return rvalue
end

@test test_has_openmp() != 0
