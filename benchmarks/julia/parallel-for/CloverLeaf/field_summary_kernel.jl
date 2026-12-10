# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/field_summary_kernel.f90 (GPL-3.0-or-later)

function field_summary_kernel(x_min, x_max, y_min, y_max, volume, density0, energy0, pressure,
        xvel0, yvel0)
    vol = 0.0
    mass = 0.0
    ie = 0.0
    ke = 0.0
    press = 0.0
    @pragma "omp parallel" begin
        @pragma "omp for private(vsqrd, cell_vol, cell_mass) reduction(+: vol, mass, press, ie, ke)" for k in y_min:y_max
            @inbounds for j in x_min:x_max
                vsqrd = 0.0
                for kv in k:k+1
                    for jv in j:j+1
                        vsqrd = vsqrd+0.25*(xvel0[jv+2, kv+2]^2+yvel0[jv+2, kv+2]^2)
                    end
                end
                cell_vol = volume[j+2, k+2]
                cell_mass = cell_vol*density0[j+2, k+2]
                vol = vol+cell_vol
                mass = mass+cell_mass
                ie = ie+cell_mass*energy0[j+2, k+2]
                ke = ke+cell_mass*0.5*vsqrd
                press = press+cell_vol*pressure[j+2, k+2]
            end
        end
    end
    return vol, mass, ie, ke, press
end
