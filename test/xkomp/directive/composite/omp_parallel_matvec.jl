# Translated to Julia from tests/directive/composite/omp_parallel_matvec.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Dense matrix-vector product y = A*x.  Each row is independent, distributed by
# a `parallel for`; the result is validated against a serial reference.
using OMP, Test
include("../../common.h.jl")

const ROWS = 128
const COLS = 96

function test_matvec()
    A = zeros(Float64, ROWS * COLS)
    x = zeros(Float64, COLS)
    y = zeros(Float64, ROWS)
    yref = zeros(Float64, ROWS)

    for c in 0:COLS-1
        x[c+1] = 0.5 * c + 1.0
    end
    for r in 0:ROWS-1
        for c in 0:COLS-1
            A[r*COLS+c+1] = 0.01 * (r + 1) + 0.001 * c
        end
    end

    # serial reference
    for r in 0:ROWS-1
        s = 0.0
        for c in 0:COLS-1
            s += A[r*COLS+c+1] * x[c+1]
        end
        yref[r+1] = s
    end

    # parallel
    @pragma "omp parallel for num_threads(4) shared(A, x, y)" for r in 0:ROWS-1
        s = 0.0
        for c in 0:COLS-1
            s += A[r*COLS+c+1] * x[c+1]
        end
        y[r+1] = s
    end

    for r in 0:ROWS-1
        @CHECK_NEAR(y[r+1], yref[r+1], 1e-9)
    end
end

for r in 1:REPETITIONS
    test_matvec()
end
TEST_PASS()
