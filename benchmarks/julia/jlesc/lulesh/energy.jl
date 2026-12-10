# jlesc lulesh: port of jlesc/openmp/lulesh/energy.{h,cc} (no license stated), without the
# NVML / ROCm SMI / Level Zero energy counters: the power is reported as 0, as in a plain build.

power_get_nanotime() = time_ns()

power_init() = nothing

power_deinit() = nothing

const power_t1 = Ref{UInt64}(0)

power_start() = (power_t1[] = power_get_nanotime(); nothing)

function power_stop()
    t2 = power_get_nanotime()
    s = (t2 - power_t1[]) / 1e9
    J = 0.0
    P = J / s
    return P
end
