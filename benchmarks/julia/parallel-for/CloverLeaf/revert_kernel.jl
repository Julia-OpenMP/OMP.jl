# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/revert_kernel.f90 (GPL-3.0-or-later)

function revert_kernel(x_min, x_max, y_min, y_max, density0, density1, energy0, energy1)
    @pragma "omp parallel" begin
        @pragma "omp for" for k in y_min:y_max
            @inbounds for j in x_min:x_max
                density1[j+2, k+2] = density0[j+2, k+2]
                energy1[j+2, k+2] = energy0[j+2, k+2]
            end
        end
    end
end
