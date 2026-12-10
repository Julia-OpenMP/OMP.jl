# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depobj-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function dep()
    x = 1
    local d1::omp_depend_t, d2::omp_depend_t
    @pragma "omp depobj init(in(x): d1)"
    @pragma "omp depobj init(in(x): d2)"
    @pragma "omp depobj update(out: d2)"
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(depobj: d2)" x = 2
            @pragma "omp task shared(x) depend(depobj: d1)" if x != 2
                abort()
            end
        end
    end
    @pragma "omp depobj destroy(d2)"
    @pragma "omp depobj destroy(d1)"
end

function dep2()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 1
            local d1::omp_depend_t, d2::omp_depend_t
            @pragma "omp depobj init(out(x): d1)"
            # C: depobj(*&d2), and depobj((&d2)[0]) below
            @pragma "omp depobj init(in(x): d2)"
            @pragma "omp depobj update(in: d2)"
            @pragma "omp task shared(x) depend(depobj: d1)" x = 2
            @pragma "omp task shared(x) depend(depobj: d2)" if x != 2
                abort()
            end
            @pragma "omp taskwait"
            @pragma "omp depobj destroy(d1)"
            @pragma "omp depobj destroy(d2)"
        end
    end
end

function dep3()
    d = Vector{omp_depend_t}(undef, 2)
    @pragma "omp parallel" begin
        x = 1
        @pragma "omp single" begin
            @pragma "omp depobj init(out(x): d[1])"
            @pragma "omp depobj init(in(x): d[2])"
            @pragma "omp task shared(x) depend(depobj: d[1])" x = 2
            @pragma "omp task shared(x) depend(depobj: d[2])" if x != 2
                abort()
            end
        end
    end
    @pragma "omp depobj destroy(d[1])"
    @pragma "omp depobj destroy(d[2])"
end

xx::Int = 0
global dd1::omp_depend_t, dd2::omp_depend_t

function antidep()
    global xx = 1
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(xx) depend(depobj: dd2)" if xx != 1
                abort()
            end
            @pragma "omp task shared(xx) depend(depobj: dd1)" global xx = 2
        end
    end
end

function main()
    global dd1, dd2
    dep()
    dep2()
    dep3()
    @pragma "omp depobj init(inout(xx): dd1)"
    @pragma "omp depobj init(in(xx): dd2)"
    antidep()
    @pragma "omp depobj destroy(dd2)"
    @pragma "omp depobj destroy(dd1)"
end

main()
@test aborts[] == 0
