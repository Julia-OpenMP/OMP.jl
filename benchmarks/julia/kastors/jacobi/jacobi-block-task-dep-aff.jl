# KASTORS jacobi: port of kastors/jacobi/src/jacobi-block-task-dep-aff.c (LGPL-2.0-or-later)
# C `affinity(thread: GET_PARTITION(...), 1)` (libKOMP extension, include/partition.h) is the standard
# data affinity to the block the task writes.

const MPOL_F_NODE = Cuint(1 << 0)
const MPOL_F_ADDR = Cuint(1 << 1)

function sweep(nx::Int, ny::Int, dx::Float64, dy::Float64, f::Matrix{Float64}, itold::Int, itnew::Int,
               u::Matrix{Float64}, unew::Matrix{Float64}, block_size::Int)
    block_size == 0 && return sweep(nx, ny, dx, dy, f, itold, itnew, u, unew, nx)

    @pragma "omp parallel shared(u, unew, f, nx, ny, dx, dy, itold, itnew, block_size)" begin
        @pragma "omp masked" begin
            for it in itold+1:itnew
                for j in 0:block_size:ny-1, i in 0:block_size:nx-1
                    @pragma "omp task shared(u, unew) firstprivate(i, j, block_size, nx, ny) \
                                      depend(in: unew[j+1:j+block_size, i+1:i+block_size]) \
                                      depend(out: u[j+1:j+block_size, i+1:i+block_size]) \
                                      affinity(u[j+1:j+block_size, i+1:i+block_size])" begin
                        copy_block(nx, ny, i ÷ block_size, j ÷ block_size, u, unew, block_size)
                    end
                end

                for i in 0:block_size:nx-1, j in 0:block_size:ny-1
                    num_node = Ref{Cint}(-1)
                    status = GC.@preserve unew ccall((:get_mempolicy, "libnuma.so.1"), Clong,
                        (Ref{Cint}, Ptr{Culong}, Culong, Ptr{Cvoid}, Cuint),
                        num_node, C_NULL, 0, pointer(unew, i * ny + j + 1), MPOL_F_NODE | MPOL_F_ADDR)
                    status != 0 && ccall(:perror, Cvoid, (Cstring,), "Error get_mempolicy\n")
                    xdm1 = i == 0 ? 0 : block_size
                    xdp1 = i == nx - block_size ? 0 : block_size
                    ydp1 = j == ny - block_size ? 0 : block_size
                    ydm1 = j == 0 ? 0 : block_size
                    @pragma "omp task shared(u, unew) \
                                      firstprivate(dx, dy, nx, ny, block_size, i, j, xdm1, xdp1, ydp1, ydm1) \
                                      depend(out: unew[j+1:j+block_size, i+1:i+block_size]) \
                                      depend(in: f[j+1:j+block_size, i+1:i+block_size], \
                                                 u[j+1:j+block_size, i+1:i+block_size], \
                                                 u[j+1:j+block_size, i-xdm1+1:i-xdm1+block_size], \
                                                 u[j+ydp1+1:j+ydp1+block_size, i+1:i+block_size], \
                                                 u[j-ydm1+1:j-ydm1+block_size, i+1:i+block_size], \
                                                 u[j+1:j+block_size, i+xdp1+1:i+xdp1+block_size]) \
                                      affinity(unew[j+1:j+block_size, i+1:i+block_size])" begin
                        compute_estimate(i ÷ block_size, j ÷ block_size, u, unew, f, dx, dy, nx, ny, block_size)
                    end
                end
            end
        end
    end
end
