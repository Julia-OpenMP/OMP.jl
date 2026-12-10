# Translated to Julia from libgomp/testsuite/libgomp.c/doacross-3.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const N = 256
const a = zeros(Cint, N)
const b = zeros(Cint, N ÷ 16, 8, 4)
const c = zeros(Cint, N ÷ 32, 8, 8)
const g = zeros(Cint, N ÷ 16, 8, 6)
d::Int = 0
e::Int = 0
f::UInt64 = 0

function main()
    local i::UInt64 = 0
    j = k = l = m = 0
    @pragma "omp parallel private(l)" begin
        @pragma "omp for schedule(guided, 3) ordered(1) nowait" for i in UInt64(1):N+f-1
            @pragma "omp atomic write" a[i+1] = 1
            @pragma "omp ordered doacross(sink: i - 1)"
            if i > 1
                @pragma "omp atomic read" l = a[i]
                l < 2 && abort()
            end
            @pragma "omp atomic write" a[i+1] = 2
            if i < N - 1
                @pragma "omp atomic read" l = a[i+2]
                l == 3 && abort()
            end
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            @pragma "omp atomic write" a[i+1] = 3
        end
        @pragma "omp for schedule(guided) ordered(3) nowait" for i in UInt64(3):N÷16-2+f
            for j in 0:2:7
                for k in 1:3
                    @pragma "omp atomic write" b[i+1, j+1, k+1] = 1
                    @pragma "omp ordered doacross(sink: i, j - 2, k - 1) doacross(sink: i - 2, j - 2, k + 1)"
                    @pragma "omp ordered doacross(sink: i - 3, j + 2, k - 2)"
                    if j >= 2 && k > 1
                        @pragma "omp atomic read" l = b[i+1, j-1, k]
                        l < 2 && abort()
                    end
                    @pragma "omp atomic write" b[i+1, j+1, k+1] = 2
                    if i >= 5 && j >= 2 && k < 3
                        @pragma "omp atomic read" l = b[i-1, j-1, k+2]
                        l < 2 && abort()
                    end
                    if i >= 6 && j < N ÷ 16 - 3 && k == 3
                        @pragma "omp atomic read" l = b[i-2, j+3, k-1]
                        l < 2 && abort()
                    end
                    @pragma "omp ordered doacross(source: omp_cur_iteration)"
                    @pragma "omp atomic write" b[i+1, j+1, k+1] = 3
                end
            end
        end
        @pragma "omp for collapse(2) ordered(61) schedule(guided, 15)" for i in UInt64(2):N÷32-1+f
            for j in 7:-1:2
                for k in 6:-2:0
                    for m000 in 4:4
                    for m001 in 4:4
                    for m002 in 4:4
                    for m003 in 4:4
                    for m010 in 4:4
                    for m011 in 4:4
                    for m012 in 4:4
                    for m013 in 4:4
                    for m020 in 4:4
                    for m021 in 4:4
                    for m022 in 4:4
                    for m023 in 4:4
                    for m030 in 4:4
                    for m031 in 4:4
                    for m032 in 4:4
                    for m033 in 4:4
                    for m100 in 4:4
                    for m101 in 4:4
                    for m102 in 4:4
                    for m103 in 4:4
                    for m110 in 4:4
                    for m111 in 4:4
                    for m112 in 4:4
                    for m113 in 4:4
                    for m120 in 4:4
                    for m121 in 4:4
                    for m122 in 4:4
                    for m123 in 4:4
                    for m130 in 4:4
                    for m131 in 4:4
                    for m132 in 4:4
                    for m133 in 4:4
                    for m200 in 4:4
                    for m201 in 4:4
                    for m202 in 4:4
                    for m203 in 4:4
                    for m210 in 4:4
                    for m211 in 4:4
                    for m212 in 4:4
                    for m213 in 4:4
                    for m220 in 4:4
                    for m221 in 4:4
                    for m222 in 4:4
                    for m223 in 4:4
                    for m230 in 4:4
                    for m231 in 4:4
                    for m232 in 4:4
                    for m233 in 4:4
                    for m300 in 4:4
                    for m301 in 4:4
                    for m302 in 4:4
                    for m303 in 4:4
                    for m310 in 4:4
                    for m311 in 4:4
                    for m312 in 4:4
                    for m313 in 4:4
                    for m320 in 4:4
                    for m321 in 4:4
                    for m322 in 4:4
                    for m323 in 4:4
                    for m330 in 4:4
                    for m331 in 4:4
                    for m332 in 4:4
                    for m333 in 4:4
                        @pragma "omp atomic write" c[i+1, j+1, k+1] = 1
                        @pragma "omp ordered
                                 doacross(sink: i, j, k + 2,
                                     m000, m001, m002, m003, m010, m011, m012, m013, m020, m021, m022, m023,
                                     m030, m031, m032, m033, m100, m101, m102, m103, m110, m111, m112, m113,
                                     m120, m121, m122, m123, m130, m131, m132, m133, m200, m201, m202, m203,
                                     m210, m211, m212, m213, m220, m221, m222, m223, m230, m231, m232, m233,
                                     m300, m301, m302, m303, m310, m311, m312, m313, m320, m321)
                                 doacross(sink: i - 2, j + 1, k - 4,
                                     m000, m001, m002, m003, m010, m011, m012, m013, m020, m021, m022, m023,
                                     m030, m031, m032, m033, m100, m101, m102, m103, m110, m111, m112, m113,
                                     m120, m121, m122, m123, m130, m131, m132, m133, m200, m201, m202, m203,
                                     m210, m211, m212, m213, m220, m221, m222, m223, m230, m231, m232, m233,
                                     m300, m301, m302, m303, m310, m311, m312, m313, m320, m321)
                                 doacross(sink: i - 1, j - 2, k - 2,
                                     m000, m001, m002, m003, m010, m011, m012, m013, m020, m021, m022, m023,
                                     m030, m031, m032, m033, m100, m101, m102, m103, m110, m111, m112, m113,
                                     m120, m121, m122, m123, m130, m131, m132, m133, m200, m201, m202, m203,
                                     m210, m211, m212, m213, m220, m221, m222, m223, m230, m231, m232, m233,
                                     m300, m301, m302, m303, m310, m311, m312, m313, m320, m321)"
                        if k <= 4
                            @pragma "omp atomic read" l = c[i+1, j+1, k+3]
                            l < 2 && abort()
                        end
                        @pragma "omp atomic write" c[i+1, j+1, k+1] = 2
                        if i >= 4 && j < 7 && k >= 4
                            @pragma "omp atomic read" l = c[i-1, j+2, k-3]
                            l < 2 && abort()
                        end
                        if i >= 3 && j >= 4 && k >= 2
                            @pragma "omp atomic read" l = c[i, j-1, k-1]
                            l < 2 && abort()
                        end
                        @pragma "omp ordered doacross(source: omp_cur_iteration)"
                        @pragma "omp atomic write" c[i+1, j+1, k+1] = 3
                    end end end end end end end end end end end end end end end end
                    end end end end end end end end end end end end end end end end
                    end end end end end end end end end end end end end end end end
                    end end end end end end end end end end end end end end end end
                end
            end
        end
        @pragma "omp for schedule(guided, 5) ordered(3) nowait" for j in 0:N÷16-2
            for k in 0:2:7
                for i in UInt64(3):5+f
                    @pragma "omp atomic write" g[j+1, k+1, i+1] = 1
                    @pragma "omp ordered doacross(sink: j, k - 2, i - 1) doacross(sink: j - 2, k - 2, i + 1)"
                    @pragma "omp ordered doacross(sink: j - 3, k + 2, i - 2)"
                    if k >= 2 && i > 3
                        @pragma "omp atomic read" l = g[j+1, k-1, i]
                        l < 2 && abort()
                    end
                    @pragma "omp atomic write" g[j+1, k+1, i+1] = 2
                    if j >= 2 && k >= 2 && i < 5
                        @pragma "omp atomic read" l = g[j-1, k-1, i+2]
                        l < 2 && abort()
                    end
                    if j >= 3 && k < N ÷ 16 - 3 && i == 5
                        @pragma "omp atomic read" l = g[j-2, k+3, i-1]
                        l < 2 && abort()
                    end
                    @pragma "omp ordered doacross(source: omp_cur_iteration)"
                    @pragma "omp atomic write" g[j+1, k+1, i+1] = 3
                end
            end
        end
        @pragma "omp for collapse(2) ordered(4) lastprivate(i, j, k)" for outer i in UInt64(2):f+2
            for outer j in d+1:-1:0
                for outer k in 0:d-1
                    for l in 0:d+1
                        @pragma "omp ordered doacross(source: omp_cur_iteration)"
                        @pragma "omp ordered doacross(sink: i - 2, j + 2, k - 2, l)"
                        e == 0 && abort()
                    end
                end
            end
        end
        @pragma "omp single" begin
            # Julia's for leaves the last value of its range (C: past it), an empty one the previous value
            (i != 2 || j != 0 || k != 0) && abort()
            i = 8; j = 9; k = 10
        end
        @pragma "omp for collapse(2) ordered(4) lastprivate(i, j, k, m)" for outer i in UInt64(2):f+2
            for outer j in d+1:-1:0
                for outer k in 0:d+1
                    for outer m in 0:d-1
                        @pragma "omp ordered doacross(source: omp_cur_iteration)"
                        @pragma "omp ordered doacross(sink: i - 2, j + 2, k - 2, m)"
                        abort()
                    end
                end
            end
        end
        @pragma "omp single" (i != 2 || j != 0 || k != 1 || m != 0) && abort()
        @pragma "omp for collapse(2) ordered(4) nowait" for i in UInt64(2):f+2
            for j in d:-1:1
                for k in 0:d+1
                    for l in 0:d+3
                        @pragma "omp ordered doacross(source: omp_cur_iteration)"
                        @pragma "omp ordered doacross(sink: i - 2, j + 2, k - 2, l)"
                        e == 0 && abort()
                    end
                end
            end
        end
        @pragma "omp for nowait" for i in UInt64(0):N-1
            a[i+1] != 3 * (i >= 1) && abort()
        end
        @pragma "omp for collapse(2) private(k) nowait" for i in UInt64(0):N÷16-1
            for j in 0:7
                for k in 0:3
                    b[i+1, j+1, k+1] != 3 * (i >= 3 && i < N ÷ 16 - 1 && (j & 1) == 0 && k >= 1) && abort()
                end
            end
        end
        @pragma "omp for collapse(3) nowait" for i in UInt64(0):N÷32-1
            for j in 0:7
                for k in 0:7
                    c[i+1, j+1, k+1] != 3 * (i >= 2 && j >= 2 && (k & 1) == 0) && abort()
                end
            end
        end
        @pragma "omp for collapse(2) private(k) nowait" for i in UInt64(0):N÷16-1
            for j in 0:7
                for k in 0:5
                    g[i+1, j+1, k+1] != 3 * (i < N ÷ 16 - 1 && (j & 1) == 0 && k >= 3) && abort()
                end
            end
        end
    end
    return 0
end

main()
@test aborts[] == 0
