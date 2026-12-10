# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/viscosity_kernel.f90 (GPL-3.0-or-later)

function viscosity_kernel(x_min, x_max, y_min, y_max, celldx, celldy, density0, pressure, viscosity,
        xvel0, yvel0)
    @pragma "omp parallel" begin
        @pragma "omp for private(ugrad, vgrad, div, strain2, pgradx, pgrady, pgradx2, pgrady2, limiter, pgrad, xgrad, ygrad, grad, grad2, dirx, diry)" for k in y_min:y_max
            @inbounds for j in x_min:x_max
                ugrad = (xvel0[j+3, k+2]+xvel0[j+3, k+3])-(xvel0[j+2, k+2]+xvel0[j+2, k+3])
                vgrad = (yvel0[j+2, k+3]+yvel0[j+3, k+3])-(yvel0[j+2, k+2]+yvel0[j+3, k+2])
                div = (celldx[j+2]*(ugrad)+celldy[k+2]*(vgrad))
                strain2 = 0.5*(xvel0[j+2, k+3] + xvel0[j+3, k+3]-xvel0[j+2, k+2]-xvel0[j+3, k+2])/celldy[k+2] + 0.5*(yvel0[j+3, k+2] + yvel0[j+3, k+3]-yvel0[j+2, k+2]-yvel0[j+2, k+3])/celldx[j+2]
                pgradx = (pressure[j+3, k+2]-pressure[j+1, k+2])/(celldx[j+2]+celldx[j+3])
                pgrady = (pressure[j+2, k+3]-pressure[j+2, k+1])/(celldy[k+2]+celldy[k+3])
                pgradx2 = pgradx*pgradx
                pgrady2 = pgrady*pgrady
                limiter = ((0.5*(ugrad)/celldx[j+2])*pgradx2+(0.5*(vgrad)/celldy[k+2])*pgrady2+strain2*pgradx*pgrady)/max(pgradx2+pgrady2, 1.0e-16)
                if (limiter > 0.0) || (div >= 0.0)
                    viscosity[j+2, k+2] = 0.0
                else
                    dirx = 1.0
                    pgradx < 0.0 && (dirx = -1.0)
                    pgradx = dirx*max(1.0e-16, abs(pgradx))
                    diry = 1.0
                    pgradx < 0.0 && (diry = -1.0)
                    pgrady = diry*max(1.0e-16, abs(pgrady))
                    pgrad = sqrt(pgradx^2+pgrady^2)
                    xgrad = abs(celldx[j+2]*pgrad/pgradx)
                    ygrad = abs(celldy[k+2]*pgrad/pgrady)
                    grad = min(xgrad, ygrad)
                    grad2 = grad*grad
                    viscosity[j+2, k+2] = 2.0*density0[j+2, k+2]*grad2*limiter*limiter
                end
            end
        end
    end
end
