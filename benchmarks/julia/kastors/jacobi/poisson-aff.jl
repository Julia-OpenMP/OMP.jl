# KASTORS jacobi: port of kastors/jacobi/src/poisson-aff.c (LGPL-2.0-or-later)
# C `affinity(thread: GET_PARTITION(...), 1)` (libKOMP extension, include/partition.h) is the standard
# data affinity to the block the task writes.
include(joinpath(@__DIR__, "poisson.jl"))

function alloc_grid(nx::Int, ny::Int)
    p = Ref{Ptr{Cvoid}}(C_NULL)
    if ccall(:posix_memalign, Cint, (Ref{Ptr{Cvoid}}, Csize_t, Csize_t),
             p, ccall(:getpagesize, Cint, ()), nx * nx * sizeof(Float64)) != 0
        ccall(:perror, Cvoid, (Cstring,), "Error allocating memory...\n")
    end
    return unsafe_wrap(Matrix{Float64}, Ptr{Float64}(p[]), (ny, nx))
end
free_grid(a::Matrix{Float64}) = Libc.free(pointer(a))

function rhs(nx::Int, ny::Int, f::Matrix{Float64}, block_size::Int)
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            for j in 0:block_size:ny-1, i in 0:block_size:nx-1
                @pragma "omp task firstprivate(block_size, i, j, nx, ny) \
                                  affinity(f[j+1:j+block_size, i+1:i+block_size])" begin
                    rhs_block(nx, ny, f, i, j, block_size)
                end
            end
        end
    end
end

function init_unew(nx::Int, ny::Int, unew::Matrix{Float64}, f::Matrix{Float64}, block_size::Int)
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            for j in 0:block_size:ny-1, i in 0:block_size:nx-1
                @pragma "omp task firstprivate(i, j) affinity(unew[j+1:j+block_size, i+1:i+block_size])" begin
                    init_unew_block(nx, ny, unew, f, i, j, block_size)
                end
            end
        end
    end
end
