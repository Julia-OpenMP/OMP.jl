# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depend-iterator-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const arr, arr2, arr3 = zeros(Cint, 64), zeros(Cint, 64), zeros(Cint, 64)

# returns the index in arr of C's returned pointer
function foo(x, y, z)
    local v
    if x == 1
        if z != 0 || y < 0 || y >= 64
            abort()
        end
        @pragma "omp atomic capture" begin
            v = arr2[y+1]
            arr2[y+1] += 1
        end
        if v != 0
            abort()
        end
        return y + 1
    elseif x == 2
        if y < 0 || y > 60 || (y & 3) != 0 || z < 0 || z >= 4
            abort()
        end
        @pragma "omp atomic" arr2[y+z+1] = arr2[y+z+1] + 4
        return y + z + 1
    elseif x == 3
        if z < 0 || z > 60 || (z & 3) != 0 || y < 0 || y >= 4
            abort()
        end
        @pragma "omp atomic" arr2[y+z+1] = arr2[y+z+1] + 16
        return y + z + 1
    elseif x == 4
        if y != 0 || z > 64 || z <= 0
            abort()
        end
        @pragma "omp atomic" arr2[z] = arr2[z] + 64
        return z
    elseif x == 5
        if ((y & 3) != 0 || y < 64 || y >= 96
            || (z & 127) != 0 || z < 512 || z >= 1024)
            abort()
        end
        y = (y - 64) + (z - 512) ÷ 128
        @pragma "omp atomic" arr2[y+1] = arr2[y+1] + 256
        return y + 1
    elseif x == 6
        if ((y & 3) != 0 || y <= 64 || y > 96
            || (z & 127) != 1 || z <= 513 || z > 1025)
            abort()
        end
        y = (y - 68) + (z - 641) ÷ 128
        @pragma "omp atomic" arr2[y+1] = arr2[y+1] + 1024
        return y + 1
    else
        abort()
    end
end

beg::Cint = 0
end_::Cint = 0  # `end` in C, a Julia keyword
step::Cint = 0
step2::Cint = 0
begu::Cuint = 0
endu::Cuint = 0

function main()
    global beg = 60
    global end_ = -4
    global step = -4
    global step2 = 4
    global begu = -64 % Cuint
    global endu = -32 % Cuint
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            for i in 0:63
                @pragma "omp task depend(iterator(j = i:i), out: arr[foo(1, j, 0)])" arr[i+1] = i
            end
            @pragma "omp task depend(iterator(k = beg:step:end_+1, l = 0:3), inout: arr[foo(2, k, l)], arr[foo(3, l, k)]) private(i)" for i in 0:63
                if arr[i+1] != i
                    abort()
                else
                    arr[i+1] = arr[i+1] + 1
                end
            end
            # C iterates over pointers p from &arr3[64] down to &arr3[1]: here over p - &arr3[0]
            @pragma "omp task depend(iterator(p = 64:-1:1), inout: arr[foo(4, 0, p)]) depend(in: beg)" for i in 0:63
                if arr[i+1] != i + 1
                    abort()
                else
                    arr[i+1] = arr[i+1] + 2
                end
            end
            @pragma "omp task depend(iterator(n = begu:Cuint(step2):endu-Cuint(1), o = Cuint(512):Cuchar(128):Cuint(1023)), inout: arr[foo(5, n + Cuint(128), o)])" for i in 0:63
                if arr[i+1] != i + 3
                    abort()
                else
                    arr[i+1] = arr[i+1] + 4
                end
            end
            @pragma "omp task depend(iterator(p = endu:step:begu+Cuint(1), q = Cuint(1025):Cchar(-128):Cuint(514)), in: arr[foo(6, p + Cuint(128), q)])" for i in 0:63
                if arr[i+1] != i + 7
                    abort()
                else
                    arr[i+1] = arr[i+1] + 8
                end
            end
        end
    end
    for m in 0:63
        @test arr[m+1] == m + 15 && arr2[m+1] == (m < 32 ? 1365 : 85)
    end
end

main()
@test aborts[] == 0
