# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/calc_dt_kernel.f90 (GPL-3.0-or-later)

function calc_dt_kernel(x_min, x_max, y_min, y_max, g_small, g_big, dtmin, dtc_safe, dtu_safe,
        dtv_safe, dtdiv_safe, xarea, yarea, cellx, celly, celldx, celldy, volume, density0, energy0,
        pressure, viscosity_a, soundspeed, xvel0, yvel0, dt_min)
    small = 0
    dt_min_val = g_big
    jk_control = Float64(1.1f0)  # default-real literal
    @pragma "omp parallel" begin
        @pragma "omp for private(dsx, dsy, cc, dv1, dv2, div, dtct, dtut, dtvt, dtdivt) reduction(min: dt_min_val)" for k in y_min:y_max
            @inbounds for j in x_min:x_max
                dsx = celldx[j+2]
                dsy = celldy[k+2]
                cc = soundspeed[j+2, k+2]*soundspeed[j+2, k+2]
                cc = cc+2.0*viscosity_a[j+2, k+2]/density0[j+2, k+2]
                cc = max(sqrt(cc), g_small)
                dtct = dtc_safe*min(dsx, dsy)/cc
                div = 0.0
                dv1 = (xvel0[j+2, k+2]+xvel0[j+2, k+3])*xarea[j+2, k+2]
                dv2 = (xvel0[j+3, k+2]+xvel0[j+3, k+3])*xarea[j+3, k+2]
                div = div+dv2-dv1
                dtut = dtu_safe*2.0*volume[j+2, k+2]/max(abs(dv1), abs(dv2), g_small*volume[j+2, k+2])
                dv1 = (yvel0[j+2, k+2]+yvel0[j+3, k+2])*yarea[j+2, k+2]
                dv2 = (yvel0[j+2, k+3]+yvel0[j+3, k+3])*yarea[j+2, k+3]
                div = div+dv2-dv1
                dtvt = dtv_safe*2.0*volume[j+2, k+2]/max(abs(dv1), abs(dv2), g_small*volume[j+2, k+2])
                div = div/(2.0*volume[j+2, k+2])
                if div < -g_small
                    dtdivt = dtdiv_safe*(-1.0/div)
                else
                    dtdivt = g_big
                end
                dt_min_val = min(dt_min_val, dtct, dtut, dtvt, dtdivt)
            end
        end
    end
    dtl_control = trunc(Int, Float64(10.01f0)*(jk_control-trunc(Int, jk_control)))
    jk_control = jk_control-(jk_control-trunc(Int, jk_control))
    jldt = rem(trunc(Int, jk_control), x_max)
    kldt = trunc(Int, 1+(jk_control/x_max))
    xl_pos = cellx[jldt+2]
    yl_pos = celly[kldt+2]
    dt_min_val < dtmin && (small = 1)
    if small != 0
        write_list(stderr, "Timestep information:")
        write_list(stderr, "j, k                 : ", jldt, kldt)
        write_list(stderr, "x, y                 : ", cellx[jldt+2], celly[kldt+2])
        write_list(stderr, "timestep : ", dt_min_val)
        write_list(stderr, "Cell velocities;")
        write_list(stderr, xvel0[jldt+2, kldt+2], yvel0[jldt+2, kldt+2])
        write_list(stderr, xvel0[jldt+3, kldt+2], yvel0[jldt+3, kldt+2])
        write_list(stderr, xvel0[jldt+3, kldt+3], yvel0[jldt+3, kldt+3])
        write_list(stderr, xvel0[jldt+2, kldt+3], yvel0[jldt+2, kldt+3])
        write_list(stderr, "density, energy, pressure, soundspeed ")
        write_list(stderr, density0[jldt+2, kldt+2], energy0[jldt+2, kldt+2], pressure[jldt+2, kldt+2], soundspeed[jldt+2, kldt+2])
    end
    return dt_min_val, dtl_control, xl_pos, yl_pos, jldt, kldt, small
end
