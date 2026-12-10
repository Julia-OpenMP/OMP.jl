# Translated to Julia from tests/directive/target/omp_target_dot.cc of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Minimal unit-test for a GPU *reduction* offloaded as an asynchronous (nowait)
# target task -- a dot product.  Each
#   `target teams distribute parallel for reduction(+:acc) ... nowait`
# reduces partial sums across teams through the per-launch device reduction
# buffer + kernel-launch-environment (KLE) that XKOMP allocates for reduction
# kernels; the final scalar is copied back as part of the async target task and
# joined with `taskwait` before the host reads it.
#
# Two independent dot products are launched back-to-back with distinct depend
# tokens (so the runtime may run them concurrently -- each therefore needs its
# OWN reduction buffer/KLE) and joined by a single `taskwait`.  The whole thing
# is repeated REPS times to shake out races.  Every device result must match the
# host reference computed in the same precision.
using OMP, Test
include("../../common.h.jl")

const N = 1 << 16   # large enough to span many teams -> real teams reduction
const REPS = 8

function main()
    ndevices = omp_get_num_devices()
    if ndevices < 1
        TEST_PASS()
        return
    end

    x = Vector{Float64}(undef, N)
    y = Vector{Float64}(undef, N)
    z = Vector{Float64}(undef, N)

    # Varied (but bounded) data so the reduction actually sums distinct terms;
    # the host reference is accumulated in the same double precision.
    ref_xy = 0.0
    ref_xz = 0.0
    for i in 0:N-1
        x[i+1] = Float64(i % 17) * 0.5 + 1.0
        y[i+1] = Float64(i % 13) * 0.25 + 0.5
        z[i+1] = Float64(i % 7) * 0.75 - 0.5
        ref_xy += x[i+1] * y[i+1]
        ref_xz += x[i+1] * z[i+1]
    end

    # Resident, read-only operands for the whole run.
    @pragma "omp target enter data map(to: x[1:N], y[1:N], z[1:N])"

    @pragma "omp parallel num_threads(2)" begin
        @pragma "omp single" begin
            for r in 0:REPS-1
                dot_xy = 0.0
                dot_xz = 0.0

                # Two independent async reductions: distinct depend tokens, so
                # they may overlap and each needs its own device reduction
                # buffer / KLE.
                # The operands are resident on the device (target enter data
                # above), so map(present:) asserts their presence without copying.
                @pragma "omp target teams distribute parallel for reduction(+: dot_xy) map(present: x[1:N], y[1:N]) depend(inout: dot_xy) nowait" for i in 0:N-1
                    dot_xy += x[i+1] * y[i+1]
                end

                @pragma "omp target teams distribute parallel for reduction(+: dot_xz) map(present: x[1:N], z[1:N]) depend(inout: dot_xz) nowait" for i in 0:N-1
                    dot_xz += x[i+1] * z[i+1]
                end

                # Join both asynchronous target tasks before reading the results.
                @pragma "omp taskwait"

                @CHECK_NEAR(dot_xy, ref_xy, 1e-9)
                @CHECK_NEAR(dot_xz, ref_xz, 1e-9)
            end
        end
    end

    @pragma "omp target exit data map(release: x[1:N], y[1:N], z[1:N])"

    TEST_PASS()
end

main()
