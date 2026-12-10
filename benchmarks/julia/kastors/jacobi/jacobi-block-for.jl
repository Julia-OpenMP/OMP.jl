# KASTORS jacobi: port of kastors/jacobi/src/jacobi-block-for.c (LGPL-2.0-or-later)

function sweep(nx::Int, ny::Int, dx::Float64, dy::Float64, f::Matrix{Float64}, itold::Int, itnew::Int,
               u::Matrix{Float64}, unew::Matrix{Float64}, block_size::Int)
    block_size == 0 && return sweep(nx, ny, dx, dy, f, itold, itnew, u, unew, nx)

    max_blocks_x = nx ÷ block_size
    max_blocks_y = ny ÷ block_size

    @pragma "omp parallel shared(u, unew, f, max_blocks_x, max_blocks_y, nx, ny, dx, dy, itold, itnew, block_size) \
                          private(it, block_x, block_y)" begin
        for it in itold+1:itnew
            @pragma "omp for collapse(2)" for block_x in 0:max_blocks_x-1, block_y in 0:max_blocks_y-1
                copy_block(nx, ny, block_x, block_y, u, unew, block_size)
            end
            @pragma "omp for collapse(2)" for block_x in 0:max_blocks_x-1, block_y in 0:max_blocks_y-1
                compute_estimate(block_x, block_y, u, unew, f, dx, dy, nx, ny, block_size)
            end
        end
    end
end
