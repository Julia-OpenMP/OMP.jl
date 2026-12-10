# KASTORS plasma: port of kastors/plasma/src/timing.inc, include/timing.h, include/flops.h (BSD-3-Clause)
# The includer defines `_FMULS(M, N)`, `_FADDS(M, N)`, `RunTest(params)` -> (check residual, time) and
# `IBSIZE` (Makefile.am's -DIBSIZE).

const EPSILON = 1.0E-9

FMULS_GETRF(m, n) = m < n ?
    0.5 * Float64(m) * (Float64(m) * (Float64(n) - (1.0 / 3.0) * m - 1.0) + Float64(n)) + (2.0 / 3.0) * m :
    0.5 * Float64(n) * (Float64(n) * (Float64(m) - (1.0 / 3.0) * n - 1.0) + Float64(m)) + (2.0 / 3.0) * n
FADDS_GETRF(m, n) = m < n ?
    0.5 * Float64(m) * (Float64(m) * (Float64(n) - (1.0 / 3.0) * m) - Float64(n)) + (1.0 / 6.0) * m :
    0.5 * Float64(n) * (Float64(n) * (Float64(m) - (1.0 / 3.0) * n) - Float64(m)) + (1.0 / 6.0) * n
FMULS_POTRF(n) = Float64(n) * (((1.0 / 6.0) * Float64(n) + 0.5) * Float64(n) + (1.0 / 3.0))
FADDS_POTRF(n) = Float64(n) * (((1.0 / 6.0) * Float64(n)) * Float64(n) - (1.0 / 6.0))
FMULS_GEQRF(m, n) = m > n ?
    Float64(n) * (Float64(n) * (0.5 - (1.0 / 3.0) * Float64(n) + Float64(m)) + Float64(m) + 23.0 / 6.0) :
    Float64(m) * (Float64(m) * (-0.5 - (1.0 / 3.0) * Float64(m) + Float64(n)) + 2.0 * Float64(n) + 23.0 / 6.0)
FADDS_GEQRF(m, n) = m > n ?
    Float64(n) * (Float64(n) * (0.5 - (1.0 / 3.0) * Float64(n) + Float64(m)) + 5.0 / 6.0) :
    Float64(m) * (Float64(m) * (-0.5 - (1.0 / 3.0) * Float64(m) + Float64(n)) + Float64(n) + 5.0 / 6.0)

# gettimeofday
cWtime() = time()

function run(params::UserParameters)::Float64
    params.succeed = 1

    if params.matrix_size <= 0
        params.matrix_size = 2048
    end

    if params.blocksize <= 0
        params.blocksize = 128
    end

    if IBSIZE && params.iblocksize <= 0
        params.iblocksize = params.blocksize
    end

    N = params.matrix_size
    M = params.matrix_size
    fadds = _FADDS(M, N)
    fmuls = _FMULS(M, N)
    flops = 1e-9 * (fmuls + fadds)

    check_res, t = RunTest(params)
    if check_res > EPSILON && params.check
        params.succeed = 0
    end

    # return gflops
    return flops / t
end
