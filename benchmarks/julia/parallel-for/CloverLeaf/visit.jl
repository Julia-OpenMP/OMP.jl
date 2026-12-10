# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/visit.f90 (GPL-3.0-or-later)

global visit_first_call::Bool = true

# '(i6)' of n+100000 with its first character replaced by '.'
visit_suffix(n::Int) = "." * fi(n + 100000, 6)[2:end]

function visit()
    global visit_first_call

    kernel_time = 0.0

    name = "clover"

    if parallel.boss
        if visit_first_call
            nblocks = number_of_chunks * tiles_per_chunk
            open("clover.visit", "w") do u
                println(u, "!NBLOCKS ", fi(nblocks, 5))
            end
            visit_first_call = false
        end
    end

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        ideal_gas(tile, false)
    end
    profiler_on && (profiler.ideal_gas += timer() - kernel_time)

    fields = zeros(Int, NUM_FIELDS)
    fields[FIELD_PRESSURE] = 1
    fields[FIELD_XVEL0] = 1
    fields[FIELD_YVEL0] = 1
    update_halo(fields, 1)

    profiler_on && (kernel_time = timer())
    viscosity()
    profiler_on && (profiler.viscosity += timer() - kernel_time)

    if parallel.boss
        open("clover.visit", "a") do u
            for c in 0:parallel.max_task-1
                for tile in 1:tiles_per_chunk
                    filename = name * visit_suffix(c) * visit_suffix(tile) * visit_suffix(step) * ".vtk"
                    println(u, filename)
                end
            end
        end
    end

    profiler_on && (kernel_time = timer())
    for tile in 1:tiles_per_chunk
        if chunk.task == parallel.task
            t = chunk.tiles[tile]
            f = t.field
            nxc = t.t_xmax - t.t_xmin + 1
            nyc = t.t_ymax - t.t_ymin + 1
            nxv = nxc + 1
            nyv = nyc + 1
            filename = name * visit_suffix(parallel.task) * visit_suffix(tile) * visit_suffix(step) * ".vtk"
            open(filename, "w") do u
                println(u, "# vtk DataFile Version 3.0")
                println(u, "vtk output")
                println(u, "ASCII")
                println(u, "DATASET RECTILINEAR_GRID")
                println(u, "DIMENSIONS", fi(nxv, 12), fi(nyv, 12), " 1")
                println(u, "X_COORDINATES ", fi(nxv, 5), " double")
                for j in t.t_xmin:t.t_xmax+1
                    println(u, fe(f.vertexx[j+2], 12, 4))
                end
                println(u, "Y_COORDINATES ", fi(nyv, 5), " double")
                for k in t.t_ymin:t.t_ymax+1
                    println(u, fe(f.vertexy[k+2], 12, 4))
                end
                println(u, "Z_COORDINATES 1 double")
                println(u, "0")
                println(u, "CELL_DATA ", fi(nxc * nyc, 20))
                println(u, "FIELD FieldData 4")
                println(u, "density 1 ", fi(nxc * nyc, 20), " double")
                for k in t.t_ymin:t.t_ymax, j in t.t_xmin:t.t_xmax
                    println(u, fe(f.density0[j+2, k+2], 12, 4))
                end
                println(u, "energy 1 ", fi(nxc * nyc, 20), " double")
                for k in t.t_ymin:t.t_ymax, j in t.t_xmin:t.t_xmax
                    println(u, fe(f.energy0[j+2, k+2], 12, 4))
                end
                println(u, "pressure 1 ", fi(nxc * nyc, 20), " double")
                for k in t.t_ymin:t.t_ymax, j in t.t_xmin:t.t_xmax
                    println(u, fe(f.pressure[j+2, k+2], 12, 4))
                end
                println(u, "viscosity 1 ", fi(nxc * nyc, 20), " double")
                for k in t.t_ymin:t.t_ymax
                    for j in t.t_xmin:t.t_xmax
                        temp_var = 0.0
                        f.viscosity[j+2, k+2] > Float64(0.00000001f0) && (temp_var = f.viscosity[j+2, k+2])
                        println(u, fe(temp_var, 12, 4))
                    end
                end
                println(u, "POINT_DATA ", fi(nxv * nyv, 20))
                println(u, "FIELD FieldData 2")
                println(u, "x_vel 1 ", fi(nxv * nyv, 20), " double")
                for k in t.t_ymin:t.t_ymax+1
                    for j in t.t_xmin:t.t_xmax+1
                        temp_var = 0.0
                        abs(f.xvel0[j+2, k+2]) > Float64(0.00000001f0) && (temp_var = f.xvel0[j+2, k+2])
                        println(u, fe(temp_var, 12, 4))
                    end
                end
                println(u, "y_vel 1 ", fi(nxv * nyv, 20), " double")
                for k in t.t_ymin:t.t_ymax+1
                    for j in t.t_xmin:t.t_xmax+1
                        temp_var = 0.0
                        abs(f.yvel0[j+2, k+2]) > Float64(0.00000001f0) && (temp_var = f.yvel0[j+2, k+2])
                        println(u, fe(temp_var, 12, 4))
                    end
                end
            end
        end
    end
    profiler_on && (profiler.visit += timer() - kernel_time)
end
