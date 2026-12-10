# Translated to Julia from libgomp/testsuite/libgomp.c/vla-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main(args = ARGS)
    argc = length(args) + 1
    n = argc < 5 ? 12 : 31
    a = Vector{Int8}(undef, n + 3)
    b = Vector{UInt16}(undef, n ÷ 2 - 1)
    c = Vector{Cint}(undef, n * 2 + 1)

    for i in 0:n+2
        a[i+1] = i
    end
    for i in 0:n÷2-2
        b[i+1] = (i << 8) | i
    end
    for i in 0:n*2
        c[i+1] = (i << 24) | i
    end
    l = 0
    m = n
    @pragma "omp parallel default(shared) num_threads(4) firstprivate(a, m) private(b, i) reduction(+: l)" begin
        for i in 0:m+2
            if a[i+1] != i
                l += 1
            end
        end
        for i in 0:m*2
            if c[i+1] != ((i << 24) | i)
                l += 1
            end
        end
        @pragma "omp barrier"
        a[1:m+3] .= omp_get_thread_num()
        for i in 0:m÷2-2
            b[i+1] = a[1] + 7
        end
        @pragma "omp masked" begin
            for i in 0:m*2
                c[i+1] = a[1] + 16
            end
        end
        @pragma "omp barrier"
        if a[1] != omp_get_thread_num()
            l += 1
        end
        for i in 1:m+2
            if a[i+1] != a[1]
                l += 1
            end
        end
        for i in 0:m÷2-2
            if b[i+1] != a[1] + 7
                l += 1
            end
        end
        for i in 0:m*2
            if c[i+1] != 16
                l += 1
            end
        end
    end
    @test l == 0
    for i in 0:n*2
        if c[i+1] != 16
            l += 1
        end
    end
end

main()
