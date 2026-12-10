# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/flux_calc_kernel.f90 (GPL-3.0-or-later)

function flux_calc_kernel(x_min, x_max, y_min, y_max, dt, xarea, yarea, xvel0, yvel0, xvel1, yvel1,
        vol_flux_x, vol_flux_y)
    @pragma "omp parallel" begin
        @pragma "omp for" for k in y_min:y_max+1
            @inbounds for j in x_min:x_max+1
                vol_flux_x[j+2, k+2] = 0.25*dt*xarea[j+2, k+2]*(xvel0[j+2, k+2]+xvel0[j+2, k+3]+xvel1[j+2, k+2]+xvel1[j+2, k+3])
                vol_flux_y[j+2, k+2] = 0.25*dt*yarea[j+2, k+2]*(yvel0[j+2, k+2]+yvel0[j+3, k+2]+yvel1[j+2, k+2]+yvel1[j+3, k+2])
            end
        end
    end
end
