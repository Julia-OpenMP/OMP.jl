# KASTORS jacobi: port of kastors/jacobi/src/jacobi-block-task.c (LGPL-2.0-or-later)

function sweep(nx::Int, ny::Int, dx::Float64, dy::Float64, f::Matrix{Float64}, itold::Int, itnew::Int,
               u::Matrix{Float64}, unew::Matrix{Float64}, block_size::Int)
    block_size == 0 && return sweep(nx, ny, dx, dy, f, itold, itnew, u, unew, nx)

    max_blocks_x = nx ÷ block_size
    max_blocks_y = ny ÷ block_size

    @pragma "omp parallel shared(u, unew, f, max_blocks_x, max_blocks_y, nx, ny, dx, dy, itold, itnew, block_size) \
                          private(it, block_x, block_y)" begin
        @pragma "omp single" begin
            for it in itold+1:itnew
                for block_x in 0:max_blocks_x-1, block_y in 0:max_blocks_y-1
                    @pragma "omp task shared(u, unew, nx, ny, block_size) firstprivate(block_x, block_y)" begin
                        copy_block(nx, ny, block_x, block_y, u, unew, block_size)
                    end
                end
                @pragma "omp taskwait"
                for block_x in 0:max_blocks_x-1, block_y in 0:max_blocks_y-1
                    @pragma "omp task default(none) shared(u, unew, f, dx, dy, nx, ny, block_size) \
                                      firstprivate(block_x, block_y)" begin
                        compute_estimate(block_x, block_y, u, unew, f, dx, dy, nx, ny, block_size)
                    end
                end
                @pragma "omp taskwait"
            end
        end
    end
end
