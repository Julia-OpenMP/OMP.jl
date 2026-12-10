# Translated to Julia from libgomp/testsuite/libgomp.c/scan-13.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

r::Float32 = 1.0f0
const a = zeros(Float32, 1024)
const b = zeros(Float32, 1024)

function foo(a, b)
    global r
    @pragma "omp for simd reduction(inscan, *: r)" for i in 0:1023
        r *= a[i+1]
        @pragma "omp scan inclusive(r)"
        b[i+1] = r
    end
end

function bar()
    s = -Inf32
    @pragma "omp parallel for simd reduction(inscan, max: s)" for i in 0:1023
        s = s > a[i+1] ? s : a[i+1]
        @pragma "omp scan inclusive(s)"
        b[i+1] = s
    end
    return s
end

function main()
    s = 1.0f0
    for i in 0:1023
        if i < 80
            a[i+1] = (i & 1) != 0 ? 0.25f0 : 0.5f0
        elseif i < 200
            a[i+1] = i % 3 == 0 ? 2.0f0 : i % 3 == 1 ? 4.0f0 : 1.0f0
        elseif i < 280
            a[i+1] = (i & 1) != 0 ? 0.25f0 : 0.5f0
        elseif i < 380
            a[i+1] = i % 3 == 0 ? 2.0f0 : i % 3 == 1 ? 4.0f0 : 1.0f0
        else
            if i % 6 == 0
                a[i+1] = 0.25f0
            elseif i % 6 == 1
                a[i+1] = 2.0f0
            elseif i % 6 == 2
                a[i+1] = -1.0f0
            elseif i % 6 == 3
                a[i+1] = -4.0f0
            elseif i % 6 == 4
                a[i+1] = 0.5f0
            elseif i % 6 == 5
                a[i+1] = 1.0f0
            else
                a[i+1] = 0.0f0
            end
        end
        b[i+1] = -19.0f0
    end
    @pragma "omp parallel" foo(a, b)
    @test r * 16384.0f0 == 0.125f0
    m = -175.25f0
    for i in 0:1023
        s *= a[i+1]
        @test b[i+1] == s
        a[i+1] = m - (i % 3 == 1 ? 2.0f0 : i % 3 == 2 ? 4.0f0 : 0.0f0)
        b[i+1] = -231.75f0
        m += 0.75f0
    end
    @test bar() == 592.0f0
    s = -Inf32
    for i in 0:1023
        if s < a[i+1]
            s = a[i+1]
        end
        @test b[i+1] == s
    end
    return 0
end

main()
