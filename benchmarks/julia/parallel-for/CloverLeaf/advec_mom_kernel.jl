# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/advec_mom_kernel.f90 (GPL-3.0-or-later)

function advec_mom_kernel(x_min, x_max, y_min, y_max, vel1, mass_flux_x, vol_flux_x, mass_flux_y,
        vol_flux_y, volume, density1, node_flux, node_mass_post, node_mass_pre, mom_flux, pre_vol,
        post_vol, celldx, celldy, which_vel, sweep_number, direction)
    mom_sweep = direction+2*(sweep_number-1)
    @pragma "omp parallel" begin
        if mom_sweep == 1
            @pragma "omp for" for k in y_min-2:y_max+2
                @inbounds for j in x_min-2:x_max+2
                    post_vol[j+2, k+2] = volume[j+2, k+2]+vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2]
                    pre_vol[j+2, k+2] = post_vol[j+2, k+2]+vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2]
                end
            end
        elseif mom_sweep == 2
            @pragma "omp for" for k in y_min-2:y_max+2
                @inbounds for j in x_min-2:x_max+2
                    post_vol[j+2, k+2] = volume[j+2, k+2]+vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2]
                    pre_vol[j+2, k+2] = post_vol[j+2, k+2]+vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2]
                end
            end
        elseif mom_sweep == 3
            @pragma "omp for" for k in y_min-2:y_max+2
                @inbounds for j in x_min-2:x_max+2
                    post_vol[j+2, k+2] = volume[j+2, k+2]
                    pre_vol[j+2, k+2] = post_vol[j+2, k+2]+vol_flux_y[j+2, k+3]-vol_flux_y[j+2, k+2]
                end
            end
        elseif mom_sweep == 4
            @pragma "omp for" for k in y_min-2:y_max+2
                @inbounds for j in x_min-2:x_max+2
                    post_vol[j+2, k+2] = volume[j+2, k+2]
                    pre_vol[j+2, k+2] = post_vol[j+2, k+2]+vol_flux_x[j+3, k+2]-vol_flux_x[j+2, k+2]
                end
            end
        end
        if direction == 1
            if which_vel == 1
                @pragma "omp for" for k in y_min:y_max+1
                    @inbounds for j in x_min-2:x_max+2
                        node_flux[j+2, k+2] = 0.25*(mass_flux_x[j+2, k+1]+mass_flux_x[j+2, k+2]+mass_flux_x[j+3, k+1]+mass_flux_x[j+3, k+2])
                    end
                end
                @pragma "omp for" for k in y_min:y_max+1
                    @inbounds for j in x_min-1:x_max+2
                        node_mass_post[j+2, k+2] = 0.25*(density1[j+2, k+1]*post_vol[j+2, k+1]+density1[j+2, k+2]*post_vol[j+2, k+2]+density1[j+1, k+1]*post_vol[j+1, k+1]+density1[j+1, k+2]*post_vol[j+1, k+2])
                        node_mass_pre[j+2, k+2] = node_mass_post[j+2, k+2]-node_flux[j+1, k+2]+node_flux[j+2, k+2]
                    end
                end
            end
            @pragma "omp for private(upwind, downwind, donor, dif, sigma, width, limiter, vdiffuw, vdiffdw, auw, adw, wind, advec_vel_s)" for k in y_min:y_max+1
                @inbounds for j in x_min-1:x_max+1
                    if node_flux[j+2, k+2] < 0.0
                        upwind = j+2
                        donor = j+1
                        downwind = j
                        dif = donor
                    else
                        upwind = j-1
                        donor = j
                        downwind = j+1
                        dif = upwind
                    end
                    sigma = abs(node_flux[j+2, k+2])/(node_mass_pre[donor+2, k+2])
                    width = celldx[j+2]
                    vdiffuw = vel1[donor+2, k+2]-vel1[upwind+2, k+2]
                    vdiffdw = vel1[downwind+2, k+2]-vel1[donor+2, k+2]
                    limiter = 0.0
                    if vdiffuw*vdiffdw > 0.0
                        auw = abs(vdiffuw)
                        adw = abs(vdiffdw)
                        wind = 1.0
                        vdiffdw <= 0.0 && (wind = -1.0)
                        limiter = wind*min(width*((2.0-sigma)*adw/width+(1.0+sigma)*auw/celldx[dif+2])/6.0, auw, adw)
                    end
                    advec_vel_s = vel1[donor+2, k+2]+(1.0-sigma)*limiter
                    mom_flux[j+2, k+2] = advec_vel_s*node_flux[j+2, k+2]
                end
            end
            @pragma "omp for" for k in y_min:y_max+1
                @inbounds for j in x_min:x_max+1
                    vel1[j+2, k+2] = (vel1[j+2, k+2]*node_mass_pre[j+2, k+2]+mom_flux[j+1, k+2]-mom_flux[j+2, k+2])/node_mass_post[j+2, k+2]
                end
            end
        elseif direction == 2
            if which_vel == 1
                @pragma "omp for" for k in y_min-2:y_max+2
                    @inbounds for j in x_min:x_max+1
                        node_flux[j+2, k+2] = 0.25*(mass_flux_y[j+1, k+2]+mass_flux_y[j+2, k+2]+mass_flux_y[j+1, k+3]+mass_flux_y[j+2, k+3])
                    end
                end
                @pragma "omp for" for k in y_min-1:y_max+2
                    @inbounds for j in x_min:x_max+1
                        node_mass_post[j+2, k+2] = 0.25*(density1[j+2, k+1]*post_vol[j+2, k+1]+density1[j+2, k+2]*post_vol[j+2, k+2]+density1[j+1, k+1]*post_vol[j+1, k+1]+density1[j+1, k+2]*post_vol[j+1, k+2])
                        node_mass_pre[j+2, k+2] = node_mass_post[j+2, k+2]-node_flux[j+2, k+1]+node_flux[j+2, k+2]
                    end
                end
            end
            @pragma "omp for private(upwind, donor, downwind, dif, sigma, width, limiter, vdiffuw, vdiffdw, auw, adw, wind, advec_vel_s)" for k in y_min-1:y_max+1
                @inbounds for j in x_min:x_max+1
                    if node_flux[j+2, k+2] < 0.0
                        upwind = k+2
                        donor = k+1
                        downwind = k
                        dif = donor
                    else
                        upwind = k-1
                        donor = k
                        downwind = k+1
                        dif = upwind
                    end
                    sigma = abs(node_flux[j+2, k+2])/(node_mass_pre[j+2, donor+2])
                    width = celldy[k+2]
                    vdiffuw = vel1[j+2, donor+2]-vel1[j+2, upwind+2]
                    vdiffdw = vel1[j+2, downwind+2]-vel1[j+2, donor+2]
                    limiter = 0.0
                    if vdiffuw*vdiffdw > 0.0
                        auw = abs(vdiffuw)
                        adw = abs(vdiffdw)
                        wind = 1.0
                        vdiffdw <= 0.0 && (wind = -1.0)
                        limiter = wind*min(width*((2.0-sigma)*adw/width+(1.0+sigma)*auw/celldy[dif+2])/6.0, auw, adw)
                    end
                    advec_vel_s = vel1[j+2, donor+2]+(1.0-sigma)*limiter
                    mom_flux[j+2, k+2] = advec_vel_s*node_flux[j+2, k+2]
                end
            end
            @pragma "omp for" for k in y_min:y_max+1
                @inbounds for j in x_min:x_max+1
                    vel1[j+2, k+2] = (vel1[j+2, k+2]*node_mass_pre[j+2, k+2]+mom_flux[j+2, k+1]-mom_flux[j+2, k+2])/node_mass_post[j+2, k+2]
                end
            end
        end
    end
end
