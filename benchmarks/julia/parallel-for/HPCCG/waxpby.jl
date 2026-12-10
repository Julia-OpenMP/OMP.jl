# parallel-for HPCCG: port of parallel-for/HPCCG/waxpby.cpp (BSD-3-Clause)

function waxpby(n::Int, alpha::Float64, x::Vector{Float64}, beta::Float64, y::Vector{Float64}, w::Vector{Float64})
    if alpha == 1.0
        @pragma "omp parallel for" for i in 1:n
            @inbounds w[i] = x[i] + beta * y[i]
        end
    elseif beta == 1.0
        @pragma "omp parallel for" for i in 1:n
            @inbounds w[i] = alpha * x[i] + y[i]
        end
    else
        @pragma "omp parallel for" for i in 1:n
            @inbounds w[i] = alpha * x[i] + beta * y[i]
        end
    end
    return 0
end
