# KASTORS jacobi: port of kastors/jacobi/src/poisson-task.c (LGPL-2.0-or-later)
include(joinpath(@__DIR__, "poisson.jl"))

alloc_grid(nx::Int, ny::Int) = Matrix{Float64}(undef, ny, nx)
free_grid(::Matrix{Float64}) = nothing

function rhs(nx::Int, ny::Int, f::Matrix{Float64}, block_size::Int)
    @pragma "omp parallel" begin
        @pragma "omp masked" begin
            for j in 0:block_size:ny-1, i in 0:block_size:nx-1
                @pragma "omp task firstprivate(block_size, i, j, nx, ny) shared(f)" begin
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
                @pragma "omp task firstprivate(i, j)" begin
                    init_unew_block(nx, ny, unew, f, i, j, block_size)
                end
            end
        end
    end
end
