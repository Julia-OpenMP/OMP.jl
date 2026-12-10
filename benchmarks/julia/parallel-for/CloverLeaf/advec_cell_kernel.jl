# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/advec_cell_kernel.f90 (GPL-3.0-or-later)

function advec_cell_kernel(x_min, x_max, y_min, y_max, dir, sweep_number, vertexdx, vertexdy,
        volume, density1, energy1, mass_flux_x, vol_flux_x, mass_flux_y, vol_flux_y, pre_vol,
        post_vol, pre_mass, post_mass, advec_vol, post_ener, ener_flux)
    one_by_six = 1.0/6.0
    @pragma "omp parallel" begin
        if dir == g_xdir
            if sweep_number == 1
                @pragma "omp for" for k in y_min-2:y_max+2
                    @inbounds for j in x_min-2:x_max+2
                        pre_vol[j+2, k+2] = volume[j+2, k+2]+(vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2]+vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2])
                        post_vol[j+2, k+2] = pre_vol[j+2, k+2]-(vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2])
                    end
                end
            else
                @pragma "omp for" for k in y_min-2:y_max+2
                    @inbounds for j in x_min-2:x_max+2
                        pre_vol[j+2, k+2] = volume[j+2, k+2]+vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2]
                        post_vol[j+2, k+2] = volume[j+2, k+2]
                    end
                end
            end
            @pragma "omp for private(upwind, donor, downwind, dif, sigmat, sigma3, sigma4, sigmav, sigma, sigmam, diffuw, diffdw, limiter, wind)" for k in y_min:y_max
                @inbounds for j in x_min:x_max+2
                    if vol_flux_x[j+2, k+2] > 0.0
                        upwind = j-2
                        donor = j-1
                        downwind = j
                        dif = donor
                    else
                        upwind = min(j+1, x_max+2)
                        donor = j
                        downwind = j-1
                        dif = upwind
                    end
                    sigmat = abs(vol_flux_x[j+2, k+2])/pre_vol[donor+2, k+2]
                    sigma3 = (1.0+sigmat)*(vertexdx[j+2]/vertexdx[dif+2])
                    sigma4 = 2.0-sigmat
                    sigma = sigmat
                    sigmav = sigmat
                    diffuw = density1[donor+2, k+2]-density1[upwind+2, k+2]
                    diffdw = density1[downwind+2, k+2]-density1[donor+2, k+2]
                    wind = 1.0
                    diffdw <= 0.0 && (wind = -1.0)
                    if diffuw*diffdw > 0.0
                        limiter = (1.0-sigmav)*wind*min(abs(diffuw), abs(diffdw), one_by_six*(sigma3*abs(diffuw)+sigma4*abs(diffdw)))
                    else
                        limiter = 0.0
                    end
                    mass_flux_x[j+2, k+2] = vol_flux_x[j+2, k+2]*(density1[donor+2, k+2]+limiter)
                    sigmam = abs(mass_flux_x[j+2, k+2])/(density1[donor+2, k+2]*pre_vol[donor+2, k+2])
                    diffuw = energy1[donor+2, k+2]-energy1[upwind+2, k+2]
                    diffdw = energy1[downwind+2, k+2]-energy1[donor+2, k+2]
                    wind = 1.0
                    diffdw <= 0.0 && (wind = -1.0)
                    if diffuw*diffdw > 0.0
                        limiter = (1.0-sigmam)*wind*min(abs(diffuw), abs(diffdw), one_by_six*(sigma3*abs(diffuw)+sigma4*abs(diffdw)))
                    else
                        limiter = 0.0
                    end
                    ener_flux[j+2, k+2] = mass_flux_x[j+2, k+2]*(energy1[donor+2, k+2]+limiter)
                end
            end
            @pragma "omp for private(pre_mass_s, post_mass_s, post_ener_s, advec_vol_s)" for k in y_min:y_max
                @inbounds for j in x_min:x_max
                    pre_mass_s = density1[j+2, k+2]*pre_vol[j+2, k+2]
                    post_mass_s = pre_mass_s+mass_flux_x[j+2, k+2]-mass_flux_x[j+3, k+2]
                    post_ener_s = (energy1[j+2, k+2]*pre_mass_s+ener_flux[j+2, k+2]-ener_flux[j+3, k+2])/post_mass_s
                    advec_vol_s = pre_vol[j+2, k+2]+vol_flux_x[j+2, k+2]-vol_flux_x[j+3, k+2]
                    density1[j+2, k+2] = post_mass_s/advec_vol_s
                    energy1[j+2, k+2] = post_ener_s
                end
            end
        elseif dir == g_ydir
            if sweep_number == 1
                @pragma "omp for" for k in y_min-2:y_max+2
                    @inbounds for j in x_min-2:x_max+2
                        pre_vol[j+2, k+2] = volume[j+2, k+2]+(vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2]+vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2])
                        post_vol[j+2, k+2] = pre_vol[j+2, k+2]-(vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2])
                    end
                end
            else
                @pragma "omp for" for k in y_min-2:y_max+2
                    @inbounds for j in x_min-2:x_max+2
                        pre_vol[j+2, k+2] = volume[j+2, k+2]+vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2]
                        post_vol[j+2, k+2] = volume[j+2, k+2]
                    end
                end
            end
            @pragma "omp for private(upwind, donor, downwind, dif, sigmat, sigma3, sigma4, sigmav, sigma, sigmam, diffuw, diffdw, limiter, wind)" for k in y_min:y_max+2
                @inbounds for j in x_min:x_max
                    if vol_flux_y[j+2, k+2] > 0.0
                        upwind = k-2
                        donor = k-1
                        downwind = k
                        dif = donor
                    else
                        upwind = min(k+1, y_max+2)
                        donor = k
                        downwind = k-1
                        dif = upwind
                    end
                    sigmat = abs(vol_flux_y[j+2, k+2])/pre_vol[j+2, donor+2]
                    sigma3 = (1.0+sigmat)*(vertexdy[k+2]/vertexdy[dif+2])
                    sigma4 = 2.0-sigmat
                    sigma = sigmat
                    sigmav = sigmat
                    diffuw = density1[j+2, donor+2]-density1[j+2, upwind+2]
                    diffdw = density1[j+2, downwind+2]-density1[j+2, donor+2]
                    wind = 1.0
                    diffdw <= 0.0 && (wind = -1.0)
                    if diffuw*diffdw > 0.0
                        limiter = (1.0-sigmav)*wind*min(abs(diffuw), abs(diffdw), one_by_six*(sigma3*abs(diffuw)+sigma4*abs(diffdw)))
                    else
                        limiter = 0.0
                    end
                    mass_flux_y[j+2, k+2] = vol_flux_y[j+2, k+2]*(density1[j+2, donor+2]+limiter)
                    sigmam = abs(mass_flux_y[j+2, k+2])/(density1[j+2, donor+2]*pre_vol[j+2, donor+2])
                    diffuw = energy1[j+2, donor+2]-energy1[j+2, upwind+2]
                    diffdw = energy1[j+2, downwind+2]-energy1[j+2, donor+2]
                    wind = 1.0
                    diffdw <= 0.0 && (wind = -1.0)
                    if diffuw*diffdw > 0.0
                        limiter = (1.0-sigmam)*wind*min(abs(diffuw), abs(diffdw), one_by_six*(sigma3*abs(diffuw)+sigma4*abs(diffdw)))
                    else
                        limiter = 0.0
                    end
                    ener_flux[j+2, k+2] = mass_flux_y[j+2, k+2]*(energy1[j+2, donor+2]+limiter)
                end
            end
            @pragma "omp for private(pre_mass_s, post_mass_s, post_ener_s, advec_vol_s)" for k in y_min:y_max
                @inbounds for j in x_min:x_max
                    pre_mass_s = density1[j+2, k+2]*pre_vol[j+2, k+2]
                    post_mass_s = pre_mass_s+mass_flux_y[j+2, k+2]-mass_flux_y[j+2, k+3]
                    post_ener_s = (energy1[j+2, k+2]*pre_mass_s+ener_flux[j+2, k+2]-ener_flux[j+2, k+3])/post_mass_s
                    advec_vol_s = pre_vol[j+2, k+2]+vol_flux_y[j+2, k+2]-vol_flux_y[j+2, k+3]
                    density1[j+2, k+2] = post_mass_s/advec_vol_s
                    energy1[j+2, k+2] = post_ener_s
                end
            end
        end
    end
end
