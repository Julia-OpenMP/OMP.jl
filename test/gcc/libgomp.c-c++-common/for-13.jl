# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/for-13.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const a = zeros(UInt16, 256)

# C's pointers into a (and to its rows of n elements) are indices of a, from 0

@noinline function bar(y, z)
    if y < 5 || y > 222 || y == 124
        abort()
    end
    a[y+1] += z
end

@noinline function foo(q, r, s, n)
    @pragma "omp for" for p in q:n:r-1
        bar(p, 1)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 2)
    end
    @pragma "omp for" for p in q:n:r-1
        bar(p, 4)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 8)
    end
    @pragma "omp for" for p in q:n:r-1
        bar(p, 16)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 32)
    end
    @pragma "omp for" for p in q:n:r-1
        bar(p, 64)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 128)
    end
end

@noinline function baz(q, r, s, n)
    @pragma "omp for" for p in q:n:r-1
        bar(p, 256)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 512)
    end
    @pragma "omp for" for p in q:n:r-1
        bar(p, 1024)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 2048)
    end
    @pragma "omp for" for p in q:n:r-1
        bar(p, 4096)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 8192)
    end
    @pragma "omp for" for p in q:n:r-1
        bar(p, 16384)
    end
    @pragma "omp for" for p in s:-n:r+1
        bar(p, 32768)
    end
end

function main()
    j = 7
    @pragma "omp parallel" begin
        foo(5 + (j - 7), 124 + (j - 7), 222 + (j - 7), j)
        baz(5 + (j - 7), 124 + (j - 7), 222 + (j - 7), j)
    end
    for i in 0:255
        if i < 5 || i > 222 || i == 124 || ((i - 5) % 7) != 0
            @test a[i+1] == 0
        elseif i < 124
            @test a[i+1] == 1 + 4 + 16 + 64 + 256 + 1024 + 4096 + 16384
        elseif i > 124
            @test a[i+1] == 2 + 8 + 32 + 128 + 512 + 2048 + 8192 + 32768
        end
    end
end

main()
@test aborts[] == 0
