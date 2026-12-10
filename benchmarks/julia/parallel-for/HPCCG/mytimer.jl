# parallel-for HPCCG: port of parallel-for/HPCCG/mytimer.cpp (BSD-3-Clause)

# -DWALL build: elapsed time instead of user CPU time
const WALL = get(ENV, "WALL", "0") == "1"

@static if WALL
    const mytimer_start = Ref(0)
    const mytimer_startu = Ref(0)

    function mytimer()
        tp = Libc.TimeVal()
        if mytimer_start[] == 0
            mytimer_start[] = tp.sec
            mytimer_startu[] = tp.usec
            return 0.0
        end
        return Float64(tp.sec - mytimer_start[]) + (tp.usec - mytimer_startu[]) / 1000000.0
    end
else
    function mytimer()
        ruse = Ref{NTuple{18,Clong}}() # struct rusage: ru_utime, ru_stime, 14 longs
        ccall(:getrusage, Cint, (Cint, Ptr{NTuple{18,Clong}}), 0, ruse) # RUSAGE_SELF
        return ruse[][1] + ruse[][2] / 1000000.0
    end
end
