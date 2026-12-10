# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/reset_field_kernel.f90 (GPL-3.0-or-later)

function reset_field_kernel(x_min, x_max, y_min, y_max, density0, density1, energy0, energy1, xvel0,
        xvel1, yvel0, yvel1)
    @pragma "omp parallel" begin
        @pragma "omp for" for k in y_min:y_max
            @inbounds for j in x_min:x_max
                density0[j+2, k+2] = density1[j+2, k+2]
                energy0[j+2, k+2] = energy1[j+2, k+2]
            end
        end
        @pragma "omp for" for k in y_min:y_max+1
            @inbounds for j in x_min:x_max+1
                xvel0[j+2, k+2] = xvel1[j+2, k+2]
                yvel0[j+2, k+2] = yvel1[j+2, k+2]
            end
        end
    end
end
