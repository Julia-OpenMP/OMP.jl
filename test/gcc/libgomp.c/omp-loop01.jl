# Translated to Julia from libgomp/testsuite/libgomp.c/omp-loop01.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

const MAX = 1000

# the C library's pseudo-random generator
rand() = @ccall rand()::Cint
srand(seed) = @ccall srand(seed::Cuint)::Cvoid

function main1()
    a = Vector{Cint}(undef, MAX); b = Vector{Cint}(undef, MAX)

    N1 = rand() % 13
    N2 = rand() % (MAX - 51) + 50
    step = rand() % 7 + 1

    for i in N1:step:N2
        a[i+1] = 42 + i
    end

    # COUNTING UP (<).  Fill in array 'b' in parallel.
    fill!(b, 0)
    @pragma "omp parallel shared(a, b, N1, N2, step) private(i)" begin
        @pragma "omp for" for i in N1:step:N2-1
            b[i+1] = a[i+1]
        end
    end

    # COUNTING UP (<).  Check that all the cells were filled in properly.
    for i in N1:step:N2-1
        @test a[i+1] == b[i+1]
    end

    # COUNTING UP (<=).  Fill in array 'b' in parallel.
    fill!(b, 0)
    @pragma "omp parallel shared(a, b, N1, N2, step) private(i)" begin
        @pragma "omp for" for i in N1:step:N2
            b[i+1] = a[i+1]
        end
    end

    # COUNTING UP (<=).  Check that all the cells were filled in properly.
    for i in N1:step:N2
        @test a[i+1] == b[i+1]
    end

    # COUNTING DOWN (>).  Fill in array 'b' in parallel.
    fill!(b, 0)
    @pragma "omp parallel shared(a, b, N1, N2, step) private(i)" begin
        @pragma "omp for" for i in N2:-step:N1+1
            b[i+1] = a[i+1]
        end
    end

    # COUNTING DOWN (>).  Check that all the cells were filled in properly.
    for i in N2:-step:N1+1
        @test a[i+1] == b[i+1]
    end

    # COUNTING DOWN (>=).  Fill in array 'b' in parallel.
    fill!(b, 0)
    @pragma "omp parallel shared(a, b, N1, N2, step) private(i)" begin
        @pragma "omp for" for i in N2:-step:N1
            b[i+1] = a[i+1]
        end
    end

    # COUNTING DOWN (>=).  Check that all the cells were filled in properly.
    for i in N2:-step:N1
        @test a[i+1] == b[i+1]
    end
end

function main()
    srand(0)
    for i in 0:9
        main1()
    end
    return 0
end

main()
