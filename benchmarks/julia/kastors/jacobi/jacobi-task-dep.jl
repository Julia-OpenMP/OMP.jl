# KASTORS jacobi: port of kastors/jacobi/src/jacobi-task-dep.c (LGPL-2.0-or-later)
# C row u[i] is the column u[:, i+1]; the rows -1 and nx off the grid (no task writes them) are
# clamped to row i, which leaves the dependence graph unchanged.

function sweep(nx::Int, ny::Int, dx::Float64, dy::Float64, f::Matrix{Float64}, itold::Int, itnew::Int,
               u::Matrix{Float64}, unew::Matrix{Float64}, block_size::Int)
    @pragma "omp parallel shared(u, unew, f) private(i, j, it) firstprivate(nx, ny, dx, dy, itold, itnew)" begin
        @pragma "omp single" begin
            for it in itold+1:itnew
                for i in 0:nx-1
                    @pragma "omp task shared(u, unew) firstprivate(i) private(j) \
                                      depend(in: unew[:, i+1]) depend(out: u[:, i+1])" begin
                        @inbounds for j in 0:ny-1
                            u[j+1, i+1] = unew[j+1, i+1]
                        end
                    end
                end
                for i in 0:nx-1
                    @pragma "omp task shared(u, unew, f) firstprivate(i, nx, ny, dx, dy) private(j) \
                                      depend(in: f[:, i+1], u[:, max(i, 1)], u[:, i+1], u[:, min(i + 2, nx)]) \
                                      depend(out: unew[:, i+1])" begin
                        @inbounds for j in 0:ny-1
                            if i == 0 || j == 0 || i == nx - 1 || j == ny - 1
                                unew[j+1, i+1] = f[j+1, i+1]
                            else
                                unew[j+1, i+1] = 0.25 * (u[j+1, i] + u[j+2, i+1] + u[j, i+1] + u[j+1, i+2] +
                                                         f[j+1, i+1] * dx * dy)
                            end
                        end
                    end
                end
            end
        end
    end
end
