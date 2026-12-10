# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/masked-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function foo(x, a)
    @pragma "omp masked" begin
        omp_get_thread_num() != 0 && abort()
        a[128+1] += 1
    end
    @pragma "omp masked filter(0)" begin
        omp_get_thread_num() != 0 && abort()
        a[129+1] += 1
    end
    @pragma "omp masked filter(7)" begin
        omp_get_thread_num() != 7 && abort()
        a[130+1] += 1
    end
    @pragma "omp masked filter(x)" begin
        omp_get_thread_num() != x && abort()
        a[131+1] += 1
    end
    @pragma "omp masked taskloop simd filter(x) grainsize(12) simdlen(4)" for i in 0:127
        a[i+1] += i
    end
end

function main()
    a = zeros(Int, 136)
    @pragma "omp parallel num_threads(4)" foo(4, a)
    for i in 0:127
        @test a[i+1] == 0
    end
    @test a[128+1] == 1 && a[129+1] == 1 && a[130+1] == 0 && a[131+1] == 0
    @pragma "omp parallel num_threads(4)" foo(3, a)
    for i in 0:127
        @test a[i+1] == i
    end
    @test a[128+1] == 2 && a[129+1] == 2 && a[130+1] == 0 && a[131+1] == 1
    @pragma "omp parallel num_threads(8)" foo(8, a)
    for i in 0:127
        @test a[i+1] == i
    end
    @test a[128+1] == 3 && a[129+1] == 3 && a[130+1] == 1 && a[131+1] == 1
    @pragma "omp parallel num_threads(8)" foo(6, a)
    for i in 0:127
        @test a[i+1] == 2 * i
    end
    @test a[128+1] == 4 && a[129+1] == 4 && a[130+1] == 2 && a[131+1] == 2
    for i in 0:7
        a[i+1] = 0
    end
    # The filter expression can evaluate to different values in different threads.
    @pragma "omp parallel masked num_threads(8) filter(omp_get_thread_num() + 1)" a[omp_get_thread_num()+1] += 1
    for i in 0:7
        @test a[i+1] == 0
    end
    # And multiple threads can be filtered.
    @pragma "omp parallel masked num_threads(8) filter(omp_get_thread_num() & ~1)" a[omp_get_thread_num()+1] += 1
    for i in 0:7
        @test a[i+1] == ((i & 1) == 0)
    end
end

main()
@test aborts[] == 0
