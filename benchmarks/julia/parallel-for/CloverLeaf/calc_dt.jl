# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/calc_dt.f90 (GPL-3.0-or-later)

function calc_dt(tile::Int)
    local_dt = g_big
    local_control = ""
    xl_pos = yl_pos = 0.0
    jldt = kldt = l_control = 0

    small = 0

    if use_fortran_kernels
        t = chunk.tiles[tile]
        f = t.field
        local_dt, l_control, xl_pos, yl_pos, jldt, kldt, small = calc_dt_kernel(
            t.t_xmin, t.t_xmax, t.t_ymin, t.t_ymax, g_small, g_big, dtmin,
            dtc_safe, dtu_safe, dtv_safe, dtdiv_safe,
            f.xarea, f.yarea, f.cellx, f.celly, f.celldx, f.celldy, f.volume,
            f.density0, f.energy0, f.pressure, f.viscosity, f.soundspeed, f.xvel0, f.yvel0,
            f.work_array1)
    end

    l_control == 1 && (local_control = "sound")
    l_control == 2 && (local_control = "xvel")
    l_control == 3 && (local_control = "yvel")
    l_control == 4 && (local_control = "div")

    return local_dt, rpad(local_control, 8), xl_pos, yl_pos, jldt, kldt  # CHARACTER(LEN=8)
end
