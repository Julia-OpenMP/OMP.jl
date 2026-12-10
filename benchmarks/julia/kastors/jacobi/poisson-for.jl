# KASTORS jacobi: port of kastors/jacobi/src/poisson-for.c (LGPL-2.0-or-later)
include(joinpath(@__DIR__, "poisson.jl"))

alloc_grid(nx::Int, ny::Int) = Matrix{Float64}(undef, ny, nx)
free_grid(::Matrix{Float64}) = nothing

function rhs(nx::Int, ny::Int, f::Matrix{Float64}, block_size::Int)
    @static if _OPENMP
        @pragma "omp parallel for collapse(2)" for j in 0:block_size:ny-1, i in 0:block_size:nx-1
            rhs_block(nx, ny, f, i, j, block_size)
        end
    else
        for j in 0:block_size:ny-1, i in 0:block_size:nx-1
            rhs_block(nx, ny, f, i, j, block_size)
        end
    end
end

function init_unew(nx::Int, ny::Int, unew::Matrix{Float64}, f::Matrix{Float64}, block_size::Int)
    @static if _OPENMP
        @pragma "omp parallel for collapse(2)" for j in 0:block_size:ny-1, i in 0:block_size:nx-1
            init_unew_block(nx, ny, unew, f, i, j, block_size)
        end
    else
        for j in 0:block_size:ny-1, i in 0:block_size:nx-1
            init_unew_block(nx, ny, unew, f, i, j, block_size)
        end
    end
end
