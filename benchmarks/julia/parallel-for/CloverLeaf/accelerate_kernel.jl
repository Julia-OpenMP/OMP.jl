# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/accelerate_kernel.f90 (GPL-3.0-or-later)

function accelerate_kernel(x_min, x_max, y_min, y_max, dt, xarea, yarea, volume, density0, pressure,
        viscosity, xvel0, yvel0, xvel1, yvel1)
    halfdt = 0.5*dt
    @pragma "omp parallel" begin
        @pragma "omp for private(j, k, stepbymass_s)" for k in y_min:y_max+1
            @inbounds for j in x_min:x_max+1
                stepbymass_s = halfdt/((density0[j+1, k+1]*volume[j+1, k+1]+density0[j+2, k+1]*volume[j+2, k+1]+density0[j+2, k+2]*volume[j+2, k+2]+density0[j+1, k+2]*volume[j+1, k+2])*0.25)
                xvel1[j+2, k+2] = xvel0[j+2, k+2]-stepbymass_s*(xarea[j+2, k+2]*(pressure[j+2, k+2]-pressure[j+1, k+2])+xarea[j+2, k+1]*(pressure[j+2, k+1]-pressure[j+1, k+1]))
                yvel1[j+2, k+2] = yvel0[j+2, k+2]-stepbymass_s*(yarea[j+2, k+2]*(pressure[j+2, k+2]-pressure[j+2, k+1])+yarea[j+1, k+2]*(pressure[j+1, k+2]-pressure[j+1, k+1]))
                xvel1[j+2, k+2] = xvel1[j+2, k+2]-stepbymass_s*(xarea[j+2, k+2]*(viscosity[j+2, k+2]-viscosity[j+1, k+2])+xarea[j+2, k+1]*(viscosity[j+2, k+1]-viscosity[j+1, k+1]))
                yvel1[j+2, k+2] = yvel1[j+2, k+2]-stepbymass_s*(yarea[j+2, k+2]*(viscosity[j+2, k+2]-viscosity[j+2, k+1])+yarea[j+1, k+2]*(viscosity[j+1, k+2]-viscosity[j+1, k+1]))
            end
        end
    end
end
