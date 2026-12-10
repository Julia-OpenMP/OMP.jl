# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/definitions.f90 (GPL-3.0-or-later)

mutable struct StateType
    defined::Bool
    density::Float64
    energy::Float64
    xvel::Float64
    yvel::Float64
    geometry::Int
    xmin::Float64
    xmax::Float64
    ymin::Float64
    ymax::Float64
    radius::Float64
end

StateType() = StateType(false, 0.0, 0.0, 0.0, 0.0, 0, 0.0, 0.0, 0.0, 0.0, 0.0)

global states::Vector{StateType} = StateType[]
global number_of_states::Int = 0

mutable struct GridType
    xmin::Float64
    ymin::Float64
    xmax::Float64
    ymax::Float64
    x_cells::Int
    y_cells::Int
end

global step::Int = 0

global advect_x::Bool = false

global tiles_per_chunk::Int = 0

global error_condition::Int = 0

global test_problem::Int = 0
global complete::Bool = false

global use_fortran_kernels::Bool = false
global use_C_kernels::Bool = false
global use_OA_kernels::Bool = false

global profiler_on::Bool = false

mutable struct ProfilerType
    timestep::Float64
    acceleration::Float64
    PdV::Float64
    cell_advection::Float64
    mom_advection::Float64
    viscosity::Float64
    ideal_gas::Float64
    visit::Float64
    summary::Float64
    reset::Float64
    revert::Float64
    flux::Float64
    tile_halo_exchange::Float64
    self_halo_exchange::Float64
    mpi_halo_exchange::Float64
end

const profiler = ProfilerType(zeros(15)...)

global end_time::Float64 = 0.0

global end_step::Int = 0

global dtold::Float64 = 0.0
global dt::Float64 = 0.0
global time::Float64 = 0.0
global dtinit::Float64 = 0.0
global dtmin::Float64 = 0.0
global dtmax::Float64 = 0.0
global dtrise::Float64 = 0.0
global dtu_safe::Float64 = 0.0
global dtv_safe::Float64 = 0.0
global dtc_safe::Float64 = 0.0
global dtdiv_safe::Float64 = 0.0
global dtc::Float64 = 0.0
global dtu::Float64 = 0.0
global dtv::Float64 = 0.0
global dtdiv::Float64 = 0.0

global visit_frequency::Int = 0
global summary_frequency::Int = 0

global jdt::Int = 0
global kdt::Int = 0

# Fortran arrays (x_min-2:..., y_min-2:...) of a tile (x_min = y_min = 1): Fortran index j is
# Julia index j+2, same column-major layout.
falloc(lx::Int, ux::Int) = Vector{Float64}(undef, ux - lx + 1)
falloc(lx::Int, ux::Int, ly::Int, uy::Int) = Matrix{Float64}(undef, ux - lx + 1, uy - ly + 1)

struct FieldType
    density0::Matrix{Float64}
    density1::Matrix{Float64}
    energy0::Matrix{Float64}
    energy1::Matrix{Float64}
    pressure::Matrix{Float64}
    viscosity::Matrix{Float64}
    soundspeed::Matrix{Float64}
    xvel0::Matrix{Float64}
    xvel1::Matrix{Float64}
    yvel0::Matrix{Float64}
    yvel1::Matrix{Float64}
    vol_flux_x::Matrix{Float64}
    mass_flux_x::Matrix{Float64}
    vol_flux_y::Matrix{Float64}
    mass_flux_y::Matrix{Float64}
    work_array1::Matrix{Float64}
    work_array2::Matrix{Float64}
    work_array3::Matrix{Float64}
    work_array4::Matrix{Float64}
    work_array5::Matrix{Float64}
    work_array6::Matrix{Float64}
    work_array7::Matrix{Float64}

    cellx::Vector{Float64}
    celly::Vector{Float64}
    vertexx::Vector{Float64}
    vertexy::Vector{Float64}
    celldx::Vector{Float64}
    celldy::Vector{Float64}
    vertexdx::Vector{Float64}
    vertexdy::Vector{Float64}

    volume::Matrix{Float64}
    xarea::Matrix{Float64}
    yarea::Matrix{Float64}
end

# Unallocated field
FieldType() = FieldType((Matrix{Float64}(undef, 0, 0) for _ in 1:22)...,
    (Float64[] for _ in 1:8)..., (Matrix{Float64}(undef, 0, 0) for _ in 1:3)...)

mutable struct TileType
    field::FieldType
    tile_neighbours::Vector{Int}
    external_tile_mask::Vector{Int}

    t_xmin::Int
    t_xmax::Int
    t_ymin::Int
    t_ymax::Int

    t_left::Int
    t_right::Int
    t_bottom::Int
    t_top::Int
end

TileType() = TileType(FieldType(), zeros(Int, 4), zeros(Int, 4), 0, 0, 0, 0, 0, 0, 0, 0)

# The MPI communication buffers are not ported (single chunk)
mutable struct ChunkType
    task::Int

    chunk_neighbours::Vector{Int}

    tiles::Vector{TileType}

    x_min::Int
    y_min::Int
    x_max::Int
    y_max::Int

    left::Int
    right::Int
    bottom::Int
    top::Int
    left_boundary::Int
    right_boundary::Int
    bottom_boundary::Int
    top_boundary::Int
end

const chunk = ChunkType(0, zeros(Int, 4), TileType[], 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
global number_of_chunks::Int = 0

const grid = GridType(0.0, 0.0, 0.0, 0.0, 0, 0)
