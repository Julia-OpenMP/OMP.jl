# Translated to Julia from openmp/runtime/test/tasking/bug_serial_taskgroup.c of the LLVM Project.
# SPDX-License-Identifier: Apache-2.0 WITH LLVM-exception
#
# GCC failed this test because __kmp_get_gtid() instead of __kmp_entry_gtid()
# was called in xexpand(KMP_API_NAME_GOMP_TASKGROUP_START)(void).
# __kmp_entry_gtid() will initialize the runtime if not yet done which does not
# happen with __kmp_get_gtid().
using OMP, Test

function main()
    @pragma "omp taskgroup" begin end

    return 0
end

@test main() == 0
