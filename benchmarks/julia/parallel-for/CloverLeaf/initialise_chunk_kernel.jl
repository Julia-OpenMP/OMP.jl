# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/initialise_chunk_kernel.f90 (GPL-3.0-or-later)

function initialise_chunk_kernel(x_min, x_max, y_min, y_max, xmin, ymin, dx, dy, vertexx, vertexdx,
        vertexy, vertexdy, cellx, celldx, celly, celldy, volume, xarea, yarea)
    @pragma "omp parallel" begin
        @pragma "omp for" for j in x_min-2:x_max+3
            @inbounds vertexx[j+2] = xmin+dx*float(j-x_min)
        end
        @pragma "omp for" for j in x_min-2:x_max+3
            @inbounds vertexdx[j+2] = dx
        end
        @pragma "omp for" for k in y_min-2:y_max+3
            @inbounds vertexy[k+2] = ymin+dy*float(k-y_min)
        end
        @pragma "omp for" for k in y_min-2:y_max+3
            @inbounds vertexdy[k+2] = dy
        end
        @pragma "omp for" for j in x_min-2:x_max+2
            @inbounds cellx[j+2] = 0.5*(vertexx[j+2]+vertexx[j+3])
        end
        @pragma "omp for" for j in x_min-2:x_max+2
            @inbounds celldx[j+2] = dx
        end
        @pragma "omp for" for k in y_min-2:y_max+2
            @inbounds celly[k+2] = 0.5*(vertexy[k+2]+vertexy[k+3])
        end
        @pragma "omp for" for k in y_min-2:y_max+2
            @inbounds celldy[k+2] = dy
        end
        @pragma "omp for private(j)" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                volume[j+2, k+2] = dx*dy
            end
        end
        @pragma "omp for private(j)" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                xarea[j+2, k+2] = celldy[k+2]
            end
        end
        @pragma "omp for private(j)" for k in y_min-2:y_max+2
            @inbounds for j in x_min-2:x_max+2
                yarea[j+2, k+2] = celldx[j+2]
            end
        end
    end
end
