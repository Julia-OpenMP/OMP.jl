# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/ideal_gas_kernel.f90 (GPL-3.0-or-later)

function ideal_gas_kernel(x_min, x_max, y_min, y_max, density, energy, pressure, soundspeed)
    @pragma "omp parallel" begin
        @pragma "omp for private(v, pressurebyenergy, pressurebyvolume, sound_speed_squared)" for k in y_min:y_max
            @inbounds for j in x_min:x_max
                v = 1.0/density[j+2, k+2]
                pressure[j+2, k+2] = (1.4-1.0)*density[j+2, k+2]*energy[j+2, k+2]
                pressurebyenergy = (1.4-1.0)*density[j+2, k+2]
                pressurebyvolume = -density[j+2, k+2]*pressure[j+2, k+2]
                sound_speed_squared = v*v*(pressure[j+2, k+2]*pressurebyenergy-pressurebyvolume)
                soundspeed[j+2, k+2] = sqrt(sound_speed_squared)
            end
        end
    end
end
