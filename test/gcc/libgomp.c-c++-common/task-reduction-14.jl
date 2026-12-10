# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-reduction-14.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

@pragma "omp declare reduction(foo : Int) combiner(omp_out += omp_in - 1) initializer(omp_priv = 1)"

function main()
    v = 0
    sixtyfour = Threads.Atomic{Culonglong}(64)
    a = 0; b = 0; c = 0; d = 0; e = 0; f = 0; g = 0
    @pragma "omp parallel" begin
        @pragma "omp for ordered(1) reduction(task, foo: a)" for i in 1:64
            @pragma "omp task in_reduction(foo: a)" a += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 0 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            a += 1
        end
        (a != 128 || v != 64 + 0) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: b) schedule(monotonic: static)" for i in 1:64
            @pragma "omp task in_reduction(foo: b)" b += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 64 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            b += 1
        end
        (b != 128 || v != 64 + 64) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: c) schedule(static, 1)" for i in 1:64
            @pragma "omp task in_reduction(foo: c)" c += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 128 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            c += 1
        end
        (c != 128 || v != 64 + 128) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: d) schedule(monotonic: runtime)" for i in 1:64
            @pragma "omp task in_reduction(foo: d)" d += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 192 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            d += 1
        end
        (d != 128 || v != 64 + 192) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: e) schedule(dynamic, 2)" for i in 1:64
            @pragma "omp task in_reduction(foo: e)" e += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 256 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            e += 1
        end
        (e != 128 || v != 64 + 256) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: f) schedule(monotonic: guided, 3)" for i in 1:64
            @pragma "omp task in_reduction(foo: f)" f += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 320 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            f += 1
        end
        (f != 128 || v != 64 + 320) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: g) schedule(auto)" for i in 1:64
            @pragma "omp task in_reduction(foo: g)" g += 1
            @pragma "omp ordered doacross(sink: i - 1)"
            v += 1
            v - 1 != i + 384 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            g += 1
        end
        (g != 128 || v != 64 + 384) && abort()
        @pragma "omp barrier"
        @pragma "omp single" begin
            v = 0; a = 0; b = 0; c = 0; d = 0; e = 0; f = 0; g = 0
        end
        @pragma "omp for ordered(1) reduction(task, foo: a)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: a)" a += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 0 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            a += 1
        end
        (a != 128 || v != 64 + 0) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: b) schedule(static)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: b)" b += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 64 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            b += 1
        end
        (b != 128 || v != 64 + 64) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: c) schedule(monotonic: static, 1)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: c)" c += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 128 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            c += 1
        end
        (c != 128 || v != 64 + 128) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: d) schedule(runtime)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: d)" d += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 192 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            d += 1
        end
        (d != 128 || v != 64 + 192) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: e) schedule(monotonic: dynamic, 2)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: e)" e += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 256 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            e += 1
        end
        (e != 128 || v != 64 + 256) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: f) schedule(guided, 3)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: f)" f += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 320 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            f += 1
        end
        (f != 128 || v != 64 + 320) && abort()
        @pragma "omp barrier"
        @pragma "omp for ordered(1) reduction(task, foo: g) schedule(monotonic: auto)" for j in Culonglong(1):sixtyfour[]
            @pragma "omp task in_reduction(foo: g)" g += 1
            @pragma "omp ordered doacross(sink: j - 1)"
            v += 1
            v - 1 != j + 384 - 1 && abort()
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            g += 1
        end
        (g != 128 || v != 64 + 384) && abort()
        @pragma "omp barrier"
    end
end

main()
@test aborts[] == 0
