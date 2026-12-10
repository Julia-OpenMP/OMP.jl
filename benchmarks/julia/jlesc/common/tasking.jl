# Taskgraph record/replay of the jlesc ports (tasking.h, target backend only).
using OMP

"Whether `taskgraph_loop` records its iterations in `taskgraph` regions (`USE_TASKGRAPH=1`)."
const USE_TASKGRAPH = get(ENV, "USE_TASKGRAPH", "0") == "1"

"Whether the iterations issued by `taskgraph_loop` have completed when its epilogue runs."
const INSTANCE_DRAINED = USE_TASKGRAPH

"""
    taskgraph_loop(body, unroll, cond, epilogue; graph = 0) -> iterations

Runs `body()` `unroll` times per instance while `cond(done)`, with `done` the iterations
already issued, then `epilogue(inst, done)` on the host. With `USE_TASKGRAPH`, each instance
is a `taskgraph` region: the tasks of `body` (created with `replayable(USE_TASKGRAPH)`)
are recorded on the first instance and replayed afterwards, so `body` must not depend on the
iteration.
"""
function taskgraph_loop(body, unroll::Integer, cond, epilogue; graph::Integer = 0)
    unroll = max(unroll, 1)
    done, inst = 0, 0
    while cond(done)
        if USE_TASKGRAPH
            @pragma "omp taskgraph graph_id(graph)" begin
                for _ in 1:unroll
                    body()
                end
            end
        else
            for _ in 1:unroll
                body()
            end
        end
        done += unroll
        epilogue(inst, done)
        inst += 1
    end
    return done
end
