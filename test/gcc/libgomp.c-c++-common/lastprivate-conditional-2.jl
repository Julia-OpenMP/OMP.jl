# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/lastprivate-conditional-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

r::Int = 0
s::Int = 0
u::Int = 0
v::Int = 0
r2::Int = 0
s2::Int = 0
u2::Int = 0
v2::Int = 0
r3::Int = 0
s3::Int = 0
u3::Int = 0
v3::Int = 0
t::Int = 0
w::Int = 0
w2::Int = 0
w3::Int = 0
p::Int = 0
p2::Int = 0
p3::Int = 0
# int *x, *x2, *x3: indices into a of main (-1 for NULL)
x::Int = -1
x2::Int = -1
x3::Int = -1
y::Int16 = 0
y2::Int16 = 0
y3::Int16 = 0
z::Int = 0
thr1::Int = 0
thr2::Int = 0
@pragma "omp threadprivate(thr1, thr2)"

function foo(a, b, c)
    @pragma "omp for lastprivate(conditional: u, x) reduction(task, +: t)" for i in 15:63
        global t += 1
        if (a[i+1] % 5) == 3
            global u = i
        end
        if (a[i+1] % 7) == 2
            global x = i
        end
    end
    @pragma "omp for lastprivate(conditional: v) reduction(+: r, s) schedule(nonmonotonic: static) reduction(task, +: t)" for i in -3:2:118
        global s += 1
        global t += 1
        if (a[i+4+1] % 11) == 9
            global v = i
        else
            global r += 1
        end
    end
    @pragma "omp for schedule(monotonic: static) lastprivate(conditional: w) reduction(task, +: t)" for j in b:((b & 3) + 7):(b + 115 * c - 1)
        if (a[j+1] % 13) == 5
            global w = j * 2
        end
        global t += 1
    end
    @pragma "omp for schedule(auto) lastprivate(conditional: p) collapse(3) reduction(task, +: t)" for i in -5:2:(b + 5)-1
        for j in (b + 12 + c):-1:(b + 1)
            for k in 0:c:5-1
                global t += 1
                if ((((i + 5) * 13 + (13 - j)) * 5 + k) % 17) == 6
                    global p = i * 10000 + j * 100 + k
                end
            end
        end
    end

    @pragma "omp for schedule(nonmonotonic: static, 2) reduction(task, +: t) lastprivate(conditional: u2, x2)" for i in 15:63
        if (a[i+1] % 5) == 3
            global u2 = i
        end
        if (a[i+1] % 7) == 2
            global x2 = i
        end
        global t += 1
    end
    @pragma "omp for schedule(static, 3) lastprivate(conditional: v2) reduction(+: r2, s2) reduction(task, +: t)" for i in -3:2:118
        global s2 += 1
        if (a[i+4+1] % 11) == 9
            global v2 = i
        else
            global r2 += 1
        end
        global t += 1
    end
    @pragma "omp for lastprivate(conditional: w2) schedule(static, 1) reduction(task, +: t)" for j in b:((b & 3) + 7):(b + 115 * c - 1)
        if (a[j+1] % 13) == 5
            global w2 = j * 2
        end
        global t += 1
    end
    @pragma "omp for schedule(static, 3) collapse(3) reduction(task, +: t) lastprivate(conditional: p2)" for i in -5:2:(b + 5)-1
        for j in (b + 12 + c):-1:(b + 1)
            for k in 0:c:5-1
                global t += 1
                if ((((i + 5) * 13 + (13 - j)) * 5 + k) % 17) == 6
                    global p2 = i * 10000 + j * 100 + k
                end
            end
        end
    end

    @pragma "omp for lastprivate(conditional: u3, x3) reduction(task, +: t) schedule(runtime)" for i in 15:63
        global t = t + 1
        if (a[i+1] % 5) == 3
            global u3 = i
        end
        if (a[i+1] % 7) == 2
            global x3 = i
        end
    end
    @pragma "omp for reduction(task, +: t) lastprivate(conditional: v3) reduction(+: r3, s3) schedule(nonmonotonic: dynamic)" for i in -3:2:118
        global s3 += 1
        if (a[i+4+1] % 11) == 9
            global v3 = i
        else
            global r3 += 1
        end
        global t += 1
    end
    @pragma "omp for schedule(monotonic: guided, 3) lastprivate(conditional: w3) reduction(task, +: t)" for j in b:((b & 3) + 7):(b + 115 * c - 1)
        if (a[j+1] % 13) == 5
            global w3 = j * 2
        end
        global t += 1
    end
    @pragma "omp for schedule(dynamic, 4) lastprivate(conditional: p3) collapse(3) reduction(task, +: t)" for i in -5:2:(b + 5)-1
        for j in (b + 12 + c):-1:(b + 1)
            for k in 0:c:5-1
                global t += 1
                if ((((i + 5) * 13 + (13 - j)) * 5 + k) % 17) == 6
                    global p3 = i * 10000 + j * 100 + k
                end
            end
        end
    end

    # Nasty testcase, verify that even a no-op assignment is accounted
    # for in lastprivate(conditional:).
    @pragma "omp for schedule(monotonic: static, 2) firstprivate(z) lastprivate(conditional: z) reduction(task, +: t)" for k in -2000:7999
        global t += 1
        if k < 3000 && (k & 3) == 1
            global z = k
            global thr1 = k
        elseif k == 7931
            global z = z
            global thr2 = 1
        end
    end

    if thr2 != 0 && z != thr1
        abort()
    end
end

function main()
    a = Vector{Int}(undef, 128)
    for i in 0:127
        a[i+1] = i
    end
    j = 0
    global w = 1234
    @pragma "omp parallel" foo(a, j, j + 1)
    @test u == 63 && v == 115 && w == 140 && x == 58 && r == 55 && s == 61 && p == 30104
    @test u2 == 63 && v2 == 115 && w2 == 140 && x2 == 58 && r2 == 55 && s2 == 61 && p2 == 30104
    @test u3 == 63 && v3 == 115 && w3 == 140 && x3 == 58 && r3 == 55 && s3 == 61 && p3 == 30104
    @test t == 11356
end

main()
@test aborts[] == 0
