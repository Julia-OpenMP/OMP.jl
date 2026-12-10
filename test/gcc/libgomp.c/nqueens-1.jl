# Translated to Julia from libgomp/testsuite/libgomp.c/nqueens-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

cnt::Int = 0
@pragma "omp threadprivate(cnt)"

function nqueens(a::Vector{Int8}, n, pos)
    # b[i] = j means the queen in i-th row is in column j.
    b = Vector{Int8}(undef, pos + 1)
    copyto!(b, 1, a, 1, pos)
    for i in 0:n-1
        j = 0
        while j < pos
            if b[j+1] == i || b[j+1] == i + pos - j || i == b[j+1] + pos - j
                break
            end
            j += 1
        end
        if j < pos
            continue
        end
        if pos == n - 1
            # Found a solution.  Could output it here.
            global cnt += 1
        else
            b[pos+1] = i
            let b = copy(b)  # the task's firstprivate copy of the C array
                @pragma "omp task" nqueens(b, n, pos + 1)
            end
        end
    end
end

function main()
    n = 8
    @test !(n < 1 || n > 127)
    global cnt = 0
    nqueens(Int8[], n, 0)
    @pragma "omp parallel" begin
        global cnt = 0
    end
    tempcnt = 0
    @pragma "omp parallel reduction(+: tempcnt)" begin
        @pragma "omp single" nqueens(Int8[], n, 0)
        tempcnt = cnt
    end
    global cnt = tempcnt
    return 0
end

main()
