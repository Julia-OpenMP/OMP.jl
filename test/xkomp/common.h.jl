# Translated to Julia from tests/common.h of XKOMP.
# SPDX-License-Identifier: BSD-3-Clause
#
# Tests must be correct for any team size the runtime hands out: per-thread scratch arrays
# are sized to XKOMP_TEST_MAXT.

# upper bound on the team sizes the tests rely on for per-thread scratch
const XKOMP_TEST_MAXT = 1024

# run each test several times to shake out races, and split a decently large iteration
# space across the team
const REPETITIONS = 10
const LOOPCOUNT = 1000
const NUM_TASKS = 64

# Checks run in OpenMP threads, where `@test` cannot record: failed checks are counted,
# and TEST_PASS tests the count.
const FAILURES = Threads.Atomic{Int}(0)

function check_failed(msg...)
    println(stderr, "[xkomp-test] ", msg...)
    Threads.atomic_add!(FAILURES, 1)
    return nothing
end

at(source::LineNumberNode) = " at $(source.file):$(source.line)"

macro CHECK(cond)
    msg = "CHECK failed: ($cond)" * at(__source__)
    return :($(esc(cond)) ? nothing : check_failed($msg))
end

macro CHECK_EQ(a, b)
    return quote
        let va = $(esc(a)), vb = $(esc(b))
            va == vb ? nothing : check_failed($("CHECK_EQ failed: $a ("), va, $(") != $b ("), vb, $(")" * at(__source__)))
        end
    end
end

# floating-point closeness (absolute or relative tolerance)
macro CHECK_NEAR(a, b, tol)
    return quote
        let va = Float64($(esc(a))), vb = Float64($(esc(b))), d = abs(va - vb)
            d <= $(esc(tol)) * max(abs(vb), 1.0) ? nothing :
                check_failed($("CHECK_NEAR failed: $a ("), va, $(") vs $b ("), vb, "), diff ", d, $(at(__source__)))
        end
    end
end

TEST_PASS() = @test FAILURES[] == 0
