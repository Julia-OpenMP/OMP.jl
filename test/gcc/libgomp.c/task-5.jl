# Translated to Julia from libgomp/testsuite/libgomp.c/task-5.c of GCC.
# SPDX-License-Identifier: GPL-3.0-or-later
using OMP, Test

serr::Int = 0

function main()
    global serr
    local e
    @pragma "omp parallel shared(serr)" begin
        if omp_in_final() != 0
            @pragma "omp atomic write" serr = 1
        end
        @pragma "omp task if(0) shared(serr)" begin
            if omp_in_final() != 0
                @pragma "omp atomic write" serr = 1
            end
            @pragma "omp task if(0) shared(serr)" if omp_in_final() != 0
                @pragma "omp atomic write" serr = 1
            end
        end
        @pragma "omp task final(1) shared(serr)" begin
            if omp_in_final() == 0
                @pragma "omp atomic write" serr = 1
            end
            @pragma "omp taskyield"
            @pragma "omp taskwait"
            @pragma "omp task shared(serr)" if omp_in_final() == 0
                @pragma "omp atomic write" serr = 1
            end
        end
    end
    @pragma "omp atomic read" e = serr
    @test e == 0
end

main()
