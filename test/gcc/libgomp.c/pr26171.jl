# Translated to Julia from libgomp/testsuite/libgomp.c/pr26171.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/26171
using OMP, Test

thrv::Int = 0
@pragma "omp threadprivate(thrv)"

function main()
    global thrv = 1
    return 0
end

main()
