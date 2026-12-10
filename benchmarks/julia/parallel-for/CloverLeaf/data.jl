# parallel-for CloverLeaf: port of parallel-for/CloverLeaf/data.f90 (GPL-3.0-or-later)

# REAL(KIND=8) parameters initialized with default-real (single precision) literals
const g_version = Float64(1.3f0)
const g_ibig = 640000
const g_small = Float64(1.0f-16)
const g_big = Float64(1.0f+21)

const g_name_len_max = 255
const g_xdir = 1
const g_ydir = 2

const CHUNK_LEFT = 1
const CHUNK_RIGHT = 2
const CHUNK_BOTTOM = 3
const CHUNK_TOP = 4
const EXTERNAL_FACE = -1

const TILE_LEFT = 1
const TILE_RIGHT = 2
const TILE_BOTTOM = 3
const TILE_TOP = 4
const EXTERNAL_TILE = -1

const FIELD_DENSITY0 = 1
const FIELD_DENSITY1 = 2
const FIELD_ENERGY0 = 3
const FIELD_ENERGY1 = 4
const FIELD_PRESSURE = 5
const FIELD_VISCOSITY = 6
const FIELD_SOUNDSPEED = 7
const FIELD_XVEL0 = 8
const FIELD_XVEL1 = 9
const FIELD_YVEL0 = 10
const FIELD_YVEL1 = 11
const FIELD_VOL_FLUX_X = 12
const FIELD_VOL_FLUX_Y = 13
const FIELD_MASS_FLUX_X = 14
const FIELD_MASS_FLUX_Y = 15
const NUM_FIELDS = 15

const CELL_DATA = 1
const VERTEX_DATA = 2
const X_FACE_DATA = 3
const Y_FACE_DATA = 4

const SOUND = 1
const X_VEL = 2
const Y_VEL = 3
const DIVERG = 4

const g_rect = 1
const g_circ = 2
const g_point = 3

global g_out::IO = stdout

mutable struct ParallelType
    parallel::Bool
    boss::Bool
    max_task::Int
    task::Int
    boss_task::Int
end

const parallel = ParallelType(false, false, 0, 0, 0)

const g_len_max = 500
