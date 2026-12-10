# BOTS floorplan: port of bots/omp-tasks/floorplan/floorplan.c (GPL-2.0-or-later)
include(joinpath(@__DIR__, "..", "common", "bots.jl"))

const ROWS = 64
const COLS = 64
const DMAX = 64

# cell ids and board coordinates are 0-based as in the C
struct Cell
    n::Cint
    alt::Cint  # coor *alt: offset in `alts`, alt[k][0], alt[k][1] -> alts[alt+k+1][1], alts[alt+k+1][2]
    top::Cint
    bot::Cint
    lhs::Cint
    rhs::Cint
    left::Cint
    above::Cint
    next::Cint
end

global alts::Vector{NTuple{2,Cint}} = NTuple{2,Cint}[]

# Boards and cell arrays are pointers, as in the C; the global ones point to Julia arrays.
# char [ROWS][COLS], board[i][j] at board + i*COLS + j (a COLS x ROWS Matrix{Int8})
const ibrd = Ptr{Int8}
@inline brd(board::ibrd, i, j) = board + (i * COLS + j)
copy_board!(dst::ibrd, src::ibrd) = unsafe_copyto!(dst, src, ROWS * COLS)

@inline cell(cells::Ptr{Cell}, id) = unsafe_load(cells, id + 1)
copy_cells!(dst::Ptr{Cell}, src::Ptr{Cell}) = unsafe_copyto!(dst, src, N + 1)

# The C's stack arrays of a task or call (board, VLA of N+1 cells): one malloc'd frame,
# freed at the end of the task or call
new_frame() = Libc.malloc(ROWS * COLS + (N + 1) * sizeof(Cell))
frame_board(frame::Ptr{Cvoid}) = ibrd(frame)
frame_cells(frame::Ptr{Cvoid}) = Ptr{Cell}(frame + ROWS * COLS)

global solution::Cint = -1
global gcells::Vector{Cell} = Cell[]
global MIN_AREA::Cint = 0
const BEST_BOARD = Matrix{Int8}(undef, COLS, ROWS)
global MIN_FOOTPRINT::NTuple{2,Cint} = (0, 0)
global N::Cint = 0

function starts(id::Cint, shape::Int, NWS::Matrix{Cint}, cells::Ptr{Cell})::Cint
    @inbounds begin
        rows, cols = alts[cell(cells, id).alt+shape+1]
        left = cell(cells, id).left
        above = cell(cells, id).above
        if left >= 0 && above >= 0
            top = cell(cells, above).bot + Cint(1)
            lhs = cell(cells, left).rhs + Cint(1)
            bot = top + rows
            rhs = lhs + cols
            if top <= cell(cells, left).bot && bot >= cell(cells, left).top &&
               lhs <= cell(cells, above).rhs && rhs >= cell(cells, above).lhs
                n = Cint(1)
                NWS[1, 1] = top
                NWS[2, 1] = lhs
            else
                n = Cint(0)
            end
        elseif left >= 0
            top = max(cell(cells, left).top - rows + Cint(1), Cint(0))
            bot = min(cell(cells, left).bot, Cint(ROWS))
            n = bot - top + Cint(1)
            for i in 0:n-1
                NWS[1, i+1] = i + top
                NWS[2, i+1] = cell(cells, left).rhs + Cint(1)
            end
        else
            lhs = max(cell(cells, above).lhs - cols + Cint(1), Cint(0))
            rhs = min(cell(cells, above).rhs, Cint(COLS))
            n = rhs - lhs + Cint(1)
            for i in 0:n-1
                NWS[1, i+1] = cell(cells, above).bot + Cint(1)
                NWS[2, i+1] = i + lhs
            end
        end
    end
    return n
end

function lay_down(id::Cint, board::ibrd, cells::Ptr{Cell})::Bool
    @inbounds begin
        top = cell(cells, id).top
        bot = cell(cells, id).bot
        lhs = cell(cells, id).lhs
        rhs = cell(cells, id).rhs
        for i in top:bot, j in lhs:rhs
            if unsafe_load(brd(board, i, j)) == 0
                unsafe_store!(brd(board, i, j), id % Int8)
            else
                return false
            end
        end
    end
    return true
end

# cells[id].top/bot/lhs/rhs: extent of shape i of cell id at NW corner NWS[j]
@inline function set_extent!(cells::Ptr{Cell}, id::Cint, i::Int, NWS::Matrix{Cint}, j::Int)
    @inbounds begin
        c = cell(cells, id)
        top = NWS[1, j+1]
        lhs = NWS[2, j+1]
        rows, cols = alts[c.alt+i+1]
        unsafe_store!(cells, Cell(c.n, c.alt, top, top + rows - Cint(1), lhs, lhs + cols - Cint(1),
                                  c.left, c.above, c.next), id + 1)
    end
end

# fscanf(file, "%d", &var), exiting at EOF
function read_integer(file::IO)::Cint
    while !eof(file) && isspace(Char(peek(file)))
        read(file, UInt8)
    end
    if eof(file)
        @bots_message(" Bogus input file\n")
        exit(-1)
    end
    s = UInt8[read(file, UInt8)]
    while !eof(file) && isdigit(Char(peek(file)))
        push!(s, read(file, UInt8))
    end
    return parse(Cint, String(s))
end

function read_inputs(inputFile::IO)
    n = read_integer(inputFile)
    global N = n
    cells = Vector{Cell}(undef, n + 1)
    global alts = NTuple{2,Cint}[]
    cells[1] = Cell(0, 0, 0, 0, -1, -1, 0, 0, 0)
    for i in 1:n
        cn = read_integer(inputFile)
        alt = length(alts)
        for j in 1:cn
            push!(alts, (read_integer(inputFile), read_integer(inputFile)))
        end
        left = read_integer(inputFile)
        above = read_integer(inputFile)
        next = read_integer(inputFile)
        cells[i+1] = Cell(cn, alt, 0, 0, 0, 0, left, above, next)
    end
    global gcells = cells
    if !eof(inputFile)
        global solution = read_integer(inputFile)
    end
end

function write_outputs()
    @bots_message("Minimum area = %d\n\n", MIN_AREA)
    for i in 0:MIN_FOOTPRINT[1]-1
        for j in 0:MIN_FOOTPRINT[2]-1
            if BEST_BOARD[j+1, i+1] == 0
                @bots_message(" ")
            else
                @bots_message("%c", 'A' + BEST_BOARD[j+1, i+1] - 1)
            end
        end
        @bots_message("\n")
    end
end

@static if BOTS_CUTOFF === :manual
    function add_cell_ser(id::Cint, FOOTPRINT::NTuple{2,Cint}, BOARD::ibrd, CELLS::Ptr{Cell})::Cint
        frame = new_frame()
        board = frame_board(frame)
        NWS = Matrix{Cint}(undef, 2, DMAX)
        nn2 = Cint(0)
        for i in 0:cell(CELLS, id).n-1
            nn = starts(id, i, NWS, CELLS)
            nn2 += nn
            for j in 0:nn-1
                cells = CELLS
                set_extent!(cells, id, i, NWS, j)
                copy_board!(board, BOARD)
                lay_down(id, board, cells) || continue
                footprint = (max(FOOTPRINT[1], cell(cells, id).bot + Cint(1)), max(FOOTPRINT[2], cell(cells, id).rhs + Cint(1)))
                area = footprint[1] * footprint[2]
                if cell(cells, id).next == 0
                    if area < MIN_AREA
                        @pragma "omp critical" begin
                            if area < MIN_AREA
                                global MIN_AREA = area
                                global MIN_FOOTPRINT = footprint
                                copy_board!(pointer(BEST_BOARD), board)
                            end
                        end
                    end
                elseif area < MIN_AREA
                    @pragma "omp atomic" nn2 += add_cell_ser(cell(cells, id).next, footprint, board, cells)
                end
            end
        end
        Libc.free(frame)
        return nn2
    end
end

# NWS is allocated per shape: firstprivate(NWS) copies the binding, the C copies the array
@static if BOTS_CUTOFF === :if
    function add_cell(id::Cint, FOOTPRINT::NTuple{2,Cint}, BOARD::ibrd, CELLS::Ptr{Cell}, level::Int)::Cint
        local nnc::Cint = 0
        nnl = Cint(0)
        for i in 0:cell(CELLS, id).n-1
            NWS = Matrix{Cint}(undef, 2, DMAX)
            nn = starts(id, i, NWS, CELLS)
            nnl += nn
            for j in 0:nn-1
                @pragma """omp task untied private(board, footprint, area) firstprivate(NWS, i, j, id, nn, level)
                           shared(FOOTPRINT, BOARD, CELLS, MIN_AREA, MIN_FOOTPRINT, N, BEST_BOARD, nnc, bots_verbose_mode)
                           if(level < bots_cutoff_value)""" begin
                    frame = new_frame()
                    cells = frame_cells(frame)
                    copy_cells!(cells, CELLS)
                    set_extent!(cells, id, i, NWS, j)
                    board = frame_board(frame)
                    copy_board!(board, BOARD)
                    if lay_down(id, board, cells)
                        footprint = (max(FOOTPRINT[1], cell(cells, id).bot + Cint(1)), max(FOOTPRINT[2], cell(cells, id).rhs + Cint(1)))
                        area = footprint[1] * footprint[2]
                        if cell(cells, id).next == 0
                            if area < MIN_AREA
                                @pragma "omp critical" begin
                                    if area < MIN_AREA
                                        global MIN_AREA = area
                                        global MIN_FOOTPRINT = footprint
                                        copy_board!(pointer(BEST_BOARD), board)
                                    end
                                end
                            end
                        elseif area < MIN_AREA
                            @pragma "omp atomic" nnc += add_cell(cell(cells, id).next, footprint, board, cells, level + 1)
                        end
                    end
                    Libc.free(frame)
                end
            end
        end
        @pragma "omp taskwait"
        return nnc + nnl
    end
elseif BOTS_CUTOFF === :final
    function add_cell(id::Cint, FOOTPRINT::NTuple{2,Cint}, BOARD::ibrd, CELLS::Ptr{Cell}, level::Int)::Cint
        local nnc::Cint = 0
        nnl = Cint(0)
        for i in 0:cell(CELLS, id).n-1
            NWS = Matrix{Cint}(undef, 2, DMAX)
            nn = starts(id, i, NWS, CELLS)
            nnl += nn
            for j in 0:nn-1
                @pragma """omp task untied private(footprint, area) firstprivate(NWS, i, j, id, nn, level, bots_cutoff_value)
                           shared(FOOTPRINT, BOARD, CELLS, MIN_AREA, MIN_FOOTPRINT, N, BEST_BOARD, nnc, bots_verbose_mode)
                           final(level >= bots_cutoff_value) mergeable""" begin
                    frame = new_frame()
                    board = frame_board(frame)
                    if omp_in_final() != 0 && level > bots_cutoff_value
                        cells = CELLS
                    else
                        cells = frame_cells(frame)
                        copy_cells!(cells, CELLS)
                    end
                    set_extent!(cells, id, i, NWS, j)
                    copy_board!(board, BOARD)
                    if lay_down(id, board, cells)
                        footprint = (max(FOOTPRINT[1], cell(cells, id).bot + Cint(1)), max(FOOTPRINT[2], cell(cells, id).rhs + Cint(1)))
                        area = footprint[1] * footprint[2]
                        if cell(cells, id).next == 0
                            if area < MIN_AREA
                                @pragma "omp critical" begin
                                    if area < MIN_AREA
                                        global MIN_AREA = area
                                        global MIN_FOOTPRINT = footprint
                                        copy_board!(pointer(BEST_BOARD), board)
                                    end
                                end
                            end
                        elseif area < MIN_AREA
                            @pragma "omp atomic" nnc += add_cell(cell(cells, id).next, footprint, board, cells, level + 1)
                        end
                    end
                    Libc.free(frame)
                end
            end
        end
        @pragma "omp taskwait"
        return nnc + nnl
    end
elseif BOTS_CUTOFF === :manual
    function add_cell(id::Cint, FOOTPRINT::NTuple{2,Cint}, BOARD::ibrd, CELLS::Ptr{Cell}, level::Int)::Cint
        local nnc::Cint = 0
        nnl = Cint(0)
        for i in 0:cell(CELLS, id).n-1
            NWS = Matrix{Cint}(undef, 2, DMAX)
            nn = starts(id, i, NWS, CELLS)
            nnl += nn
            for j in 0:nn-1
                @pragma """omp task untied private(board, footprint, area) firstprivate(NWS, i, j, id, nn, level, bots_cutoff_value)
                           shared(nnc) shared(FOOTPRINT, BOARD, CELLS, MIN_AREA, MIN_FOOTPRINT, N, BEST_BOARD, bots_verbose_mode)""" begin
                    frame = new_frame()
                    cells = frame_cells(frame)
                    copy_cells!(cells, CELLS)
                    set_extent!(cells, id, i, NWS, j)
                    board = frame_board(frame)
                    copy_board!(board, BOARD)
                    if lay_down(id, board, cells)
                        footprint = (max(FOOTPRINT[1], cell(cells, id).bot + Cint(1)), max(FOOTPRINT[2], cell(cells, id).rhs + Cint(1)))
                        area = footprint[1] * footprint[2]
                        if cell(cells, id).next == 0
                            if area < MIN_AREA
                                @pragma "omp critical" begin
                                    if area < MIN_AREA
                                        global MIN_AREA = area
                                        global MIN_FOOTPRINT = footprint
                                        copy_board!(pointer(BEST_BOARD), board)
                                    end
                                end
                            end
                        elseif area < MIN_AREA
                            if level + 1 < bots_cutoff_value
                                @pragma "omp atomic" nnc += add_cell(cell(cells, id).next, footprint, board, cells, level + 1)
                            else
                                @pragma "omp atomic" nnc += add_cell_ser(cell(cells, id).next, footprint, board, cells)
                            end
                        end
                    end
                    Libc.free(frame)
                end
            end
        end
        @pragma "omp taskwait"
        return nnc + nnl
    end
else
    function add_cell(id::Cint, FOOTPRINT::NTuple{2,Cint}, BOARD::ibrd, CELLS::Ptr{Cell})::Cint
        local nnc::Cint = 0
        nnl = Cint(0)
        for i in 0:cell(CELLS, id).n-1
            NWS = Matrix{Cint}(undef, 2, DMAX)
            nn = starts(id, i, NWS, CELLS)
            nnl += nn
            for j in 0:nn-1
                @pragma """omp task untied private(board, footprint, area) firstprivate(NWS, i, j, id, nn)
                           shared(FOOTPRINT, BOARD, CELLS, MIN_AREA, MIN_FOOTPRINT, N, BEST_BOARD, nnc, bots_verbose_mode)""" begin
                    frame = new_frame()
                    cells = frame_cells(frame)
                    copy_cells!(cells, CELLS)
                    set_extent!(cells, id, i, NWS, j)
                    board = frame_board(frame)
                    copy_board!(board, BOARD)
                    if lay_down(id, board, cells)
                        footprint = (max(FOOTPRINT[1], cell(cells, id).bot + Cint(1)), max(FOOTPRINT[2], cell(cells, id).rhs + Cint(1)))
                        area = footprint[1] * footprint[2]
                        if cell(cells, id).next == 0
                            if area < MIN_AREA
                                @pragma "omp critical" begin
                                    if area < MIN_AREA
                                        global MIN_AREA = area
                                        global MIN_FOOTPRINT = footprint
                                        copy_board!(pointer(BEST_BOARD), board)
                                    end
                                end
                            end
                        elseif area < MIN_AREA
                            @pragma "omp atomic" nnc += add_cell(cell(cells, id).next, footprint, board, cells)
                        end
                    end
                    Libc.free(frame)
                end
            end
        end
        @pragma "omp taskwait"
        return nnc + nnl
    end
end

const board = zeros(Int8, COLS, ROWS)

function floorplan_init(filename::String)
    if !isfile(filename)
        @bots_message("Couldn't open %s file for reading\n", filename)
        exit(1)
    end
    read_inputs(open(filename))
    global MIN_AREA = ROWS * COLS
    fill!(board, 0)
end

function compute_floorplan()
    footprint = (Cint(0), Cint(0))
    @bots_message("Computing floorplan ")
    @pragma "omp parallel" begin
        @pragma "omp single" begin
            @static if BOTS_CUTOFF === :none
                global bots_number_of_tasks = add_cell(Cint(1), footprint, pointer(board), pointer(gcells)) % UInt64
            else
                global bots_number_of_tasks = add_cell(Cint(1), footprint, pointer(board), pointer(gcells), 0) % UInt64
            end
        end
    end
    @bots_message(" completed!\n")
end

floorplan_end() = write_outputs()

function floorplan_verify()
    solution != -1 || return BOTS_RESULT_NA
    return MIN_AREA == solution ? BOTS_RESULT_SUCCESSFUL : BOTS_RESULT_UNSUCCESSFUL
end

main(args) = bots_main(args; name = "Floorplan",
    parameters = () -> bots_arg_file,
    arg_file = "Cell description file (mandatory)",
    cutoff_default = 5,
    kernel_init = () -> floorplan_init(bots_arg_file),
    kernel = compute_floorplan,
    kernel_fini = floorplan_end,
    check = floorplan_verify)

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
