# KASTORS jacobi: port of kastors/jacobi/include/poisson.h and of the code common to kastors/jacobi/src/poisson-{for,task,aff}.c (LGPL-2.0-or-later)
# C `double (*u)[nx][ny]` is `u::Matrix{Float64}` of size (ny, nx): C u[i][j] is u[j+1, i+1].
# The including driver defines `_OPENMP`, `alloc_grid`, `free_grid`, `rhs`, `init_unew` and `sweep`.
include(joinpath(@__DIR__, "..", "common", "main.jl"))
include(joinpath(@__DIR__, "jacobi-seq.jl"))

function copy_block(nx::Int, ny::Int, block_x::Int, block_y::Int, u::Matrix{Float64}, unew::Matrix{Float64},
                    block_size::Int)
    start_i = block_x * block_size
    start_j = block_y * block_size
    @inbounds for i in start_i:start_i+block_size-1
        for j in start_j:start_j+block_size-1
            @assert i < nx && j < ny
            u[j+1, i+1] = unew[j+1, i+1]
        end
    end
end

function compute_estimate(block_x::Int, block_y::Int, u::Matrix{Float64}, unew::Matrix{Float64},
                          f::Matrix{Float64}, dx::Float64, dy::Float64, nx::Int, ny::Int, block_size::Int)
    start_i = block_x * block_size
    start_j = block_y * block_size
    @inbounds for i in start_i:start_i+block_size-1
        for j in start_j:start_j+block_size-1
            if i == 0 || j == 0 || i == nx - 1 || j == ny - 1
                unew[j+1, i+1] = f[j+1, i+1]
            else
                unew[j+1, i+1] = 0.25 * (u[j+1, i] + u[j+2, i+1] + u[j, i+1] + u[j+1, i+2] + f[j+1, i+1] * dx * dy)
            end
        end
    end
end

u_exact(x::Float64, y::Float64) = sin(3.141592653589793 * x * y)

function uxxyy_exact(x::Float64, y::Float64)
    pi = 3.141592653589793
    return -pi * pi * (x * x + y * y) * sin(pi * x * y)
end

function r8mat_rms(nx::Int, ny::Int, a::Matrix{Float64})
    v = 0.0
    @inbounds for j in 0:ny-1, i in 0:nx-1
        v = v + a[j+1, i+1] * a[j+1, i+1]
    end
    return sqrt(v / (nx * ny))
end

# One block of `rhs`.
function rhs_block(nx::Int, ny::Int, f::Matrix{Float64}, i::Int, j::Int, block_size::Int)
    @inbounds for jj in j:j+block_size-1
        y = jj / (ny - 1)
        for ii in i:i+block_size-1
            x = ii / (nx - 1)
            if ii == 0 || ii == nx - 1 || jj == 0 || jj == ny - 1
                f[jj+1, ii+1] = u_exact(x, y)
            else
                f[jj+1, ii+1] = -uxxyy_exact(x, y)
            end
        end
    end
end

# One block of the initial estimate UNEW (the boundary values of F).
function init_unew_block(nx::Int, ny::Int, unew::Matrix{Float64}, f::Matrix{Float64}, i::Int, j::Int, block_size::Int)
    @inbounds for jj in j:j+block_size-1, ii in i:i+block_size-1
        if ii == 0 || ii == nx - 1 || jj == 0 || jj == ny - 1
            unew[jj+1, ii+1] = f[jj+1, ii+1]
        else
            unew[jj+1, ii+1] = 0.0
        end
    end
end

# RMS of UNEW - U_EXACT, in `udiff`.
function error_rms(nx::Int, ny::Int, unew::Matrix{Float64}, udiff::Matrix{Float64})
    for j in 0:ny-1
        y = j / (ny - 1)
        for i in 0:nx-1
            x = i / (nx - 1)
            udiff[j+1, i+1] = unew[j+1, i+1] - u_exact(x, y)
        end
    end
    return r8mat_rms(nx, ny, udiff)
end

function run(params::UserParameters)::Float64
    matrix_size = params.matrix_size
    if matrix_size <= 0
        matrix_size = 512
        params.matrix_size = matrix_size
    end
    block_size = params.blocksize
    if block_size <= 0
        block_size = 128
        params.blocksize = block_size
    end
    niter = params.titer
    if niter <= 0
        niter = 4
        params.titer = niter
    end
    nx = matrix_size
    ny = matrix_size
    f = alloc_grid(nx, ny)
    u = alloc_grid(nx, ny)
    unew = alloc_grid(nx, ny)

    if nx % block_size != 0 || ny % block_size != 0
        params.succeed = 0
        params.string2display = "*****ERROR: blocsize must divide NX and NY"
        return 0.0
    end

    dx = 1.0 / (nx - 1)
    dy = 1.0 / (ny - 1)

    rhs(nx, ny, f, block_size)
    init_unew(nx, ny, unew, f, block_size)

    start = time_ns()
    @static if _OPENMP
        sweep(nx, ny, dx, dy, f, 0, niter, u, unew, block_size)
    else
        sweep_seq(nx, ny, dx, dy, f, 0, niter, u, unew)
    end
    wtime = (time_ns() - start) / 1e9

    @static if _OPENMP
        if params.check
            udiff = Matrix{Float64}(undef, ny, nx)
            error = error_rms(nx, ny, unew, udiff)

            rhs(nx, ny, f, block_size)
            for j in 0:ny-1, i in 0:nx-1
                if i == 0 || i == nx - 1 || j == 0 || j == ny - 1
                    unew[j+1, i+1] = f[j+1, i+1]
                else
                    unew[j+1, i+1] = 0.0
                end
            end
            sweep_seq(nx, ny, dx, dy, f, 0, niter, u, unew)
            error1 = error_rms(nx, ny, unew, udiff)
            params.succeed = abs(error - error1) < 1.0e-6
        end
    else
        params.succeed = 1
    end
    free_grid(f)
    free_grid(u)
    free_grid(unew)
    return wtime
end
