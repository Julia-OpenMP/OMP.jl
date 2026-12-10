# PolyBench fdtd-2d: port of parallel-for/polybench/polybench-code/stencils/fdtd-2d/fdtd-2d.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const TMAX, NX, NY = polybench_dataset((20, 20, 30), (40, 60, 80), (100, 200, 240), (500, 1000, 1200), (1000, 2000, 2600))
const DATA_TYPE = polybench_data_type(:DOUBLE)

function init_array(tmax, nx, ny, ex, ey, hz, _fict_)
    @inbounds for i in 0:tmax-1
        _fict_[i+1] = DATA_TYPE(i)
    end
    @inbounds for i in 0:nx-1, j in 0:ny-1
        ex[j+1, i+1] = (DATA_TYPE(i) * (j + 1)) / nx
        ey[j+1, i+1] = (DATA_TYPE(i) * (j + 2)) / ny
        hz[j+1, i+1] = (DATA_TYPE(i) * (j + 3)) / nx
    end
end

function print_array(nx, ny, ex, ey, hz)
    polybench_dump_start()
    polybench_dump_begin("ex")
    for i in 0:nx-1, j in 0:ny-1
        (i * nx + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(ex[j+1, i+1])
    end
    polybench_dump_end("ex")
    polybench_dump_finish()

    polybench_dump_begin("ey")
    for i in 0:nx-1, j in 0:ny-1
        (i * nx + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(ey[j+1, i+1])
    end
    polybench_dump_end("ey")

    polybench_dump_begin("hz")
    for i in 0:nx-1, j in 0:ny-1
        (i * nx + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(hz[j+1, i+1])
    end
    polybench_dump_end("hz")
end

function kernel_fdtd_2d(tmax, nx, ny, ex, ey, hz, _fict_)
    for t in 1:tmax
        @pragma "omp parallel for" for j in 1:ny
            @inbounds ey[j, 1] = _fict_[t]
        end
        @pragma "omp parallel for" for i in 2:nx
            @inbounds for j in 1:ny
                ey[j, i] = ey[j, i] - DATA_TYPE(0.5) * (hz[j, i] - hz[j, i-1])
            end
        end
        @pragma "omp parallel for" for i in 1:nx
            @inbounds for j in 2:ny
                ex[j, i] = ex[j, i] - DATA_TYPE(0.5) * (hz[j, i] - hz[j-1, i])
            end
        end
        @pragma "omp parallel for" for i in 1:nx-1
            @inbounds for j in 1:ny-1
                hz[j, i] = hz[j, i] - DATA_TYPE(0.7) * (ex[j+1, i] - ex[j, i] + ey[j, i+1] - ey[j, i])
            end
        end
    end
end

function main(args::Vector{String})
    tmax, nx, ny = TMAX, NX, NY
    ex, ey, hz = (Array{DATA_TYPE}(undef, ny, nx) for _ in 1:3)
    _fict_ = Vector{DATA_TYPE}(undef, tmax)
    init_array(tmax, nx, ny, ex, ey, hz, _fict_)
    polybench_timed(kernel_fdtd_2d, tmax, nx, ny, ex, ey, hz, _fict_)
    POLYBENCH_DUMP_ARRAYS && print_array(nx, ny, ex, ey, hz)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
