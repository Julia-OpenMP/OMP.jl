# Translated to Julia from libgomp/testsuite/libgomp.c/omp-control-tools-1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function main()
    cmd = omp_control_tool_start
    res = omp_control_tool(omp_control_tool_start, 1, C_NULL)
    @test res == omp_control_tool_notool
    @test !(Integer(omp_control_tool_start) != 1 ||
            Integer(omp_control_tool_pause) != 2 ||
            Integer(omp_control_tool_flush) != 3 ||
            Integer(omp_control_tool_end) != 4 ||
            Integer(omp_control_tool_max) != 2147483647 || # INT32_MAX
            Integer(omp_control_tool_notool) != -2 ||
            Integer(omp_control_tool_nocallback) != -1 ||
            Integer(omp_control_tool_success) != 0 ||
            Integer(omp_control_tool_ignored) != 1)
end

main()
