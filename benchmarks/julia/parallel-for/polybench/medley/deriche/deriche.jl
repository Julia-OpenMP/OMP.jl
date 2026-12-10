# PolyBench deriche: port of parallel-for/polybench/polybench-code/medley/deriche/deriche.c (LicenseRef-OSU-PolyBench)
include(joinpath(@__DIR__, "..", "..", "utilities", "polybench.jl"))

const W, H = polybench_dataset((64, 64), (192, 128), (720, 480), (4096, 2160), (7680, 4320))
const DATA_TYPE = polybench_data_type(:FLOAT)

function init_array(w, h, imgIn, imgOut)
    @inbounds for i in 0:w-1, j in 0:h-1
        imgIn[j+1, i+1] = DATA_TYPE((313 * i + 991 * j) % 65536) / 65535.0f0
    end
    return DATA_TYPE(0.25)
end

function print_array(w, h, imgOut)
    polybench_dump_start()
    polybench_dump_begin("imgOut")
    for i in 0:w-1, j in 0:h-1
        (i * h + j) % 20 == 0 && polybench_dump_newline()
        polybench_dump_value(imgOut[j+1, i+1])
    end
    polybench_dump_end("imgOut")
    polybench_dump_finish()
end

# the recurrences run along j (rows i independent) then along i (columns j independent)
function kernel_deriche(w, h, alpha, imgIn, imgOut, y1, y2)
    k = (DATA_TYPE(1.0) - exp(-alpha)) * (DATA_TYPE(1.0) - exp(-alpha)) /
        (DATA_TYPE(1.0) + DATA_TYPE(2.0) * alpha * exp(-alpha) - exp(DATA_TYPE(2.0) * alpha))
    a1 = a5 = k
    a2 = a6 = k * exp(-alpha) * (alpha - DATA_TYPE(1.0))
    a3 = a7 = k * exp(-alpha) * (alpha + DATA_TYPE(1.0))
    a4 = a8 = -k * exp(DATA_TYPE(-2.0) * alpha)
    b1 = DATA_TYPE(2.0)^(-alpha)
    b2 = -exp(DATA_TYPE(-2.0) * alpha)
    c1 = c2 = DATA_TYPE(1)

    @pragma "omp parallel for" for i in 1:w
        ym1 = DATA_TYPE(0.0)
        ym2 = DATA_TYPE(0.0)
        xm1 = DATA_TYPE(0.0)
        @inbounds for j in 1:h
            y1[j, i] = a1 * imgIn[j, i] + a2 * xm1 + b1 * ym1 + b2 * ym2
            xm1 = imgIn[j, i]
            ym2 = ym1
            ym1 = y1[j, i]
        end
    end
    @pragma "omp parallel for" for i in 1:w
        yp1 = DATA_TYPE(0.0)
        yp2 = DATA_TYPE(0.0)
        xp1 = DATA_TYPE(0.0)
        xp2 = DATA_TYPE(0.0)
        @inbounds for j in h:-1:1
            y2[j, i] = a3 * xp1 + a4 * xp2 + b1 * yp1 + b2 * yp2
            xp2 = xp1
            xp1 = imgIn[j, i]
            yp2 = yp1
            yp1 = y2[j, i]
        end
    end
    @pragma "omp parallel for" for i in 1:w
        @inbounds for j in 1:h
            imgOut[j, i] = c1 * (y1[j, i] + y2[j, i])
        end
    end
    @pragma "omp parallel for" for j in 1:h
        tm1 = DATA_TYPE(0.0)
        ym1 = DATA_TYPE(0.0)
        ym2 = DATA_TYPE(0.0)
        @inbounds for i in 1:w
            y1[j, i] = a5 * imgOut[j, i] + a6 * tm1 + b1 * ym1 + b2 * ym2
            tm1 = imgOut[j, i]
            ym2 = ym1
            ym1 = y1[j, i]
        end
    end
    @pragma "omp parallel for" for j in 1:h
        tp1 = DATA_TYPE(0.0)
        tp2 = DATA_TYPE(0.0)
        yp1 = DATA_TYPE(0.0)
        yp2 = DATA_TYPE(0.0)
        @inbounds for i in w:-1:1
            y2[j, i] = a7 * tp1 + a8 * tp2 + b1 * yp1 + b2 * yp2
            tp2 = tp1
            tp1 = imgOut[j, i]
            yp2 = yp1
            yp1 = y2[j, i]
        end
    end
    @pragma "omp parallel for" for i in 1:w
        @inbounds for j in 1:h
            imgOut[j, i] = c2 * (y1[j, i] + y2[j, i])
        end
    end
end

function main(args::Vector{String})
    w, h = W, H
    imgIn, imgOut, y1, y2 = (Array{DATA_TYPE}(undef, h, w) for _ in 1:4)
    alpha = init_array(w, h, imgIn, imgOut)
    polybench_timed(kernel_deriche, w, h, alpha, imgIn, imgOut, y1, y2)
    POLYBENCH_DUMP_ARRAYS && print_array(w, h, imgOut)
    return
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
