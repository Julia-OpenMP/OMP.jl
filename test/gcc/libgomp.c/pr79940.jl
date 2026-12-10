# Translated to Julia from libgomp/testsuite/libgomp.c/pr79940.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# PR c/79940
using OMP, Test

function main()
    local i, j, l, m
    a = Vector{Int}(undef, 10000); b = Vector{Int}(undef, 10000); c = Vector{Int}(undef, 10000)
    for i in 0:9999
        a[i+1] = i
        b[i+1] = i & 31
    end
    @pragma "omp parallel shared(a, b, c)" begin
        @pragma "omp single" begin
            @pragma "omp taskloop shared(a, b, c)" for i in 0:9999
                c[i+1] = a[i+1] + b[i+1]
            end
        end
    end
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp taskloop shared(a, b, c) lastprivate(i)" for outer i in 0:9999
                c[i+1] += a[i+1] + b[i+1]
            end
            l = i
        end
    end
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp taskloop shared(a, b, c) collapse(2)" for i in 0:99
                for j in 0:99
                    c[i*100+j+1] += a[i*100+j+1] + b[i*100+j+1]
                end
            end
        end
    end
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp taskloop shared(a, b, c) lastprivate(i, j)" for outer i in 0:99
                for outer j in 0:99
                    c[i*100+j+1] += a[i*100+j+1] + b[i*100+j+1]
                end
            end
            m = i * 100 + j
        end
    end
    for i in 0:9999
        @test !(a[i+1] != i || b[i+1] != (i & 31) || c[i+1] != 4 * i + 4 * (i & 31))
    end
    # Julia's loop variables keep the last value of their range, not C's past-the-end value
    @test !(l != 9999 || m != 9999)
    return 0
end

main()
