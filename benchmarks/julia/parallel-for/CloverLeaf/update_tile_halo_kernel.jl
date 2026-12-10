# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/update_tile_halo_kernel.f90 (GPL-3.0-or-later)

function update_tile_halo_l_kernel(x_min, x_max, y_min, y_max, density0, energy0, pressure,
        viscosity, soundspeed, density1, energy1, xvel0, yvel0, xvel1, yvel1, vol_flux_x,
        vol_flux_y, mass_flux_x, mass_flux_y, left_xmin, left_xmax, left_ymin, left_ymax,
        left_density0, left_energy0, left_pressure, left_viscosity, left_soundspeed, left_density1,
        left_energy1, left_xvel0, left_yvel0, left_xvel1, left_yvel1, left_vol_flux_x,
        left_vol_flux_y, left_mass_flux_x, left_mass_flux_y, fields, depth)
    @pragma "omp parallel private(j)" begin
        if fields[FIELD_DENSITY0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    density0[x_min-j+2, k+2] = left_density0[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    density1[x_min-j+2, k+2] = left_density1[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_ENERGY0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    energy0[x_min-j+2, k+2] = left_energy0[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    energy1[x_min-j+2, k+2] = left_energy1[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_PRESSURE] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    pressure[x_min-j+2, k+2] = left_pressure[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_VISCOSITY] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    viscosity[x_min-j+2, k+2] = left_viscosity[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_SOUNDSPEED] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    soundspeed[x_min-j+2, k+2] = left_soundspeed[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_XVEL0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    xvel0[x_min-j+2, k+2] = left_xvel0[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_XVEL1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    xvel1[x_min-j+2, k+2] = left_xvel1[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_YVEL0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    yvel0[x_min-j+2, k+2] = left_yvel0[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_YVEL1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    yvel1[x_min-j+2, k+2] = left_yvel1[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_X] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    vol_flux_x[x_min-j+2, k+2] = left_vol_flux_x[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_X] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    mass_flux_x[x_min-j+2, k+2] = left_mass_flux_x[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_Y] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    vol_flux_y[x_min-j+2, k+2] = left_vol_flux_y[left_xmax+3-j, k+2]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_Y] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    mass_flux_y[x_min-j+2, k+2] = left_mass_flux_y[left_xmax+3-j, k+2]
                end
            end
        end
    end
end

function update_tile_halo_r_kernel(x_min, x_max, y_min, y_max, density0, energy0, pressure,
        viscosity, soundspeed, density1, energy1, xvel0, yvel0, xvel1, yvel1, vol_flux_x,
        vol_flux_y, mass_flux_x, mass_flux_y, right_xmin, right_xmax, right_ymin, right_ymax,
        right_density0, right_energy0, right_pressure, right_viscosity, right_soundspeed,
        right_density1, right_energy1, right_xvel0, right_yvel0, right_xvel1, right_yvel1,
        right_vol_flux_x, right_vol_flux_y, right_mass_flux_x, right_mass_flux_y, fields, depth)
    @pragma "omp parallel private(j)" begin
        if fields[FIELD_DENSITY0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    density0[x_max+j+2, k+2] = right_density0[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    density1[x_max+j+2, k+2] = right_density1[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_ENERGY0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    energy0[x_max+j+2, k+2] = right_energy0[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    energy1[x_max+j+2, k+2] = right_energy1[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_PRESSURE] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    pressure[x_max+j+2, k+2] = right_pressure[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_VISCOSITY] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    viscosity[x_max+j+2, k+2] = right_viscosity[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_SOUNDSPEED] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    soundspeed[x_max+j+2, k+2] = right_soundspeed[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_XVEL0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    xvel0[x_max+3+j, k+2] = right_xvel0[right_xmin+2+j, k+2]
                end
            end
        end
        if fields[FIELD_XVEL1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    xvel1[x_max+3+j, k+2] = right_xvel1[right_xmin+2+j, k+2]
                end
            end
        end
        if fields[FIELD_YVEL0] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    yvel0[x_max+3+j, k+2] = right_yvel0[right_xmin+2+j, k+2]
                end
            end
        end
        if fields[FIELD_YVEL1] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    yvel1[x_max+3+j, k+2] = right_yvel1[right_xmin+2+j, k+2]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_X] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    vol_flux_x[x_max+3+j, k+2] = right_vol_flux_x[right_xmin+2+j, k+2]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_X] == 1
            @pragma "omp for" for k in y_min-depth:y_max+depth
                @inbounds for j in 1:depth
                    mass_flux_x[x_max+3+j, k+2] = right_mass_flux_x[right_xmin+2+j, k+2]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_Y] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    vol_flux_y[x_max+j+2, k+2] = right_vol_flux_y[right_xmin+1+j, k+2]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_Y] == 1
            @pragma "omp for" for k in y_min-depth:y_max+1+depth
                @inbounds for j in 1:depth
                    mass_flux_y[x_max+j+2, k+2] = right_mass_flux_y[right_xmin+1+j, k+2]
                end
            end
        end
    end
end

function update_tile_halo_t_kernel(x_min, x_max, y_min, y_max, density0, energy0, pressure,
        viscosity, soundspeed, density1, energy1, xvel0, yvel0, xvel1, yvel1, vol_flux_x,
        vol_flux_y, mass_flux_x, mass_flux_y, top_xmin, top_xmax, top_ymin, top_ymax, top_density0,
        top_energy0, top_pressure, top_viscosity, top_soundspeed, top_density1, top_energy1,
        top_xvel0, top_yvel0, top_xvel1, top_yvel1, top_vol_flux_x, top_vol_flux_y, top_mass_flux_x,
        top_mass_flux_y, fields, depth)
    @pragma "omp parallel private(j)" begin
        if fields[FIELD_DENSITY0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    density0[j+2, y_max+k+2] = top_density0[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    density1[j+2, y_max+k+2] = top_density1[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_ENERGY0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    energy0[j+2, y_max+k+2] = top_energy0[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    energy1[j+2, y_max+k+2] = top_energy1[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_PRESSURE] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    pressure[j+2, y_max+k+2] = top_pressure[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_VISCOSITY] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    viscosity[j+2, y_max+k+2] = top_viscosity[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_SOUNDSPEED] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    soundspeed[j+2, y_max+k+2] = top_soundspeed[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_XVEL0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    xvel0[j+2, y_max+3+k] = top_xvel0[j+2, top_ymin+2+k]
                end
            end
        end
        if fields[FIELD_XVEL1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    xvel1[j+2, y_max+3+k] = top_xvel1[j+2, top_ymin+2+k]
                end
            end
        end
        if fields[FIELD_YVEL0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    yvel0[j+2, y_max+3+k] = top_yvel0[j+2, top_ymin+2+k]
                end
            end
        end
        if fields[FIELD_YVEL1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    yvel1[j+2, y_max+3+k] = top_yvel1[j+2, top_ymin+2+k]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_X] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    vol_flux_x[j+2, y_max+k+2] = top_vol_flux_x[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_X] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    mass_flux_x[j+2, y_max+k+2] = top_mass_flux_x[j+2, top_ymin+1+k]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_Y] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    vol_flux_y[j+2, y_max+3+k] = top_vol_flux_y[j+2, top_ymin+2+k]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_Y] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    mass_flux_y[j+2, y_max+3+k] = top_mass_flux_y[j+2, top_ymin+2+k]
                end
            end
        end
    end
end

function update_tile_halo_b_kernel(x_min, x_max, y_min, y_max, density0, energy0, pressure,
        viscosity, soundspeed, density1, energy1, xvel0, yvel0, xvel1, yvel1, vol_flux_x,
        vol_flux_y, mass_flux_x, mass_flux_y, bottom_xmin, bottom_xmax, bottom_ymin, bottom_ymax,
        bottom_density0, bottom_energy0, bottom_pressure, bottom_viscosity, bottom_soundspeed,
        bottom_density1, bottom_energy1, bottom_xvel0, bottom_yvel0, bottom_xvel1, bottom_yvel1,
        bottom_vol_flux_x, bottom_vol_flux_y, bottom_mass_flux_x, bottom_mass_flux_y, fields, depth)
    @pragma "omp parallel private(j)" begin
        if fields[FIELD_DENSITY0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    density0[j+2, y_min-k+2] = bottom_density0[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    density1[j+2, y_min-k+2] = bottom_density1[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_ENERGY0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    energy0[j+2, y_min-k+2] = bottom_energy0[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_DENSITY1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    energy1[j+2, y_min-k+2] = bottom_energy1[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_PRESSURE] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    pressure[j+2, y_min-k+2] = bottom_pressure[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_VISCOSITY] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    viscosity[j+2, y_min-k+2] = bottom_viscosity[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_SOUNDSPEED] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    soundspeed[j+2, y_min-k+2] = bottom_soundspeed[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_XVEL0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    xvel0[j+2, y_min-k+2] = bottom_xvel0[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_XVEL1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    xvel1[j+2, y_min-k+2] = bottom_xvel1[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_YVEL0] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    yvel0[j+2, y_min-k+2] = bottom_yvel0[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_YVEL1] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    yvel1[j+2, y_min-k+2] = bottom_yvel1[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_X] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    vol_flux_x[j+2, y_min-k+2] = bottom_vol_flux_x[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_X] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+1+depth
                    mass_flux_x[j+2, y_min-k+2] = bottom_mass_flux_x[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_VOL_FLUX_Y] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    vol_flux_y[j+2, y_min-k+2] = bottom_vol_flux_y[j+2, bottom_ymax+3-k]
                end
            end
        end
        if fields[FIELD_MASS_FLUX_Y] == 1
            @pragma "omp for" for k in 1:depth
                @inbounds for j in x_min-depth:x_max+depth
                    mass_flux_y[j+2, y_min-k+2] = bottom_mass_flux_y[j+2, bottom_ymax+3-k]
                end
            end
        end
    end
end
