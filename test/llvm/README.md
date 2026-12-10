# Tests of the LLVM OpenMP runtime

Julia translations of tests of
[`openmp/runtime/test`](https://github.com/llvm/llvm-project/tree/feadaec9c007e10fcc3f7d989116acee6483983c/openmp/runtime/test)
of the [LLVM Project](https://github.com/llvm/llvm-project) (commit `feadaec9c007`), at the
same paths, each naming its original. They are modified versions of the originals: translated
from C, C++ and Fortran to Julia and OMP.jl.

These files remain under the license of the LLVM Project, the Apache License v2.0 with LLVM
Exceptions ([LICENSE.TXT](LICENSE.TXT)), not under the license of OMP.jl. They are not
endorsed by the LLVM Project, and come without warranty.

Not ported: tests of libomp internals (`__kmpc_*`, `kmp_*`, `KMP_*`/`LIBOMP_*` variables),
of OMPT, of the effect of environment variables, of the output of the runtime, and of C++
iterators.
