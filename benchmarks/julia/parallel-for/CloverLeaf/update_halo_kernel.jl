# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/update_halo_kernel.f90 (GPL-3.0-or-later)

function update_halo_kernel(x_min, x_max, y_min, y_max, chunk_neighbours, tile_neighbours, density0,
        energy0, pressure, viscosity, soundspeed, density1, energy1, xvel0, yvel0, xvel1, yvel1,
        vol_flux_x, vol_flux_y, mass_flux_x, mass_flux_y, fields, depth)
    @pragma "omp parallel private(j)" begin
        if fields[FIELD_DENSITY0] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        density0[j+2, 3-k] = density0[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        density0[j+2, y_max+k+2] = density0[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        density0[3-j, k+2] = density0[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        density0[x_max+j+2, k+2] = density0[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        density1[j+2, 3-k] = density1[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        density1[j+2, y_max+k+2] = density1[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        density1[3-j, k+2] = density1[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        density1[x_max+j+2, k+2] = density1[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_ENERGY0] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        energy0[j+2, 3-k] = energy0[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        energy0[j+2, y_max+k+2] = energy0[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        energy0[3-j, k+2] = energy0[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        energy0[x_max+j+2, k+2] = energy0[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_ENERGY1] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        energy1[j+2, 3-k] = energy1[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        energy1[j+2, y_max+k+2] = energy1[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        energy1[3-j, k+2] = energy1[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        energy1[x_max+j+2, k+2] = energy1[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_PRESSURE] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        pressure[j+2, 3-k] = pressure[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        pressure[j+2, y_max+k+2] = pressure[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        pressure[3-j, k+2] = pressure[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        pressure[x_max+j+2, k+2] = pressure[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_VISCOSITY] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        viscosity[j+2, 3-k] = viscosity[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        viscosity[j+2, y_max+k+2] = viscosity[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        viscosity[3-j, k+2] = viscosity[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        viscosity[x_max+j+2, k+2] = viscosity[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_SOUNDSPEED] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        soundspeed[j+2, 3-k] = soundspeed[j+2, 2+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        soundspeed[j+2, y_max+k+2] = soundspeed[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        soundspeed[3-j, k+2] = soundspeed[2+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        soundspeed[x_max+j+2, k+2] = soundspeed[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_XVEL0] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        xvel0[j+2, 3-k] = xvel0[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        xvel0[j+2, y_max+3+k] = xvel0[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        xvel0[3-j, k+2] = -xvel0[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        xvel0[x_max+3+j, k+2] = -xvel0[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_XVEL1] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        xvel1[j+2, 3-k] = xvel1[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        xvel1[j+2, y_max+3+k] = xvel1[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        xvel1[3-j, k+2] = -xvel1[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        xvel1[x_max+3+j, k+2] = -xvel1[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_YVEL0] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        yvel0[j+2, 3-k] = -yvel0[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        yvel0[j+2, y_max+3+k] = -yvel0[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        yvel0[3-j, k+2] = yvel0[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        yvel0[x_max+3+j, k+2] = yvel0[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_YVEL1] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        yvel1[j+2, 3-k] = -yvel1[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        yvel1[j+2, y_max+3+k] = -yvel1[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        yvel1[3-j, k+2] = yvel1[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        yvel1[x_max+3+j, k+2] = yvel1[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_VOL_FLUX_X] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        vol_flux_x[j+2, 3-k] = vol_flux_x[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        vol_flux_x[j+2, y_max+k+2] = vol_flux_x[j+2, y_max-k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        vol_flux_x[3-j, k+2] = -vol_flux_x[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        vol_flux_x[x_max+j+3, k+2] = -vol_flux_x[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_MASS_FLUX_X] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        mass_flux_x[j+2, 3-k] = mass_flux_x[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+1+depth
                    @inbounds for k in 1:depth
                        mass_flux_x[j+2, y_max+k+2] = mass_flux_x[j+2, y_max-k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        mass_flux_x[3-j, k+2] = -mass_flux_x[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+depth
                    @inbounds for j in 1:depth
                        mass_flux_x[x_max+j+3, k+2] = -mass_flux_x[x_max+3-j, k+2]
                    end
                end
            end
        end
        if fields[FIELD_VOL_FLUX_Y] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        vol_flux_y[j+2, 3-k] = -vol_flux_y[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        vol_flux_y[j+2, y_max+k+3] = -vol_flux_y[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        vol_flux_y[3-j, k+2] = vol_flux_y[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        vol_flux_y[x_max+j+2, k+2] = vol_flux_y[x_max-j+2, k+2]
                    end
                end
            end
        end
        if fields[FIELD_MASS_FLUX_Y] == 1
            if (chunk_neighbours[CHUNK_BOTTOM] == EXTERNAL_FACE) && (tile_neighbours[TILE_BOTTOM] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        mass_flux_y[j+2, 3-k] = -mass_flux_y[j+2, 3+k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_TOP] == EXTERNAL_FACE) && (tile_neighbours[TILE_TOP] == EXTERNAL_TILE)
                @pragma "omp for" for j in x_min-depth:x_max+depth
                    @inbounds for k in 1:depth
                        mass_flux_y[j+2, y_max+k+3] = -mass_flux_y[j+2, y_max+3-k]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_LEFT] == EXTERNAL_FACE) && (tile_neighbours[TILE_LEFT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        mass_flux_y[3-j, k+2] = mass_flux_y[3+j, k+2]
                    end
                end
            end
            if (chunk_neighbours[CHUNK_RIGHT] == EXTERNAL_FACE) && (tile_neighbours[TILE_RIGHT] == EXTERNAL_TILE)
                @pragma "omp for" for k in y_min-depth:y_max+1+depth
                    @inbounds for j in 1:depth
                        mass_flux_y[x_max+j+2, k+2] = mass_flux_y[x_max-j+2, k+2]
                    end
                end
            end
        end
    end
end
