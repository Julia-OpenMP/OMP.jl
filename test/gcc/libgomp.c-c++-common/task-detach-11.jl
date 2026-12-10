# Translated to Julia from libgomp/testsuite/libgomp.c-c++-common/task-detach-11.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Test the detach clause when the task is undeferred.
using OMP, Test

function main()
    local event::omp_event_handle_t

    @pragma "omp task detach(event)" omp_fulfill_event(event)
end

main()
