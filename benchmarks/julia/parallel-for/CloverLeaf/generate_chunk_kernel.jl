# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/generate_chunk_kernel.f90 (GPL-3.0-or-later)

function generate_chunk_kernel(x_min, x_max, y_min, y_max, vertexx, vertexy, cellx, celly, density0,
        energy0, xvel0, yvel0, number_of_states, state_density, state_energy, state_xvel,
        state_yvel, state_xmin, state_xmax, state_ymin, state_ymax, state_radius, state_geometry,
        g_rect, g_circ, g_point)
    local x_cent::Float64, y_cent::Float64
    @pragma "omp parallel shared(x_cent, y_cent)" begin
        @pragma "omp for" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                energy0[j+2, k+2] = state_energy[1]
            end
        end
        @pragma "omp for" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                density0[j+2, k+2] = state_density[1]
            end
        end
        @pragma "omp for" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                xvel0[j+2, k+2] = state_xvel[1]
            end
        end
        @pragma "omp for" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                yvel0[j+2, k+2] = state_yvel[1]
            end
        end
        for state in 2:number_of_states
            x_cent = state_xmin[state]
            y_cent = state_ymin[state]
            @pragma "omp for private(radius, jt, kt)" for k in y_min-2:y_max+2
                @inbounds for j in x_min-2:x_max+2
                    if state_geometry[state] == g_rect
                        if vertexx[j+3] >= state_xmin[state] && vertexx[j+2] < state_xmax[state]
                            if vertexy[k+3] >= state_ymin[state] && vertexy[k+2] < state_ymax[state]
                                energy0[j+2, k+2] = state_energy[state]
                                density0[j+2, k+2] = state_density[state]
                                for kt in k:k+1
                                    for jt in j:j+1
                                        xvel0[jt+2, kt+2] = state_xvel[state]
                                        yvel0[jt+2, kt+2] = state_yvel[state]
                                    end
                                end
                            end
                        end
                    elseif state_geometry[state] == g_circ
                        radius = sqrt((cellx[j+2]-x_cent)*(cellx[j+2]-x_cent)+(celly[k+2]-y_cent)*(celly[k+2]-y_cent))
                        if radius <= state_radius[state]
                            energy0[j+2, k+2] = state_energy[state]
                            density0[j+2, k+2] = state_density[state]
                            for kt in k:k+1
                                for jt in j:j+1
                                    xvel0[jt+2, kt+2] = state_xvel[state]
                                    yvel0[jt+2, kt+2] = state_yvel[state]
                                end
                            end
                        end
                    elseif state_geometry[state] == g_point
                        if vertexx[j+2] == x_cent && vertexy[k+2] == y_cent
                            energy0[j+2, k+2] = state_energy[state]
                            density0[j+2, k+2] = state_density[state]
                            for kt in k:k+1
                                for jt in j:j+1
                                    xvel0[jt+2, kt+2] = state_xvel[state]
                                    yvel0[jt+2, kt+2] = state_yvel[state]
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end
