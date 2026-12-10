# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/depend-iterator-2.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

v::Cint = 0

@noinline function foo(p, i)
    global v
    @pragma "omp task depend(out: p[1])" v = v + 1
    @pragma "omp task depend(in: p[1])" v = v + 1
    @pragma "omp task depend(inout: p[1])" v = v + 1
    @pragma "omp task depend(mutexinoutset: p[1])" v = v + 1
    @pragma "omp task depend(out: p[1]) depend(in: p[2])" v = v + 1
    @pragma "omp task depend(in: p[1]) depend(inout: p[2])" v = v + 1
    @pragma "omp task depend(inout: p[1]) depend(mutexinoutset: p[2])" v = v + 1
    @pragma "omp task depend(mutexinoutset: p[1]) depend(out: p[2])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), out: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), in: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), inout: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), mutexinoutset: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), out: p[j+1]) depend(iterator(j = 0:1), in: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), in: p[j+1]) depend(iterator(j = 0:1), inout: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), inout: p[j+1]) depend(iterator(j = 0:1), mutexinoutset: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:1), mutexinoutset: p[j+1]) depend(iterator(j = 0:1), out: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), out: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), in: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), inout: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), mutexinoutset: p[j+1])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), out: p[j+1]) depend(iterator(j = 0:i-1), in: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), in: p[j+1]) depend(iterator(j = 0:i-1), inout: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), inout: p[j+1]) depend(iterator(j = 0:i-1), mutexinoutset: p[j+3])" v = v + 1
    @pragma "omp task depend(iterator(j = 0:i-1), mutexinoutset: p[j+1]) depend(iterator(j = 0:i-1), out: p[j+3])" v = v + 1
end

function main()
    p = Vector{Cint}(undef, 4)
    foo(p, 2)
    foo(p, -1)
end

main()
