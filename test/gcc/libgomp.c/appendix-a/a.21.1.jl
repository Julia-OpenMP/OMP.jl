# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.21.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function work(k)
    @pragma "omp ordered" println(" ", k)
end

function a21(lb, ub, stride)
    @pragma "omp parallel for ordered schedule(dynamic)" for i in lb:stride:ub-1
        work(i)
    end
end

function main()
    a21(0, 100, 5)
    return 0
end

main()
