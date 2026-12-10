# BOTS health: port of bots/omp-tasks/health/health.c, health.h (GPL-2.0-or-later AND LicenseRef-OLDEN)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

BOTS_CUTOFF in (:none, :manual, :if) || error("health has no $BOTS_CUTOFF cut-off version (BOTS_CUTOFF=none, manual or if)")

const IA = Int32(16807)
const IM = Int32(2147483647)
const AM = 1.0 / IM
const IQ = Int32(127773)
const IR = Int32(2836)
const MASK = Int32(123459876)

struct Results
    hosps_number::Clong
    hosps_personnel::Clong
    total_patients::Clong
    total_in_village::Clong
    total_waiting::Clong
    total_assess::Clong
    total_inside::Clong
    total_time::Clong
    total_hosps_v::Clong
end

abstract type AbstractVillage end

mutable struct Patient
    id::Cint
    seed::Int32
    time::Cint
    time_left::Cint
    hosps_visited::Cint
    home_village::AbstractVillage
    back::Union{Patient,Nothing}
    forward::Union{Patient,Nothing}
end

# `struct Patient **list`: a cell holding the list head
const PatientList = Base.RefValue{Union{Patient,Nothing}}

mutable struct Hosp
    personnel::Cint
    free_personnel::Cint
    waiting::PatientList
    assess::PatientList
    inside::PatientList
    realloc::PatientList
    realloc_lock::Base.RefValue{omp_lock_t}
end

mutable struct Village <: AbstractVillage
    id::Cint
    back::Union{Village,Nothing}
    next::Union{Village,Nothing}
    forward::Union{Village,Nothing}
    population::PatientList
    hosp::Hosp
    level::Cint
    seed::Int32
end

global sim_level::Cint = 0
global sim_cities::Cint = 0
global sim_population_ratio::Cint = 0
global sim_time::Cint = 0
global sim_assess_time::Cint = 0
global sim_convalescence_time::Cint = 0
global sim_seed::Cint = 0
global sim_get_sick_p::Cfloat = 0
global sim_convalescence_p::Cfloat = 0
global sim_realloc_p::Cfloat = 0
global sim_pid::Cint = 0

global res_population::Cint = 0
global res_hospitals::Cint = 0
global res_personnel::Cint = 0
global res_checkin::Cint = 0
global res_village::Cint = 0
global res_waiting::Cint = 0
global res_assess::Cint = 0
global res_inside::Cint = 0
global res_avg_stay::Cfloat = 0

# my_rand(&x->seed)
function my_rand(x::Union{Patient,Village})::Cfloat
    idum = x.seed
    idum ⊻= MASK
    k = idum ÷ IQ
    idum = IA * (idum - k * IQ) - IR * k
    idum ⊻= MASK
    idum < 0 && (idum += IM)
    x.seed = idum * IM
    return Cfloat(AM) * idum
end

function addList(list::PatientList, patient::Patient)
    if list[] === nothing
        list[] = patient
        patient.back = nothing
        patient.forward = nothing
    else
        aux = list[]::Patient
        while aux.forward !== nothing
            aux = aux.forward::Patient
        end
        aux.forward = patient
        patient.back = aux
        patient.forward = nothing
    end
end

function removeList(list::PatientList, patient::Patient)
    if patient.back !== nothing
        (patient.back::Patient).forward = patient.forward
    else
        list[] = patient.forward
    end
    if patient.forward !== nothing
        (patient.forward::Patient).back = patient.back
    end
end

function allocate_village(back::Union{Village,Nothing}, next::Union{Village,Nothing}, level::Cint, vid::Int32)::Union{Village,Nothing}
    level == 0 && return nothing
    personnel = trunc(Cint, 2.0^level)
    population = personnel * sim_population_ratio
    lock = Ref{omp_lock_t}()
    hosp = Hosp(personnel, personnel, PatientList(nothing), PatientList(nothing), PatientList(nothing), PatientList(nothing), lock)
    capital = Village(vid, back, next, nothing, PatientList(nothing), hosp, level, vid * (IQ + sim_seed))
    for i in 1:population
        patient = Patient(sim_pid, capital.seed, 0, 0, 0, capital, nothing, nothing)
        global sim_pid += Cint(1)
        my_rand(capital)  # changes seed for capital
        addList(capital.population, patient)
    end
    omp_init_lock(lock)
    local current::Union{Village,Nothing}
    inext = nothing
    for i in sim_cities:-1:1
        current = allocate_village(capital, inext, level - Cint(1), vid * Int32(sim_cities) + Int32(i))
        inext = current
    end
    capital.forward = current
    return capital
end

# C `long += (float)x`: a float addition
addf(t::Clong, x::Cint) = unsafe_trunc(Clong, Cfloat(t) + Cfloat(x))

function get_results(village::Union{Village,Nothing})::Results
    hosps_number = hosps_personnel = total_patients = total_in_village = Clong(0)
    total_waiting = total_assess = total_inside = total_hosps_v = total_time = Clong(0)
    village === nothing && return Results(0, 0, 0, 0, 0, 0, 0, 0, 0)

    vlist = village.forward
    while vlist !== nothing
        p_res = get_results(vlist)
        hosps_number += p_res.hosps_number
        hosps_personnel += p_res.hosps_personnel
        total_patients += p_res.total_patients
        total_in_village += p_res.total_in_village
        total_waiting += p_res.total_waiting
        total_assess += p_res.total_assess
        total_inside += p_res.total_inside
        total_hosps_v += p_res.total_hosps_v
        total_time += p_res.total_time
        vlist = vlist.next
    end
    hosps_number += 1
    hosps_personnel += village.hosp.personnel

    p = village.population[]
    while p !== nothing
        total_patients += 1
        total_in_village += 1
        total_hosps_v = addf(total_hosps_v, p.hosps_visited)
        total_time = addf(total_time, p.time)
        p = p.forward
    end
    p = village.hosp.waiting[]
    while p !== nothing
        total_patients += 1
        total_waiting += 1
        total_hosps_v = addf(total_hosps_v, p.hosps_visited)
        total_time = addf(total_time, p.time)
        p = p.forward
    end
    p = village.hosp.assess[]
    while p !== nothing
        total_patients += 1
        total_assess += 1
        total_hosps_v = addf(total_hosps_v, p.hosps_visited)
        total_time = addf(total_time, p.time)
        p = p.forward
    end
    p = village.hosp.inside[]
    while p !== nothing
        total_patients += 1
        total_inside += 1
        total_hosps_v = addf(total_hosps_v, p.hosps_visited)
        total_time = addf(total_time, p.time)
        p = p.forward
    end
    return Results(hosps_number, hosps_personnel, total_patients, total_in_village, total_waiting,
                   total_assess, total_inside, total_time, total_hosps_v)
end

function check_patients_inside(village::Village)
    list = village.hosp.inside[]
    while list !== nothing
        p = list
        list = list.forward
        p.time_left -= Cint(1)
        if p.time_left == 0
            village.hosp.free_personnel += Cint(1)
            removeList(village.hosp.inside, p)
            addList(village.population, p)
        end
    end
end

function check_patients_assess_par(village::Village)
    list = village.hosp.assess[]
    while list !== nothing
        p = list
        list = list.forward
        p.time_left -= Cint(1)
        if p.time_left == 0
            rand = my_rand(p)
            if rand < sim_convalescence_p
                rand = my_rand(p)
                if rand > sim_realloc_p || village.level == sim_level
                    removeList(village.hosp.assess, p)
                    addList(village.hosp.inside, p)
                    p.time_left = sim_convalescence_time
                    p.time += p.time_left
                else  # move to upper level hospital
                    village.hosp.free_personnel += Cint(1)
                    removeList(village.hosp.assess, p)
                    omp_set_lock(village.hosp.realloc_lock)
                    addList((village.back::Village).hosp.realloc, p)
                    omp_unset_lock(village.hosp.realloc_lock)
                end
            else  # move to village
                village.hosp.free_personnel += Cint(1)
                removeList(village.hosp.assess, p)
                addList(village.population, p)
            end
        end
    end
end

function check_patients_waiting(village::Village)
    list = village.hosp.waiting[]
    while list !== nothing
        p = list
        list = list.forward
        if village.hosp.free_personnel > 0
            village.hosp.free_personnel -= Cint(1)
            p.time_left = sim_assess_time
            p.time += p.time_left
            removeList(village.hosp.waiting, p)
            addList(village.hosp.assess, p)
        else
            p.time += Cint(1)
        end
    end
end

function check_patients_realloc(village::Village)
    while village.hosp.realloc[] !== nothing
        s = village.hosp.realloc[]::Patient
        p = s
        while p !== nothing
            p.id < s.id && (s = p)
            p = p.forward
        end
        removeList(village.hosp.realloc, s)
        put_in_hosp(village.hosp, s)
    end
end

function check_patients_population(village::Village)
    list = village.population[]
    while list !== nothing
        p = list
        list = list.forward
        rand = my_rand(p)
        if rand < sim_get_sick_p
            removeList(village.population, p)
            put_in_hosp(village.hosp, p)
        end
    end
end

function put_in_hosp(hosp::Hosp, patient::Patient)
    patient.hosps_visited += Cint(1)
    if hosp.free_personnel > 0
        hosp.free_personnel -= Cint(1)
        addList(hosp.assess, patient)
        patient.time_left = sim_assess_time
        patient.time += patient.time_left
    else
        addList(hosp.waiting, patient)
    end
end

@static if BOTS_CUTOFF === :if
    function sim_village_par(village::Union{Village,Nothing})
        village === nothing && return
        vlist = village.forward
        while vlist !== nothing
            @pragma "omp task untied if((sim_level - village.level) < bots_cutoff_value)" sim_village_par(vlist)
            vlist = vlist.next
        end
        check_patients_inside(village)
        check_patients_assess_par(village)
        check_patients_waiting(village)
        @pragma "omp taskwait"
        check_patients_realloc(village)
        check_patients_population(village)
    end
elseif BOTS_CUTOFF === :manual
    function sim_village_par(village::Union{Village,Nothing})
        village === nothing && return
        vlist = village.forward
        if (sim_level - village.level) < bots_cutoff_value
            while vlist !== nothing
                @pragma "omp task untied" sim_village_par(vlist)
                vlist = vlist.next
            end
        else
            while vlist !== nothing
                sim_village_par(vlist)
                vlist = vlist.next
            end
        end
        check_patients_inside(village)
        check_patients_assess_par(village)
        check_patients_waiting(village)
        if (sim_level - village.level) < bots_cutoff_value
            @pragma "omp taskwait"
        end
        check_patients_realloc(village)
        check_patients_population(village)
    end
else
    function sim_village_par(village::Union{Village,Nothing})
        village === nothing && return
        vlist = village.forward
        while vlist !== nothing
            @pragma "omp task untied" sim_village_par(vlist)
            vlist = vlist.next
        end
        check_patients_inside(village)
        check_patients_assess_par(village)
        check_patients_waiting(village)
        @pragma "omp taskwait"
        check_patients_realloc(village)
        check_patients_population(village)
    end
end

function my_print(village::Union{Village,Nothing})
    village === nothing && return
    vlist = village.forward
    while vlist !== nothing
        my_print(vlist)
        vlist = vlist.next
    end
    plist = village.population[]
    while plist !== nothing
        @bots_debug("[pid:%d]", plist.id)
        plist = plist.forward
    end
    @bots_debug("[vid:%d]\n", village.id)
end

function read_input_data(filename::String)
    if !isfile(filename)
        @bots_message("Could not open sequence file (%s)\n", filename)
        exit(-1)
    end
    v = split(read(filename, String))
    if isempty(v)
        @bots_message("Bogus input file (%s)\n", filename)
        exit(-1)
    end
    ints(k) = parse(Cint, v[k])
    floats(k) = parse(Cfloat, v[k])
    global sim_level = ints(1)
    global sim_cities = ints(2)
    global sim_population_ratio = ints(3)
    global sim_time = ints(4)
    global sim_assess_time = ints(5)
    global sim_convalescence_time = ints(6)
    global sim_seed = ints(7)
    global sim_get_sick_p = floats(8)
    global sim_convalescence_p = floats(9)
    global sim_realloc_p = floats(10)
    global res_population = ints(11)
    global res_hospitals = ints(12)
    global res_personnel = ints(13)
    global res_checkin = ints(14)
    global res_village = ints(15)
    global res_waiting = ints(16)
    global res_assess = ints(17)
    global res_inside = ints(18)
    global res_avg_stay = floats(19)

    @bots_message("\n")
    @bots_message("Number of levels    = %d\n", sim_level)
    @bots_message("Cities per level    = %d\n", sim_cities)
    @bots_message("Population ratio    = %d\n", sim_population_ratio)
    @bots_message("Simulation time     = %d\n", sim_time)
    @bots_message("Assess time         = %d\n", sim_assess_time)
    @bots_message("Convalescence time  = %d\n", sim_convalescence_time)
    @bots_message("Initial seed        = %d\n", sim_seed)
    @bots_message("Get sick prob.      = %f\n", sim_get_sick_p)
    @bots_message("Convalescence prob. = %f\n", sim_convalescence_p)
    @bots_message("Realloc prob.       = %f\n", sim_realloc_p)
end

function check_village(top::Union{Village,Nothing})
    result = get_results(top)
    answer = BOTS_RESULT_SUCCESSFUL
    res_population != result.total_patients && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_hospitals != result.hosps_number && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_personnel != result.hosps_personnel && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_checkin != result.total_hosps_v && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_village != result.total_in_village && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_waiting != result.total_waiting && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_assess != result.total_assess && (answer = BOTS_RESULT_UNSUCCESSFUL)
    res_inside != result.total_inside && (answer = BOTS_RESULT_UNSUCCESSFUL)

    @bots_message("\n")
    @bots_message("Sim. Variables      = expect / result\n")
    @bots_message("Total population    = %6d / %6d people\n", res_population, result.total_patients % Cint)
    @bots_message("Hospitals           = %6d / %6d people\n", res_hospitals, result.hosps_number % Cint)
    @bots_message("Personnel           = %6d / %6d people\n", res_personnel, result.hosps_personnel % Cint)
    @bots_message("Check-in's          = %6d / %6d people\n", res_checkin, result.total_hosps_v % Cint)
    @bots_message("In Villages         = %6d / %6d people\n", res_village, result.total_in_village % Cint)
    @bots_message("In Waiting List     = %6d / %6d people\n", res_waiting, result.total_waiting % Cint)
    @bots_message("In Assess           = %6d / %6d people\n", res_assess, result.total_assess % Cint)
    @bots_message("Inside Hospital     = %6d / %6d people\n", res_inside, result.total_inside % Cint)
    @bots_message("Average Stay        = %6f / %6f u/time\n", res_avg_stay, Cfloat(result.total_time) / Cfloat(result.total_patients))

    my_print(top)
    return answer
end

function sim_village_main_par(top::Union{Village,Nothing})
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @pragma "omp task untied" begin
                for i in 0:sim_time-1
                    sim_village_par(top)
                end
            end
        end
    end
end

function main(args)
    local top::Union{Village,Nothing}
    bots_main(args; name = "Health",
        parameters = () -> bots_arg_file,
        arg_file = "Health input file (mandatory)",
        cutoff_default = 2,
        app_init = () -> read_input_data(bots_arg_file),
        kernel_init = () -> (top = allocate_village(nothing, nothing, sim_level, Int32(0))),
        kernel = () -> sim_village_main_par(top),
        check = () -> check_village(top))
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
