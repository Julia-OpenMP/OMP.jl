# jlesc cholesky: port of jlesc/openmp/cholesky/kernels.h, tasking.h (USE_TARGET=1) (no license stated)
# A tile is the ts x ts row-major block of the flat matrix `A` at 0-based offset `kk`, `ik`, ...;
# `deps[d*]` is its dependence token.

function cholesky_potrf(A::Vector{Float64}, kk::Int, ts::Int, deps::Vector{UInt8}, dkk::Int)
    @pragma "omp target nowait depend(inout: deps[dkk]) map(present, alloc: A[kk+1:kk+ts*ts])" begin
        @inbounds for i in 0:ts-1
            for j in 0:i-1
                sum = 0.0
                for m in 0:j-1
                    sum += A[kk+i*ts+m+1] * A[kk+j*ts+m+1]
                end
                A[kk+i*ts+j+1] = (A[kk+i*ts+j+1] - sum) / A[kk+j*ts+j+1]
            end
            sum = 0.0
            for m in 0:i-1
                sum += A[kk+i*ts+m+1] * A[kk+i*ts+m+1]
            end
            A[kk+i*ts+i+1] = Base.Math.sqrt_llvm(A[kk+i*ts+i+1] - sum) # C sqrt: no DomainError
        end
    end
end

function cholesky_trsm(A::Vector{Float64}, kk::Int, ik::Int, ts::Int, deps::Vector{UInt8}, dkk::Int, dik::Int)
    @pragma "omp target teams distribute parallel for nowait depend(in: deps[dkk]) depend(inout: deps[dik]) map(present, alloc: A[kk+1:kk+ts*ts], A[ik+1:ik+ts*ts]) collapse(2)" for m in 0:ts-1, n in 0:ts-1
        @inbounds begin
            sum = 0.0
            for p in 0:n-1
                sum += A[ik+m*ts+p+1] * A[kk+n*ts+p+1]
            end
            A[ik+m*ts+n+1] = (A[ik+m*ts+n+1] - sum) / A[kk+n*ts+n+1]
        end
    end
end

function cholesky_syrk(A::Vector{Float64}, ik::Int, ii::Int, ts::Int, deps::Vector{UInt8}, dik::Int, dii::Int)
    @pragma "omp target teams distribute parallel for nowait depend(in: deps[dik]) depend(inout: deps[dii]) map(present, alloc: A[ik+1:ik+ts*ts], A[ii+1:ii+ts*ts]) collapse(2)" for m in 0:ts-1, n in 0:m
        @inbounds begin
            sum = 0.0
            for p in 0:ts-1
                sum += A[ik+m*ts+p+1] * A[ik+n*ts+p+1]
            end
            A[ii+m*ts+n+1] -= sum
        end
    end
end

function cholesky_gemm(A::Vector{Float64}, ik::Int, jk::Int, ij::Int, ts::Int, deps::Vector{UInt8},
                       dik::Int, djk::Int, dij::Int)
    @pragma "omp target teams distribute parallel for nowait depend(in: deps[dik], deps[djk]) depend(inout: deps[dij]) map(present, alloc: A[ik+1:ik+ts*ts], A[jk+1:jk+ts*ts], A[ij+1:ij+ts*ts]) collapse(2)" for m in 0:ts-1, n in 0:ts-1
        @inbounds begin
            sum = 0.0
            for p in 0:ts-1
                sum += A[ik+m*ts+p+1] * A[jk+n*ts+p+1]
            end
            A[ij+m*ts+n+1] -= sum
        end
    end
end
