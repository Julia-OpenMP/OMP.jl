# Translated to Julia from libgomp/testsuite/libgomp.c/appendix-a/a.4.1.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

function subdomain(x, istart, ipoints)
    for i in 0:ipoints-1
        x[istart+i+1] = 123.456
    end
end

function sub(x, npoints)
    @pragma "omp parallel default(shared) private(iam, nt, ipoints, istart)" begin
        iam = omp_get_thread_num()
        nt = omp_get_num_threads()
        ipoints = npoints ÷ nt  # size of partition
        istart = iam * ipoints  # starting array index
        if iam == nt - 1        # last thread may do more
            ipoints = npoints - istart
        end
        subdomain(x, istart, ipoints)
    end
end

function main()
    array = Vector{Float32}(undef, 10000)
    sub(array, 10000)
    for i in 0:9999
        @test !(array[i+1] < 123.45 || array[i+1] > 123.46)
    end
    return 0
end

main()
