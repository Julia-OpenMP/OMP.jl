# jlesc llm.c: port of jlesc/openmp/llm.c/timer.c, timer.h (MIT)

mutable struct llm_timer_t
    start::UInt64
    stop::UInt64
    is_running::Bool
end

const _timers = llm_timer_t[]  # empty: not initialized

function timer_get_time(timer::llm_timer_t)
    t_s = 0.0
    if !timer.is_running
        t_s = (timer.stop - timer.start) / 1e9
    else
        print("TIMER WARNING : Timer is still running\n")
    end
    return t_s
end

function timer_tick(timer::llm_timer_t)
    if !timer.is_running
        timer.start = time_ns()
        timer.is_running = true
    else
        print("TIMER WARNING : Timer was already running\n")
    end
end

function timer_tock(timer::llm_timer_t)
    t_s = 0.0
    if timer.is_running
        timer.stop = time_ns()
        timer.is_running = false
        t_s = timer_get_time(timer)
    else
        print("TIMER WARNING : Timer was not running\n")
    end
    return t_s
end

function timers_init(nb_timers::Integer)
    if isempty(_timers)
        for _ in 1:nb_timers
            push!(_timers, llm_timer_t(0, 0, false))
        end
    else
        print("TIMER WARNING : Timers were already initialized\n")
    end
end

function timers_tick(timer_id::Integer)
    isempty(_timers) && (print("TIMER WARNING : No timers to tick\n"); return)
    timer_id >= length(_timers) && (print("TIMER_WARNING : Given timer id is out of range\n"); return)
    timer_tick(_timers[timer_id+1])
    return
end

function timers_tock(timer_id::Integer)
    isempty(_timers) && (print("TIMER WARNING : No timers to tock\n"); return 0.0)
    timer_id >= length(_timers) && (print("TIMER_WARNING : Given timer id is out of range\n"); return 0.0)
    return timer_tock(_timers[timer_id+1])
end
