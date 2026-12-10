# KASTORS jacobi: port of kastors/jacobi/src/jacobi-task.c (LGPL-2.0-or-later)

function sweep(nx::Int, ny::Int, dx::Float64, dy::Float64, f::Matrix{Float64}, itold::Int, itnew::Int,
               u::Matrix{Float64}, unew::Matrix{Float64}, block_size::Int)
    @pragma "omp parallel shared(f, u, unew) private(i, it, j) firstprivate(nx, ny, dx, dy, itold, itnew)" begin
        @pragma "omp single" begin
            for it in itold+1:itnew
                for i in 0:nx-1
                    @pragma "omp task firstprivate(i, ny) private(j) shared(u, unew)" begin
                        @inbounds for j in 0:ny-1
                            u[j+1, i+1] = unew[j+1, i+1]
                        end
                    end
                end
                @pragma "omp taskwait"
                for i in 0:nx-1
                    @pragma "omp task firstprivate(i, dx, dy, nx, ny) private(j) shared(u, unew, f)" begin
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
                @pragma "omp taskwait"
            end
        end
    end
end
