# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/PdV_kernel.f90 (GPL-3.0-or-later)

function PdV_kernel(predict, x_min, x_max, y_min, y_max, dt, xarea, yarea, volume, density0,
        density1, energy0, energy1, pressure, viscosity, xvel0, xvel1, yvel0, yvel1, volume_change)
    @pragma "omp parallel" begin
        if predict
            @pragma "omp for private(right_flux, left_flux, top_flux, bottom_flux, total_flux, min_cell_volume, energy_change, recip_volume, volume_change_s)" for k in y_min:y_max
                @inbounds for j in x_min:x_max
                    left_flux = (xarea[j+2, k+2]*(xvel0[j+2, k+2]+xvel0[j+2, k+3]+xvel0[j+2, k+2]+xvel0[j+2, k+3]))*0.25*dt*0.5
                    right_flux = (xarea[j+3, k+2]*(xvel0[j+3, k+2]+xvel0[j+3, k+3]+xvel0[j+3, k+2]+xvel0[j+3, k+3]))*0.25*dt*0.5
                    bottom_flux = (yarea[j+2, k+2]*(yvel0[j+2, k+2]+yvel0[j+3, k+2]+yvel0[j+2, k+2]+yvel0[j+3, k+2]))*0.25*dt*0.5
                    top_flux = (yarea[j+2, k+3]*(yvel0[j+2, k+3]+yvel0[j+3, k+3]+yvel0[j+2, k+3]+yvel0[j+3, k+3]))*0.25*dt*0.5
                    total_flux = right_flux-left_flux+top_flux-bottom_flux
                    volume_change_s = volume[j+2, k+2]/(volume[j+2, k+2]+total_flux)
                    min_cell_volume = min(volume[j+2, k+2]+right_flux-left_flux+top_flux-bottom_flux, volume[j+2, k+2]+right_flux-left_flux, volume[j+2, k+2]+top_flux-bottom_flux)
                    recip_volume = 1.0/volume[j+2, k+2]
                    energy_change = (pressure[j+2, k+2]/density0[j+2, k+2]+viscosity[j+2, k+2]/density0[j+2, k+2])*total_flux*recip_volume
                    energy1[j+2, k+2] = energy0[j+2, k+2]-energy_change
                    density1[j+2, k+2] = density0[j+2, k+2]*volume_change_s
                end
            end
        else
            @pragma "omp for private(right_flux, left_flux, top_flux, bottom_flux, total_flux, min_cell_volume, energy_change, recip_volume, volume_change_s)" for k in y_min:y_max
                @inbounds for j in x_min:x_max
                    left_flux = (xarea[j+2, k+2]*(xvel0[j+2, k+2]+xvel0[j+2, k+3]+xvel1[j+2, k+2]+xvel1[j+2, k+3]))*0.25*dt
                    right_flux = (xarea[j+3, k+2]*(xvel0[j+3, k+2]+xvel0[j+3, k+3]+xvel1[j+3, k+2]+xvel1[j+3, k+3]))*0.25*dt
                    bottom_flux = (yarea[j+2, k+2]*(yvel0[j+2, k+2]+yvel0[j+3, k+2]+yvel1[j+2, k+2]+yvel1[j+3, k+2]))*0.25*dt
                    top_flux = (yarea[j+2, k+3]*(yvel0[j+2, k+3]+yvel0[j+3, k+3]+yvel1[j+2, k+3]+yvel1[j+3, k+3]))*0.25*dt
                    total_flux = right_flux-left_flux+top_flux-bottom_flux
                    volume_change_s = volume[j+2, k+2]/(volume[j+2, k+2]+total_flux)
                    min_cell_volume = min(volume[j+2, k+2]+right_flux-left_flux+top_flux-bottom_flux, volume[j+2, k+2]+right_flux-left_flux, volume[j+2, k+2]+top_flux-bottom_flux)
                    recip_volume = 1.0/volume[j+2, k+2]
                    energy_change = (pressure[j+2, k+2]/density0[j+2, k+2]+viscosity[j+2, k+2]/density0[j+2, k+2])*total_flux*recip_volume
                    energy1[j+2, k+2] = energy0[j+2, k+2]-energy_change
                    density1[j+2, k+2] = density0[j+2, k+2]*volume_change_s
                end
            end
        end
    end
end
