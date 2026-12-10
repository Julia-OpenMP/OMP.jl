# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/build_field.f90 (GPL-3.0-or-later)

function build_field()
    for tile in 1:tiles_per_chunk
        t = chunk.tiles[tile]
        t_xmin, t_xmax, t_ymin, t_ymax = t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax

        density0 = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        density1 = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        energy0 = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        energy1 = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        pressure = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        viscosity = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        soundspeed = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)

        xvel0 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        xvel1 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        yvel0 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        yvel1 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)

        vol_flux_x = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+2)
        mass_flux_x = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+2)
        vol_flux_y = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+3)
        mass_flux_y = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+3)

        work_array1 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        work_array2 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        work_array3 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        work_array4 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        work_array5 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        work_array6 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)
        work_array7 = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+3)

        cellx = falloc(t_xmin-2, t_xmax+2)
        celly = falloc(t_ymin-2, t_ymax+2)
        vertexx = falloc(t_xmin-2, t_xmax+3)
        vertexy = falloc(t_ymin-2, t_ymax+3)
        celldx = falloc(t_xmin-2, t_xmax+2)
        celldy = falloc(t_ymin-2, t_ymax+2)
        vertexdx = falloc(t_xmin-2, t_xmax+3)
        vertexdy = falloc(t_ymin-2, t_ymax+3)
        volume = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+2)
        xarea = falloc(t_xmin-2, t_xmax+3, t_ymin-2, t_ymax+2)
        yarea = falloc(t_xmin-2, t_xmax+2, t_ymin-2, t_ymax+3)

        t.field = FieldType(density0, density1, energy0, energy1, pressure, viscosity, soundspeed,
            xvel0, xvel1, yvel0, yvel1, vol_flux_x, mass_flux_x, vol_flux_y, mass_flux_y,
            work_array1, work_array2, work_array3, work_array4, work_array5, work_array6, work_array7,
            cellx, celly, vertexx, vertexy, celldx, celldy, vertexdx, vertexdy, volume, xarea, yarea)

        # Zeroed in parallel: first touch
        @pragma "omp parallel" begin
            @pragma "omp for" for k in t_ymin-2:t_ymax+3
                @inbounds for j in t_xmin-2:t_xmax+3
                    work_array1[j+2, k+2] = 0.0
                    work_array2[j+2, k+2] = 0.0
                    work_array3[j+2, k+2] = 0.0
                    work_array4[j+2, k+2] = 0.0
                    work_array5[j+2, k+2] = 0.0
                    work_array6[j+2, k+2] = 0.0
                    work_array7[j+2, k+2] = 0.0

                    xvel0[j+2, k+2] = 0.0
                    xvel1[j+2, k+2] = 0.0
                    yvel0[j+2, k+2] = 0.0
                    yvel1[j+2, k+2] = 0.0
                end
            end

            @pragma "omp for" for k in t_ymin-2:t_ymax+2
                @inbounds for j in t_xmin-2:t_xmax+2
                    density0[j+2, k+2] = 0.0
                    density1[j+2, k+2] = 0.0
                    energy0[j+2, k+2] = 0.0
                    energy1[j+2, k+2] = 0.0
                    pressure[j+2, k+2] = 0.0
                    viscosity[j+2, k+2] = 0.0
                    soundspeed[j+2, k+2] = 0.0
                    volume[j+2, k+2] = 0.0
                end
            end

            @pragma "omp for" for k in t_ymin-2:t_ymax+2
                @inbounds for j in t_xmin-2:t_xmax+3
                    vol_flux_x[j+2, k+2] = 0.0
                    mass_flux_x[j+2, k+2] = 0.0
                    xarea[j+2, k+2] = 0.0
                end
            end

            @pragma "omp for" for k in t_ymin-2:t_ymax+3
                @inbounds for j in t_xmin-2:t_xmax+2
                    vol_flux_y[j+2, k+2] = 0.0
                    mass_flux_y[j+2, k+2] = 0.0
                    yarea[j+2, k+2] = 0.0
                end
            end

            @pragma "omp for" for j in t_xmin-2:t_xmax+2
                @inbounds cellx[j+2] = 0.0
                @inbounds celldx[j+2] = 0.0
            end

            @pragma "omp for" for k in t_ymin-2:t_ymax+2
                @inbounds celly[k+2] = 0.0
                @inbounds celldy[k+2] = 0.0
            end

            @pragma "omp for" for j in t_xmin-2:t_xmax+3
                @inbounds vertexx[j+2] = 0.0
                @inbounds vertexdx[j+2] = 0.0
            end

            @pragma "omp for" for k in t_ymin-2:t_ymax+3
                @inbounds vertexy[k+2] = 0.0
                @inbounds vertexdy[k+2] = 0.0
            end
        end
    end
end
