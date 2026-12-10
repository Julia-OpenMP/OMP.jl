# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/lastprivate-conditional-4.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

x::Int = 0
y::Int = 0
r::Int = 0
s::Int = 0
t::Int = 0

function foo(a)
    @pragma "omp sections lastprivate(conditional: x, y)" begin
        @pragma "omp section" begin
            if a[1] != 0
                global x = a[1]
            end
        end
        @pragma "omp section" begin
            if a[2] != 0
                global x = a[2]
            end
            if a[3] != 0
                global y = a[3]
            end
        end
        @pragma "omp section" begin
            if a[4] != 0
                global y = a[4]
            end
        end
        @pragma "omp section" begin
            if a[5] != 0
                global x = a[5]
            end
        end
        @pragma "omp section" begin
            if a[6] != 0
                global x = a[6]
            end
            if a[7] != 0
                global y = a[7]
            end
        end
    end
end

function bar(a)
    @pragma "omp sections lastprivate(conditional: x, y) reduction(task, +: t)" begin
        @pragma "omp section" begin
            if a[1] != 0
                global x = a[1]
            end
        end
        @pragma "omp section" begin
            if a[2] != 0
                global x = a[2]
            end
            if a[3] != 0
                global y = a[3]
            end
            @pragma "omp task in_reduction(+: t)" global t += 1
        end
        @pragma "omp section" begin
            if a[4] != 0
                global y = a[4]
            end
        end
        @pragma "omp section" begin
            if a[5] != 0
                global x = a[5]
            end
        end
        @pragma "omp section" begin
            @pragma "omp task in_reduction(+: t)" global t += 1
            if a[6] != 0
                global x = a[6]
            end
            if a[7] != 0
                global y = a[7]
            end
        end
    end
end

function baz(a)
    @pragma "omp sections lastprivate(conditional: x, y) reduction(+: r, s)" begin
        @pragma "omp section" begin
            if a[1] != 0
                global x = a[1]
            end
        end
        @pragma "omp section" begin
            if a[2] != 0
                global x = a[2]
            end
            global r += 1
            global s += 1
            if a[3] != 0
                global y = a[3]
            end
        end
        @pragma "omp section" begin
            if a[4] != 0
                global y = a[4]
            end
        end
        @pragma "omp section" begin
            global s += 1
            if a[5] != 0
                global x = a[5]
            end
        end
        @pragma "omp section" begin
            if a[6] != 0
                global x = a[6]
            end
            if a[7] != 0
                global y = a[7]
            end
            global s += 1
        end
    end
end

# C string literals, with their terminating NUL
function main()
    @pragma "omp parallel" begin
        foo(b"\0\1\2\3\0\5\0")
        (x != 5 || y != 3) && abort()
        @pragma "omp barrier"
        foo(b"\6\0\0\0\0\0\7\0")
        (x != 6 || y != 7) && abort()
        @pragma "omp barrier"
        foo(b"\7\6\5\4\3\2\1\0")
        (x != 2 || y != 1) && abort()
        @pragma "omp barrier"
        foo(b"\0\0\4\3\0\7\0")
        (x != 7 || y != 3) && abort()
        @pragma "omp barrier"
        bar(b"\0\1\2\4\0\5\0")
        (x != 5 || y != 4 || t != 2) && abort()
        @pragma "omp barrier"
        bar(b"\6\0\0\0\0\0\7\0")
        (x != 6 || y != 7 || t != 4) && abort()
        @pragma "omp barrier"
        bar(b"\7\6\5\4\3\2\1\0")
        (x != 2 || y != 1 || t != 6) && abort()
        @pragma "omp barrier"
        bar(b"\0\0\4\3\0\7\0")
        (x != 7 || y != 3 || t != 8) && abort()
        @pragma "omp barrier"
        baz(b"\0\1\2\4\0\5\0")
        (x != 5 || y != 4 || r != 1 || s != 3) && abort()
        @pragma "omp barrier"
        baz(b"\6\0\0\0\0\0\7\0")
        (x != 6 || y != 7 || r != 2 || s != 6) && abort()
        @pragma "omp barrier"
        baz(b"\7\6\5\4\3\2\1\0")
        (x != 2 || y != 1 || r != 3 || s != 9) && abort()
        @pragma "omp barrier"
        baz(b"\0\0\4\3\0\7\0")
        (x != 7 || y != 3 || r != 4 || s != 12) && abort()
    end
end

main()
@test aborts[] == 0
