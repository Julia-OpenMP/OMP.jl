# parallel-for HPCCG: port of parallel-for/HPCCG/ddot.cpp (BSD-3-Clause)

function ddot(n::Int, x::Vector{Float64}, y::Vector{Float64})
    local_result = 0.0
    if y === x
        @pragma "omp parallel for reduction(+: local_result)" for i in 1:n
            @inbounds local_result += x[i] * x[i]
        end
    else
        @pragma "omp parallel for reduction(+: local_result)" for i in 1:n
            @inbounds local_result += x[i] * y[i]
        end
    end
    return local_result
end
