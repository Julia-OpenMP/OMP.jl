# Tests of GCC's libgomp

Julia translations of tests of
[`libgomp/testsuite`](https://gcc.gnu.org/git/?p=gcc.git;a=tree;f=libgomp/testsuite;hb=6e5a053f5df8fe3f12f5597a60dc09b5ad5f00f8)
of [GCC](https://gcc.gnu.org) (commit `6e5a053f5df8`), at the same paths, each naming its
original. They are modified versions of the originals: translated from C to Julia and OMP.jl.

As derivative works of GCC, these files are licensed under the GNU General Public License,
version 3 or later ([COPYING3](COPYING3)). This applies to the files of this directory only:
OMP.jl does not depend on them, and its license is unchanged. They are not endorsed by the
GCC project, and come without warranty.

Not ported: the C++ tests (`libgomp.c++`), Fortran, OpenACC, offloading, tests of libgomp
internals (`GOMP_*`), of the effect of environment variables, of the output of the runtime,
and compile-only tests.
