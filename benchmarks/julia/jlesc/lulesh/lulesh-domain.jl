# jlesc lulesh: port of jlesc/openmp/lulesh/lulesh.h (BSD-3-Clause)

const Real_t = Float64
const Index_t = Int32
const Int_t = Int32

# Boundary conditions: 2 BCs on each of 6 hexahedral faces (12 bits)
const XI_M        = Int_t(0x00007)
const XI_M_SYMM   = Int_t(0x00001)
const XI_M_FREE   = Int_t(0x00002)
const XI_M_COMM   = Int_t(0x00004)

const XI_P        = Int_t(0x00038)
const XI_P_SYMM   = Int_t(0x00008)
const XI_P_FREE   = Int_t(0x00010)
const XI_P_COMM   = Int_t(0x00020)

const ETA_M       = Int_t(0x001c0)
const ETA_M_SYMM  = Int_t(0x00040)
const ETA_M_FREE  = Int_t(0x00080)
const ETA_M_COMM  = Int_t(0x00100)

const ETA_P       = Int_t(0x00e00)
const ETA_P_SYMM  = Int_t(0x00200)
const ETA_P_FREE  = Int_t(0x00400)
const ETA_P_COMM  = Int_t(0x00800)

const ZETA_M      = Int_t(0x07000)
const ZETA_M_SYMM = Int_t(0x01000)
const ZETA_M_FREE = Int_t(0x02000)
const ZETA_M_COMM = Int_t(0x04000)

const ZETA_P      = Int_t(0x38000)
const ZETA_P_SYMM = Int_t(0x08000)
const ZETA_P_FREE = Int_t(0x10000)
const ZETA_P_COMM = Int_t(0x20000)

const CACHE_COHERENCE_PAD_REAL = 128 ÷ sizeof(Real_t)

CACHE_ALIGN_REAL(n) = (n + (CACHE_COHERENCE_PAD_REAL - 1)) & ~(CACHE_COHERENCE_PAD_REAL - 1)

# Index arrays hold 1-based (Julia) node/element indices.
mutable struct Domain
    # Node-centered
    x::Vector{Real_t}
    y::Vector{Real_t}
    z::Vector{Real_t}
    xd::Vector{Real_t}
    yd::Vector{Real_t}
    zd::Vector{Real_t}
    xdd::Vector{Real_t}
    ydd::Vector{Real_t}
    zdd::Vector{Real_t}
    fx::Vector{Real_t}
    fy::Vector{Real_t}
    fz::Vector{Real_t}
    nodalMass::Vector{Real_t}
    symmX::Vector{Index_t}
    symmY::Vector{Index_t}
    symmZ::Vector{Index_t}

    # Element-centered
    numReg::Int
    cost::Int
    regElemSize::Vector{Index_t}
    regNumList::Vector{Index_t}
    regElemlist::Vector{Vector{Index_t}}
    nodelist::Vector{Index_t}
    lxim::Vector{Index_t}
    lxip::Vector{Index_t}
    letam::Vector{Index_t}
    letap::Vector{Index_t}
    lzetam::Vector{Index_t}
    lzetap::Vector{Index_t}
    elemBC::Vector{Int_t}
    dxx::Vector{Real_t}
    dyy::Vector{Real_t}
    dzz::Vector{Real_t}
    delv_xi::Vector{Real_t}
    delv_eta::Vector{Real_t}
    delv_zeta::Vector{Real_t}
    delx_xi::Vector{Real_t}
    delx_eta::Vector{Real_t}
    delx_zeta::Vector{Real_t}
    e::Vector{Real_t}
    p::Vector{Real_t}
    q::Vector{Real_t}
    ql::Vector{Real_t}
    qq::Vector{Real_t}
    v::Vector{Real_t}
    volo::Vector{Real_t}
    delv::Vector{Real_t}
    vdov::Vector{Real_t}
    arealg::Vector{Real_t}
    ss::Vector{Real_t}
    elemMass::Vector{Real_t}
    elemRep::Vector{Index_t}
    elemElem::Vector{Index_t}

    # Cutoffs and other constants
    e_cut::Real_t
    p_cut::Real_t
    q_cut::Real_t
    v_cut::Real_t
    u_cut::Real_t
    hgcoef::Real_t
    ss4o3::Real_t
    qstop::Real_t
    monoq_max_slope::Real_t
    monoq_limiter_mult::Real_t
    qlc_monoq::Real_t
    qqc_monoq::Real_t
    qqc::Real_t
    eosvmax::Real_t
    eosvmin::Real_t
    pmin::Real_t
    emin::Real_t
    dvovmax::Real_t
    refdens::Real_t

    # Timestep, simulation time and cycle
    dtcourant::Real_t
    dthydro::Real_t
    cycle::Int
    dtfixed::Real_t
    time::Real_t
    deltatime::Real_t
    deltatimemultlb::Real_t
    deltatimemultub::Real_t
    dtmax::Real_t
    stoptime::Real_t

    numRanks::Int
    colLoc::Int
    rowLoc::Int
    planeLoc::Int
    tp::Int
    sizeX::Int
    sizeY::Int
    sizeZ::Int
    numElem::Int
    numNode::Int
    maxPlaneSize::Int
    maxEdgeSize::Int

    nodeElemStart::Vector{Index_t}
    nodeElemCornerList::Vector{Index_t}

    rowMin::Int
    rowMax::Int
    colMin::Int
    colMax::Int
    planeMin::Int
    planeMax::Int

    Domain() = new()
end

function AllocateNodePersistent(d::Domain, numNode)
    d.x = zeros(Real_t, numNode)
    d.y = zeros(Real_t, numNode)
    d.z = zeros(Real_t, numNode)

    d.xd = zeros(Real_t, numNode)
    d.yd = zeros(Real_t, numNode)
    d.zd = zeros(Real_t, numNode)

    d.xdd = zeros(Real_t, numNode)
    d.ydd = zeros(Real_t, numNode)
    d.zdd = zeros(Real_t, numNode)

    d.fx = zeros(Real_t, numNode)
    d.fy = zeros(Real_t, numNode)
    d.fz = zeros(Real_t, numNode)

    d.nodalMass = zeros(Real_t, numNode)
end

function AllocateElemPersistent(d::Domain, numElem)
    d.nodelist = zeros(Index_t, 8 * numElem)

    d.lxim = zeros(Index_t, numElem)
    d.lxip = zeros(Index_t, numElem)
    d.letam = zeros(Index_t, numElem)
    d.letap = zeros(Index_t, numElem)
    d.lzetam = zeros(Index_t, numElem)
    d.lzetap = zeros(Index_t, numElem)

    d.elemBC = zeros(Int_t, numElem)

    d.e = zeros(Real_t, numElem)
    d.p = zeros(Real_t, numElem)

    d.q = zeros(Real_t, numElem)
    d.ql = zeros(Real_t, numElem)
    d.qq = zeros(Real_t, numElem)

    d.v = zeros(Real_t, numElem)

    d.volo = zeros(Real_t, numElem)
    d.delv = zeros(Real_t, numElem)
    d.vdov = zeros(Real_t, numElem)

    d.arealg = zeros(Real_t, numElem)

    d.ss = zeros(Real_t, numElem)

    d.elemMass = zeros(Real_t, numElem)

    d.elemRep = zeros(Index_t, numElem)

    d.elemElem = zeros(Index_t, numElem)
end

function AllocateGradients(d::Domain, numElem, allElem)
    # Position gradients
    d.delx_xi = zeros(Real_t, numElem)
    d.delx_eta = zeros(Real_t, numElem)
    d.delx_zeta = zeros(Real_t, numElem)

    # Velocity gradients
    d.delv_xi = zeros(Real_t, allElem)
    d.delv_eta = zeros(Real_t, allElem)
    d.delv_zeta = zeros(Real_t, allElem)
end

function AllocateStrains(d::Domain, numElem)
    d.dxx = zeros(Real_t, numElem)
    d.dyy = zeros(Real_t, numElem)
    d.dzz = zeros(Real_t, numElem)
end

Base.@kwdef mutable struct CmdLineOpts
    its::Int = 0           # -i
    nx::Int = 0            # -s
    numReg::Int = 0        # -r
    numFiles::Int = 0      # -f
    showProg::Int = 0      # -p
    quiet::Int = 0         # -q
    viz::Int = 0           # -v
    cost::Int = 0          # -c
    balance::Int = 0       # -b
    iteration_cap::Int = 0 # -z
    nb::Int = 0            # -nb
    unroll::Int = 0        # -u
end
