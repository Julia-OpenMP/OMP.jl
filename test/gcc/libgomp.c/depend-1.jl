# Translated to Julia from libgomp/testsuite/libgomp.c/depend-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

function dep()
    x = 1
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
        end
    end
end

function dep2()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 1
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp taskwait"
        end
    end
end

function dep3()
    @pragma "omp parallel" begin
        x = 1
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
        end
    end
end

function firstpriv()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 1
            @pragma "omp task depend(out: x)" x = 2
            @pragma "omp task depend(in: x)" x != 1 && abort()
        end
    end
end

function antidep()
    x = 1
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(in: x)" x != 1 && abort()
            @pragma "omp task shared(x) depend(out: x)" x = 2
        end
    end
end

function antidep2()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 1
            @pragma "omp taskgroup" begin
                @pragma "omp task shared(x) depend(in: x)" x != 1 && abort()
                @pragma "omp task shared(x) depend(out: x)" x = 2
            end
        end
    end
end

function antidep3()
    @pragma "omp parallel" begin
        x = 1
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(in: x)" x != 1 && abort()
            @pragma "omp task shared(x) depend(out: x)" x = 2
        end
    end
end

function outdep()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 0
            @pragma "omp task shared(x) depend(out: x)" x = 1
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp taskwait"
            x != 2 && abort()
        end
    end
end

function concurrent()
    x = 1
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
        end
    end
end

function concurrent2()
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            x = 1
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp taskwait"
        end
    end
end

function concurrent3()
    @pragma "omp parallel" begin
        x = 1
        @pragma "omp single" begin
            @pragma "omp task shared(x) depend(out: x)" x = 2
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
            @pragma "omp task shared(x) depend(in: x)" x != 2 && abort()
        end
    end
end

function main()
    dep()
    dep2()
    dep3()
    firstpriv()
    antidep()
    antidep2()
    antidep3()
    outdep()
    concurrent()
    concurrent2()
    concurrent3()
    return 0
end

main()
@test aborts[] == 0
