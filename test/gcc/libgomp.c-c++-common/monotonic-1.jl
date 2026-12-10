# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/monotonic-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

# abort() in code run by OpenMP threads, where `@test` cannot record
const aborts = Threads.Atomic{Int}(0)
abort() = (Threads.atomic_add!(aborts, 1); nothing)

const MONOTONIC_UNDEF = -1

function main()
    @pragma "omp parallel" begin
        cnt = omp_get_num_threads()
        thr = omp_get_thread_num()
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for nowait schedule(static, 5)" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                l >= i && abort()
                cnt == 1 && abort()
                n != 5 && abort()
                n = 1
                c += 1
            end
            if n == 1
                (i % 5) != 0 && abort()
                (i ÷ 5) % cnt != thr && abort()
            end
            l = i
        end
        if cnt == 1
            (n != 73 || l != 73 - 1 || c != 1) && abort()
        elseif thr > 73 ÷ 5
            (l != MONOTONIC_UNDEF || c != 0 || n != 0) && abort()
        elseif thr == 73 ÷ 5
            (l != 73 - 1 || c != 1 || n != 73 % 5) && abort()
        elseif c == 0
            abort()
        elseif l == 73 - 1
            (thr != (73 ÷ 5) % cnt || n != 73 % 5) && abort()
        elseif (n % 5) != 0
            abort()
        end
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for schedule(monotonic: static, 7) nowait" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                l >= i && abort()
                cnt == 1 && abort()
                n != 7 && abort()
                n = 1
                c += 1
            end
            if n == 1
                (i % 7) != 0 && abort()
                (i ÷ 7) % cnt != thr && abort()
            end
            l = i
        end
        if cnt == 1
            (n != 73 || l != 73 - 1 || c != 1) && abort()
        elseif thr > 73 ÷ 7
            (l != MONOTONIC_UNDEF || c != 0 || n != 0) && abort()
        elseif thr == 73 ÷ 7
            (l != 73 - 1 || c != 1 || n != 73 % 7) && abort()
        elseif c == 0
            abort()
        elseif l == 73 - 1
            (thr != (73 ÷ 7) % cnt || n != 73 % 7) && abort()
        elseif (n % 7) != 0
            abort()
        end
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for nowait schedule(static)" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                abort()
            end
            l = i
        end
        c > 1 && abort()
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for nowait schedule(monotonic, simd: static)" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                abort()
            end
            l = i
        end
        c > 1 && abort()
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for schedule(monotonic: dynamic, 5) nowait" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                l >= i && abort()
                ((n % 5) != 0 || n == 0) && abort()
                n = 1
                c += 1
            end
            l = i
        end
        if l == 73 - 1
            n % 5 != 73 % 5 && abort()
        elseif l == MONOTONIC_UNDEF
            (n != 0 || c != 0) && abort()
        elseif (n % 5) != 0 || n == 0
            abort()
        end
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for nowait schedule(dynamic, 7) ordered(1)" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                l >= i && abort()
                ((n % 7) != 0 || n == 0) && abort()
                n = 1
                c += 1
            end
            @pragma "omp ordered doacross(source: omp_cur_iteration)"
            if MONOTONIC_UNDEF > 0
                @pragma "omp ordered doacross(sink: i)"
            else
                @pragma "omp ordered doacross(sink: i - 1)"
            end
            l = i
        end
        if l == 73 - 1
            n % 7 != 73 % 7 && abort()
        elseif l == MONOTONIC_UNDEF
            (n != 0 || c != 0) && abort()
        elseif (n % 7) != 0 || n == 0
            abort()
        end
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for schedule(monotonic: guided, 7) nowait" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                l >= i && abort()
                n < 7 && abort()
                n = 1
                c += 1
            end
            l = i
        end
        l = MONOTONIC_UNDEF
        c = 0
        n = 0
        @pragma "omp for nowait schedule(guided, 7) ordered" for i in 0:73-1
            if l == MONOTONIC_UNDEF
                n = 1
                c += 1
            elseif l == i - 1
                n += 1
            else
                l >= i && abort()
                n < 7 && abort()
                n = 1
                c += 1
            end
            @pragma "omp ordered" l = i
        end
    end
end

main()
@test aborts[] == 0
