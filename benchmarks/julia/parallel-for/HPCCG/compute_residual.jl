# parallel-for HPCCG: port of parallel-for/HPCCG/compute_residual.cpp (BSD-3-Clause)

function compute_residual(n::Int, v1::Vector{Float64}, v2::Vector{Float64})
    local_residual = 0.0
    for i in 1:n
        diff = abs(v1[i] - v2[i])
        if diff > local_residual
            local_residual = diff
        end
    end
    return local_residual
end
