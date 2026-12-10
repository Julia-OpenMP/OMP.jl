# Translated to Julia from libgomp/testsuite/libgomp.c/debug-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
# PR debug/36617
using OMP, Test

function f1()
    local v1k
    v1l = 0
    v1i = 6
    v1j = 8
    @pragma "omp parallel private(v1k) firstprivate(v1j) shared(v1i) reduction(+: v1l)" begin
        v1k = v1i + v1j
        let v1m = 1
            v1l = v1m
        end
    end
    return v1l
end

v2k::Int = 9

function f2()
    v2i = 6
    v2j = 7
    @pragma "omp single private(v2i) firstprivate(v2k)" begin
        v2l = v2j + v2k
        v2i = 8
        global v2k = 10
        v2j = v2l + v2i
    end
    return v2i + v2j
end

function f3()
    v3i = 6
    v3j = 7
    v3k = 9
    @pragma "omp parallel" begin
        @pragma "omp masked" v3i += 1
        @pragma "omp single private(v3i) firstprivate(v3k)" begin
            v3l = v3j + v3k
            v3i = 8
            v3k = 10
            v3j = v3l + v3i
        end
        @pragma "omp atomic" v3k += 1
    end
    return v3i + v3j
end

v4k::Int = 9
v4l::Int = 0

function f4()
    v4i = 6
    v4j = 7
    v4n = 0
    @pragma "omp sections private(v4i) firstprivate(v4k) reduction(+: v4l)" begin
        @pragma "omp section" begin
            v4m = v4j + v4k
            v4i = 8
            global v4k = 10
            global v4l += 1
            v4n = v4m + v4i
        end
        @pragma "omp section" begin
            v4o = v4j + v4k
            v4i = 10
            global v4k = 11
            global v4l += 1
        end
    end
    return v4i + v4j + v4l + v4n
end

function f5()
    v5i = 6
    v5j = 7
    v5k = 9
    v5l = 0
    v5n = 0
    v5p = 0
    @pragma "omp parallel" begin
        @pragma "omp masked" v5p += 1
        @pragma "omp sections private(v5i) firstprivate(v5k) reduction(+: v5l)" begin
            @pragma "omp section" begin
                v5m = v5j + v5k
                v5i = 8
                v5k = 10
                v5l += 1
                v5n = v5m + v5i
            end
            @pragma "omp section" begin
                v5o = v5j + v5k
                v5i = 10
                v5k = 11
                v5l += 1
            end
        end
    end
    return v5i + v5j + v5l + v5n + v5p
end

v6k::Int = 9
v6l::Int = 0

function f6()
    v6i = 6
    v6j = 7
    v6n = 0
    @pragma "omp for private(v6i) firstprivate(v6k) reduction(+: v6l)" for v6n in 0:2
        v6m = v6j + v6k
        v6i = 8
        global v6l += 1
    end
    return v6i + v6j + v6k + v6l + v6n
end

function f7()
    v7i = 6
    v7j = 7
    v7k = 9
    v7l = 0
    v7n = 0
    v7o = 1
    @pragma "omp parallel" begin
        @pragma "omp masked" v7o += 1
        @pragma "omp for private(v7i) firstprivate(v7k) reduction(+: v7l)" for v7n in 0:2
            v7m = v7j + v7k
            v7i = 8
            v7l += 1
        end
    end
    return v7i + v7j + v7k + v7l + v7n
end

function main()
    f1()
    f2()
    f3()
    f4()
    f5()
    f6()
    f7()
    return 0
end

main()
