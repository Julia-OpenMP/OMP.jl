# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/allocate-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

# Julia has no address of scalar variables: only the alignment of arrays is checked.

mutable struct S
    a::Int
    b::Int
end

function foo(x, p, q, px, h, fl)
    y, r, n = 0, 0, 8
    local l, l3
    l2 = Vector{Int}(undef, 4)
    n2 = 9
    local i2, j2, l4
    n3 = 10
    local i3, j3, l5
    n4 = 11
    local i4, j4, l6
    local i5, n5
    v, w = Vector{Int}(undef, x), Vector{Int}(undef, x)
    r2 = [0, 0, 0, 0]
    xo = x
    s = S(27, 29)
    for i in 0:3
        p[i+1] = 0
    end
    for i in 0:2
        q[i+1] = 0
    end
    for i in 0:x-1
        w[i+1] = i
    end
    @pragma "omp parallel private(y, v) firstprivate(x) allocate(align(32): x) allocate(align(128): y) allocate(v)" begin
        if x != 42
            abort()
        end
        @pragma "omp barrier"
        y = 1
        x += 1
        v[1] = 7
        v[42] = 8
        @pragma "omp barrier"
        if x != 43 || y != 1
            abort()
        end
        if v[1] != 7 || v[42] != 8
            abort()
        end
        if (fl & 2) != 0 && (UInt(pointer(v)) & 63) != 0
            abort()
        end
    end
    x = xo
    @pragma "omp teams" begin
        @pragma "omp parallel private(y) firstprivate(x, w) allocate(allocator(h), align(32): x) allocate(align(128), allocator(h): y) allocate(allocator(h): w)" begin
            if x != 42 || w[18] != 17 || w[42] != 41
                abort()
            end
            @pragma "omp barrier"
            y = 1
            x += 1
            w[20] += 1
            @pragma "omp barrier"
            if x != 43 || y != 1 || w[20] != 20
                abort()
            end
            if (fl & 1) != 0 && (UInt(pointer(w)) & 63) != 0
                abort()
            end
        end
    end
    x = xo
    @pragma "omp parallel for private(y) firstprivate(x) allocate(allocator(h), align(32): x, y, r) allocate(align(128), allocator(h): l, n) reduction(+: r) lastprivate(l) linear(n: 16)" for i in 0:63
        if x != 42
            abort()
        end
        y = 1
        l = i
        n += y + 15
        r += i
    end
    x = xo
    @pragma "omp parallel" begin
        @pragma "omp for lastprivate(l2) private(i1) allocate(allocator(h): l2, l3) allocate(allocator(h), align(16): i1) lastprivate(conditional: l3)" for i1 in 0:63
            l2[1] = i1
            l2[2] = i1 + 1
            l2[3] = i1 + 2
            l2[4] = i1 + 3
            if i1 < 37
                l3 = i1
            end
            if (fl & 1) != 0 && (UInt(pointer(l2)) & 63) != 0
                abort()
            end
        end
        @pragma "omp for collapse(2) lastprivate(l4, i2, j2) linear(n2: 17) allocate(allocator(h), align(8): n2, l4, i2, j2)" for outer i2 in 3:4
            for outer j2 in 17:2:21
                n2 += 17
                l4 = i2 * 31 + j2
            end
        end
        @pragma "omp for collapse(2) lastprivate(l5, i3, j3) linear(n3: 17) schedule(static, 3) allocate(align(16): n3, l5, i3, j3)" for outer i3 in 3:4
            for outer j3 in 17:2:22
                n3 += 17
                l5 = i3 * 31 + j3
            end
        end
        @pragma "omp for collapse(2) lastprivate(l6, i4, j4) linear(n4: 17) schedule(dynamic) allocate(align(16), allocator(h): n4, l6, i4, j4)" for outer i4 in 3:4
            for outer j4 in 17:2:21
                n4 += 17
                l6 = i4 * 31 + j4
            end
        end
        @pragma "omp for lastprivate(i5) allocate(align(32): i5)" for outer i5 in 1:3:16
        end
        @pragma "omp for reduction(.+: p[3:2+px], q[1:3], r2) allocate(align(16), allocator(h): p, q, r2)" for i in 0:31
            p[3] += i
            p[4] += 2 * i
            q[1] += 3 * i
            q[3] += 4 * i
            r2[1] += 5 * i
            r2[4] += 6 * i
            # Can't really rely on alignment of &p[0], the implementation could
            # allocate the whole array or do what GCC does and allocate only part
            # of it.
            if (fl & 1) != 0 && ((UInt(pointer(q)) | UInt(pointer(r2))) & 63) != 0
                abort()
            end
            if ((UInt(pointer(q)) | UInt(pointer(r2))) & 15) != 0
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(x) allocate(align(8): x, y)" begin
            if x != 42
                abort()
            end
            x += 1
            y = 21
            if x != 43 || y != 21
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(x) allocate(allocator(h), align(32): x, y)" begin
            if x != 42
                abort()
            end
            x += 1
            y = 21
            if x != 43 || y != 21
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(s) allocate(align(16): s, y)" begin
            if s.a != 27 || s.b != 29
                abort()
            end
            s.a += 1
            s.b += 1
            y = 21
            if s.a != 28 || s.b != 30 || y != 21
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(s) allocate(allocator(h): s, y)" begin
            if s.a != 27 || s.b != 29
                abort()
            end
            s.a += 1
            s.b += 1
            y = 21
            if s.a != 28 || s.b != 30 || y != 21
                abort()
            end
        end
    end
    @test r == 64 * 63 ÷ 2 && l == 63 && n == 8 + 16 * 64
    @test l2[1] == 63 && l2[2] == 63 + 1 && l2[3] == 63 + 2 && l2[4] == 63 + 3 && l3 == 36
    # Julia: the loop variables keep the last values of their ranges, not C's past-the-end values
    @test i2 == 4 && j2 == 21 && n2 == 9 + 6 * 17 && l4 == 4 * 31 + 21
    @test i3 == 4 && j3 == 21 && n3 == 10 + 6 * 17 && l5 == 4 * 31 + 21
    @test i4 == 4 && j4 == 21 && n4 == 11 + 6 * 17 && l6 == 4 * 31 + 21
    @test i5 == 16
    @test (p[3] == (32 * 31) ÷ 2 && p[4] == 2 * (32 * 31) ÷ 2
           && q[1] == 3 * (32 * 31) ÷ 2 && q[3] == 4 * (32 * 31) ÷ 2
           && r2[1] == 5 * (32 * 31) ÷ 2 && r2[4] == 6 * (32 * 31) ÷ 2)
    r = 0
    x = xo
    @pragma "omp parallel shared(x, y, r, n5) firstprivate(h)" begin
        @pragma "omp masked" n5 = omp_get_num_threads()
        @pragma "omp scope private(y) firstprivate(x) reduction(+: r) allocate(allocator(h), align(32): x) allocate(align(128), allocator(h): y) allocate(align(32), allocator(h): r)" begin
            if x != 42
                abort()
            end
            @pragma "omp barrier"
            y = 1
            x += 1
            r += 1
            @pragma "omp barrier"
            if x != 43 || y != 1 || r != 1
                abort()
            end
        end
    end
    @test x == 42 && r == n5
end

function bar(x, h)
    y, r, n = 0, 0, 8
    local l, l3
    l2 = Vector{Int}(undef, 4)
    n2 = 9
    local i2, j2, l4
    n3 = 10
    local i3, j3, l5
    n4 = 11
    local i4, j4, l6
    local i5
    s = S(27, 29)
    xo = x
    @pragma "omp parallel private(y) firstprivate(x) allocate(x, y)" begin
        if x != 42
            abort()
        end
        @pragma "omp barrier"
        y = 1
        x += 1
        @pragma "omp barrier"
        if x != 43 || y != 1
            abort()
        end
    end
    x = xo
    @pragma "omp teams" begin
        @pragma "omp parallel private(y) firstprivate(x) allocate(allocator(h): x, y)" begin
            if x != 42
                abort()
            end
            @pragma "omp barrier"
            y = 1
            x += 1
            @pragma "omp barrier"
            if x != 43 || y != 1
                abort()
            end
        end
    end
    x = xo
    @pragma "omp parallel for private(y) firstprivate(x) allocate(allocator(h): x, y, r, l, n) reduction(+: r) lastprivate(l) linear(n: 16)" for i in 0:63
        if x != 42
            abort()
        end
        y = 1
        l = i
        n += y + 15
        r += i
    end
    x = xo
    @pragma "omp parallel" begin
        @pragma "omp for lastprivate(l2) private(i1) allocate(allocator(h): l2, l3, i1) lastprivate(conditional: l3)" for i1 in 0:63
            l2[1] = i1
            l2[2] = i1 + 1
            l2[3] = i1 + 2
            l2[4] = i1 + 3
            if i1 < 37
                l3 = i1
            end
        end
        @pragma "omp for collapse(2) lastprivate(l4, i2, j2) linear(n2: 17) allocate(allocator(h): n2, l4, i2, j2)" for outer i2 in 3:4
            for outer j2 in 17:2:21
                n2 += 17
                l4 = i2 * 31 + j2
            end
        end
        @pragma "omp for collapse(2) lastprivate(l5, i3, j3) linear(n3: 17) schedule(static, 3) allocate(n3, l5, i3, j3)" for outer i3 in 3:4
            for outer j3 in 17:2:22
                n3 += 17
                l5 = i3 * 31 + j3
            end
        end
        @pragma "omp for collapse(2) lastprivate(l6, i4, j4) linear(n4: 17) schedule(dynamic) allocate(allocator(h): n4, l6, i4, j4)" for outer i4 in 3:4
            for outer j4 in 17:2:21
                n4 += 17
                l6 = i4 * 31 + j4
            end
        end
        @pragma "omp for lastprivate(i5) allocate(i5)" for outer i5 in 1:3:16
        end
        @pragma "omp task private(y) firstprivate(x) allocate(x, y)" begin
            if x != 42
                abort()
            end
            x += 1
            y = 21
            if x != 43 || y != 21
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(x) allocate(allocator(h): x, y)" begin
            if x != 42
                abort()
            end
            x += 1
            y = 21
            if x != 43 || y != 21
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(s) allocate(s, y)" begin
            if s.a != 27 || s.b != 29
                abort()
            end
            s.a += 1
            s.b += 1
            y = 21
            if s.a != 28 || s.b != 30 || y != 21
                abort()
            end
        end
        @pragma "omp task private(y) firstprivate(s) allocate(allocator(h), align(16): s, y)" begin
            if s.a != 27 || s.b != 29
                abort()
            end
            s.a += 1
            s.b += 1
            y = 21
            if s.a != 28 || s.b != 30 || y != 21
                abort()
            end
        end
    end
    @test r == 64 * 63 ÷ 2 && l == 63 && n == 8 + 16 * 64
    @test l2[1] == 63 && l2[2] == 63 + 1 && l2[3] == 63 + 2 && l2[4] == 63 + 3 && l3 == 36
    # Julia: the loop variables keep the last values of their ranges, not C's past-the-end values
    @test i2 == 4 && j2 == 21 && n2 == 9 + 6 * 17 && l4 == 4 * 31 + 21
    @test i3 == 4 && j3 == 21 && n3 == 10 + 6 * 17 && l5 == 4 * 31 + 21
    @test i4 == 4 && j4 == 21 && n4 == 11 + 6 * 17 && l6 == 4 * 31 + 21
    @test i5 == 16
end

function main()
    traits = [omp_alloctrait_t(omp_atk_alignment, 64),
              omp_alloctrait_t(omp_atk_fallback, omp_atv_null_fb)]
    a = omp_init_allocator(omp_default_mem_space, 2, traits)
    p, q = Vector{Int}(undef, 4), Vector{Int}(undef, 3)
    @test a != omp_null_allocator
    omp_set_default_allocator(omp_default_mem_alloc)
    foo(42, p, q, 2, omp_null_allocator, 0)
    foo(42, p, q, 2, omp_default_mem_alloc, 0)
    foo(42, p, q, 2, a, 1)
    omp_set_default_allocator(a)
    foo(42, p, q, 2, omp_null_allocator, 3)
    foo(42, p, q, 2, omp_default_mem_alloc, 2)
    bar(42, a)
    omp_destroy_allocator(a)
end

main()
@test aborts[] == 0
