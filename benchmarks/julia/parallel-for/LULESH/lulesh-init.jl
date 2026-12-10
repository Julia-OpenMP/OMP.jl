# parallel-for LULESH: port of parallel-for/LULESH/lulesh.h, parallel-for/LULESH/lulesh-init.cc (BSD-3-Clause)

const Index_t = Int32
const Real_t = Float64
const Int_t = Int32

const VolumeError = -1
const QStopError = -2

SQRT(arg::Real_t) = sqrt(arg)
CBRT(arg::Real_t) = ccall((:cbrt, "libm.so.6"), Real_t, (Real_t,), arg) # the C's libm cbrt
FABS(arg::Real_t) = abs(arg)

const XI_M = 0x00007
const XI_M_SYMM = 0x00001
const XI_M_FREE = 0x00002
const XI_M_COMM = 0x00004

const XI_P = 0x00038
const XI_P_SYMM = 0x00008
const XI_P_FREE = 0x00010
const XI_P_COMM = 0x00020

const ETA_M = 0x001c0
const ETA_M_SYMM = 0x00040
const ETA_M_FREE = 0x00080
const ETA_M_COMM = 0x00100

const ETA_P = 0x00e00
const ETA_P_SYMM = 0x00200
const ETA_P_FREE = 0x00400
const ETA_P_COMM = 0x00800

const ZETA_M = 0x07000
const ZETA_M_SYMM = 0x01000
const ZETA_M_FREE = 0x02000
const ZETA_M_COMM = 0x04000

const ZETA_P = 0x38000
const ZETA_P_SYMM = 0x08000
const ZETA_P_FREE = 0x10000
const ZETA_P_COMM = 0x20000

const CACHE_COHERENCE_PAD_REAL = 128 ÷ sizeof(Real_t)

CACHE_ALIGN_REAL(n) = (n + (CACHE_COHERENCE_PAD_REAL - 1)) & ~(CACHE_COHERENCE_PAD_REAL - 1)

# Element and node ids are 1-based; nodelist[:, k] holds the 8 nodes of element k
# (C m_nodelist[8*k + j]).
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
    numReg::Int_t
    cost::Int_t
    regElemSize::Vector{Index_t}
    regNumList::Vector{Index_t}
    regElemlist::Vector{Vector{Index_t}}

    nodelist::Matrix{Index_t}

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
    vnew::Vector{Real_t}
    delv::Vector{Real_t}
    vdov::Vector{Real_t}

    arealg::Vector{Real_t}

    ss::Vector{Real_t}

    elemMass::Vector{Real_t}

    # Cutoffs (treat as constants)
    e_cut::Real_t
    p_cut::Real_t
    q_cut::Real_t
    v_cut::Real_t
    u_cut::Real_t

    # Other constants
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

    dtcourant::Real_t
    dthydro::Real_t
    cycle::Int_t
    dtfixed::Real_t
    time::Real_t
    deltatime::Real_t
    deltatimemultlb::Real_t
    deltatimemultub::Real_t
    dtmax::Real_t
    stoptime::Real_t

    numRanks::Int_t

    colLoc::Index_t
    rowLoc::Index_t
    planeLoc::Index_t
    tp::Index_t

    sizeX::Index_t
    sizeY::Index_t
    sizeZ::Index_t
    numElem::Index_t
    numNode::Index_t

    maxPlaneSize::Index_t
    maxEdgeSize::Index_t

    # OMP hack: 0-based offsets into nodeElemCornerList, of 1-based corners (8*(k-1)+j)
    nodeElemStart::Vector{Index_t}
    nodeElemCornerList::Vector{Index_t}

    rowMin::Index_t
    rowMax::Index_t
    colMin::Index_t
    colMax::Index_t
    planeMin::Index_t
    planeMax::Index_t

    Domain() = new()
end

Base.@kwdef mutable struct cmdLineOpts
    its::Int_t      # -i
    nx::Int_t       # -s
    numReg::Int_t   # -r
    numFiles::Int_t # -f
    showProg::Int_t # -p
    quiet::Int_t    # -q
    viz::Int_t      # -v
    cost::Int_t     # -c
    balance::Int_t  # -b
end

function AllocateNodePersistent(domain::Domain, numNode)
    domain.x = zeros(Real_t, numNode)
    domain.y = zeros(Real_t, numNode)
    domain.z = zeros(Real_t, numNode)

    domain.xd = zeros(Real_t, numNode)
    domain.yd = zeros(Real_t, numNode)
    domain.zd = zeros(Real_t, numNode)

    domain.xdd = zeros(Real_t, numNode)
    domain.ydd = zeros(Real_t, numNode)
    domain.zdd = zeros(Real_t, numNode)

    domain.fx = zeros(Real_t, numNode)
    domain.fy = zeros(Real_t, numNode)
    domain.fz = zeros(Real_t, numNode)

    domain.nodalMass = zeros(Real_t, numNode)
end

function AllocateElemPersistent(domain::Domain, numElem)
    domain.nodelist = zeros(Index_t, 8, numElem)

    domain.lxim = zeros(Index_t, numElem)
    domain.lxip = zeros(Index_t, numElem)
    domain.letam = zeros(Index_t, numElem)
    domain.letap = zeros(Index_t, numElem)
    domain.lzetam = zeros(Index_t, numElem)
    domain.lzetap = zeros(Index_t, numElem)

    domain.elemBC = zeros(Int_t, numElem)

    domain.e = zeros(Real_t, numElem)
    domain.p = zeros(Real_t, numElem)

    domain.q = zeros(Real_t, numElem)
    domain.ql = zeros(Real_t, numElem)
    domain.qq = zeros(Real_t, numElem)

    domain.v = zeros(Real_t, numElem)

    domain.volo = zeros(Real_t, numElem)
    domain.delv = zeros(Real_t, numElem)
    domain.vdov = zeros(Real_t, numElem)

    domain.arealg = zeros(Real_t, numElem)

    domain.ss = zeros(Real_t, numElem)

    domain.elemMass = zeros(Real_t, numElem)

    domain.vnew = zeros(Real_t, numElem)
end

function AllocateGradients(domain::Domain, numElem, allElem)
    domain.delx_xi = Vector{Real_t}(undef, numElem)
    domain.delx_eta = Vector{Real_t}(undef, numElem)
    domain.delx_zeta = Vector{Real_t}(undef, numElem)

    domain.delv_xi = Vector{Real_t}(undef, allElem)
    domain.delv_eta = Vector{Real_t}(undef, allElem)
    domain.delv_zeta = Vector{Real_t}(undef, allElem)
end

function DeallocateGradients(domain::Domain)
    domain.delx_zeta = domain.delx_eta = domain.delx_xi = Real_t[]
    domain.delv_zeta = domain.delv_eta = domain.delv_xi = Real_t[]
end

function AllocateStrains(domain::Domain, numElem)
    domain.dxx = Vector{Real_t}(undef, numElem)
    domain.dyy = Vector{Real_t}(undef, numElem)
    domain.dzz = Vector{Real_t}(undef, numElem)
end

function DeallocateStrains(domain::Domain)
    domain.dzz = domain.dyy = domain.dxx = Real_t[]
end

@inline nodelist(domain::Domain, idx) =
    @inbounds (domain.nodelist[1, idx], domain.nodelist[2, idx], domain.nodelist[3, idx], domain.nodelist[4, idx],
               domain.nodelist[5, idx], domain.nodelist[6, idx], domain.nodelist[7, idx], domain.nodelist[8, idx])

@inline nodeElemCount(domain::Domain, idx) = @inbounds domain.nodeElemStart[idx+1] - domain.nodeElemStart[idx]

function Domain(numRanks, colLoc, rowLoc, planeLoc, nx, tp, nr, balance, cost)
    domain = Domain()
    domain.e_cut = Real_t(1.0e-7)
    domain.p_cut = Real_t(1.0e-7)
    domain.q_cut = Real_t(1.0e-7)
    domain.v_cut = Real_t(1.0e-10)
    domain.u_cut = Real_t(1.0e-7)
    domain.hgcoef = Real_t(3.0)
    domain.ss4o3 = Real_t(4.0) / Real_t(3.0)
    domain.qstop = Real_t(1.0e+12)
    domain.monoq_max_slope = Real_t(1.0)
    domain.monoq_limiter_mult = Real_t(2.0)
    domain.qlc_monoq = Real_t(0.5)
    domain.qqc_monoq = Real_t(2.0) / Real_t(3.0)
    domain.qqc = Real_t(2.0)
    domain.eosvmax = Real_t(1.0e+9)
    domain.eosvmin = Real_t(1.0e-9)
    domain.pmin = Real_t(0.0)
    domain.emin = Real_t(-1.0e+15)
    domain.dvovmax = Real_t(0.1)
    domain.refdens = Real_t(1.0)
    domain.nodeElemStart = Index_t[]
    domain.nodeElemCornerList = Index_t[]
    DeallocateGradients(domain)
    DeallocateStrains(domain)

    edgeElems = Index_t(nx)
    edgeNodes = edgeElems + Index_t(1)
    domain.cost = cost

    domain.tp = tp
    domain.numRanks = numRanks

    domain.colLoc = colLoc
    domain.rowLoc = rowLoc
    domain.planeLoc = planeLoc

    domain.sizeX = edgeElems
    domain.sizeY = edgeElems
    domain.sizeZ = edgeElems
    domain.numElem = edgeElems * edgeElems * edgeElems

    domain.numNode = edgeNodes * edgeNodes * edgeNodes

    domain.regNumList = Vector{Index_t}(undef, domain.numElem)

    AllocateElemPersistent(domain, domain.numElem)

    AllocateNodePersistent(domain, domain.numNode)

    SetupCommBuffers(domain, edgeNodes)

    for i in 1:domain.numElem
        domain.e[i] = Real_t(0.0)
        domain.p[i] = Real_t(0.0)
        domain.q[i] = Real_t(0.0)
        domain.ss[i] = Real_t(0.0)
    end

    # v initializes to 1.0, not 0.0
    for i in 1:domain.numElem
        domain.v[i] = Real_t(1.0)
    end

    for i in 1:domain.numNode
        domain.xd[i] = Real_t(0.0)
        domain.yd[i] = Real_t(0.0)
        domain.zd[i] = Real_t(0.0)
    end

    for i in 1:domain.numNode
        domain.xdd[i] = Real_t(0.0)
        domain.ydd[i] = Real_t(0.0)
        domain.zdd[i] = Real_t(0.0)
    end

    for i in 1:domain.numNode
        domain.nodalMass[i] = Real_t(0.0)
    end

    BuildMesh(domain, nx, edgeNodes, edgeElems)

    SetupThreadSupportStructures(domain)

    CreateRegionIndexSets(domain, nr, balance)

    SetupSymmetryPlanes(domain, edgeNodes)

    SetupElementConnectivities(domain, edgeElems)

    SetupBoundaryConditions(domain, edgeElems)

    domain.dtfixed = Real_t(-1.0e-6) # negative means use courant condition
    domain.stoptime = Real_t(1.0e-2)

    domain.deltatimemultlb = Real_t(1.1)
    domain.deltatimemultub = Real_t(1.2)
    domain.dtcourant = Real_t(1.0e+20)
    domain.dthydro = Real_t(1.0e+20)
    domain.dtmax = Real_t(1.0e-2)
    domain.time = Real_t(0.0)
    domain.cycle = Int_t(0)

    for i in 1:domain.numElem
        elemToNode = nodelist(domain, i)
        x_local = ntuple(lnode -> domain.x[elemToNode[lnode]], Val(8))
        y_local = ntuple(lnode -> domain.y[elemToNode[lnode]], Val(8))
        z_local = ntuple(lnode -> domain.z[elemToNode[lnode]], Val(8))

        volume = CalcElemVolume(x_local, y_local, z_local)
        domain.volo[i] = volume
        domain.elemMass[i] = volume
        for j in 1:8
            idx = elemToNode[j]
            domain.nodalMass[idx] += volume / Real_t(8.0)
        end
    end

    # deposit initial energy, scaled from the 45^3 problem's 3.948746e+7
    ebase = Real_t(3.948746e+7)
    scale = (nx * domain.tp) / Real_t(45.0)
    einit = ebase * scale * scale * scale
    if domain.rowLoc + domain.colLoc + domain.planeLoc == 0
        domain.e[1] = einit
    end
    domain.deltatime = (Real_t(0.5) * CBRT(domain.volo[1])) / sqrt(Real_t(2.0) * einit)

    return domain
end

function BuildMesh(domain::Domain, nx, edgeNodes, edgeElems)
    meshEdgeElems = domain.tp * nx

    nidx = 1
    tz = Real_t(1.125) * Real_t(domain.planeLoc * nx) / Real_t(meshEdgeElems)
    for plane in 0:edgeNodes-1
        ty = Real_t(1.125) * Real_t(domain.rowLoc * nx) / Real_t(meshEdgeElems)
        for row in 0:edgeNodes-1
            tx = Real_t(1.125) * Real_t(domain.colLoc * nx) / Real_t(meshEdgeElems)
            for col in 0:edgeNodes-1
                domain.x[nidx] = tx
                domain.y[nidx] = ty
                domain.z[nidx] = tz
                nidx += 1
                tx = Real_t(1.125) * Real_t(domain.colLoc * nx + col + 1) / Real_t(meshEdgeElems)
            end
            ty = Real_t(1.125) * Real_t(domain.rowLoc * nx + row + 1) / Real_t(meshEdgeElems)
        end
        tz = Real_t(1.125) * Real_t(domain.planeLoc * nx + plane + 1) / Real_t(meshEdgeElems)
    end

    zidx = 1
    nidx = 1
    for plane in 0:edgeElems-1
        for row in 0:edgeElems-1
            for col in 0:edgeElems-1
                localNode = view(domain.nodelist, :, zidx)
                localNode[1] = nidx
                localNode[2] = nidx + 1
                localNode[3] = nidx + edgeNodes + 1
                localNode[4] = nidx + edgeNodes
                localNode[5] = nidx + edgeNodes * edgeNodes
                localNode[6] = nidx + edgeNodes * edgeNodes + 1
                localNode[7] = nidx + edgeNodes * edgeNodes + edgeNodes + 1
                localNode[8] = nidx + edgeNodes * edgeNodes + edgeNodes
                zidx += 1
                nidx += 1
            end
            nidx += 1
        end
        nidx += edgeNodes
    end
end

function SetupThreadSupportStructures(domain::Domain)
    numthreads = omp_get_max_threads()

    if numthreads > 1
        numNode = domain.numNode
        numElem = domain.numElem
        # set up node-centered indexing of elements
        nodeElemCount = Vector{Index_t}(undef, numNode)

        for i in 1:numNode
            nodeElemCount[i] = 0
        end

        for i in 1:numElem
            nl = nodelist(domain, i)
            for j in 1:8
                nodeElemCount[nl[j]] += 1
            end
        end

        domain.nodeElemStart = Vector{Index_t}(undef, numNode + 1)

        domain.nodeElemStart[1] = 0

        for i in 2:numNode+1
            domain.nodeElemStart[i] = domain.nodeElemStart[i-1] + nodeElemCount[i-1]
        end

        domain.nodeElemCornerList = Vector{Index_t}(undef, domain.nodeElemStart[numNode+1])

        for i in 1:numNode
            nodeElemCount[i] = 0
        end

        for i in 1:numElem
            nl = nodelist(domain, i)
            for j in 1:8
                m = nl[j]
                k = (i - 1) * 8 + j
                offset = domain.nodeElemStart[m] + nodeElemCount[m]
                domain.nodeElemCornerList[offset+1] = k
                nodeElemCount[m] += 1
            end
        end

        clSize = domain.nodeElemStart[numNode+1]
        for i in 1:clSize
            clv = domain.nodeElemCornerList[i] - 1
            if (clv < 0) || (clv > numElem * 8)
                print(stderr, "AllocateNodeElemIndexes(): nodeElemCornerList entry out of range!\n")
                exit(-1)
            end
        end
    end
end

function SetupCommBuffers(domain::Domain, edgeNodes)
    # allocate a buffer large enough for nodal ghost data
    maxEdgeSize = max(domain.sizeX, max(domain.sizeY, domain.sizeZ)) + 1
    domain.maxPlaneSize = CACHE_ALIGN_REAL(maxEdgeSize * maxEdgeSize)
    domain.maxEdgeSize = CACHE_ALIGN_REAL(maxEdgeSize)

    # assume communication to 6 neighbors by default
    domain.rowMin = (domain.rowLoc == 0) ? 0 : 1
    domain.rowMax = (domain.rowLoc == domain.tp - 1) ? 0 : 1
    domain.colMin = (domain.colLoc == 0) ? 0 : 1
    domain.colMax = (domain.colLoc == domain.tp - 1) ? 0 : 1
    domain.planeMin = (domain.planeLoc == 0) ? 0 : 1
    domain.planeMax = (domain.planeLoc == domain.tp - 1) ? 0 : 1

    # Boundary nodesets
    domain.symmX = zeros(Index_t, domain.colLoc == 0 ? edgeNodes * edgeNodes : 0)
    domain.symmY = zeros(Index_t, domain.rowLoc == 0 ? edgeNodes * edgeNodes : 0)
    domain.symmZ = zeros(Index_t, domain.planeLoc == 0 ? edgeNodes * edgeNodes : 0)
end

function CreateRegionIndexSets(domain::Domain, nr, balance)
    ccall(:srand, Cvoid, (Cuint,), 0)
    myRank = 0
    domain.numReg = nr
    domain.regElemSize = Vector{Index_t}(undef, domain.numReg)
    domain.regElemlist = Vector{Vector{Index_t}}(undef, domain.numReg)
    nextIndex = 0
    # if we only have one region just fill it; region numbers are the region index plus one
    if domain.numReg == 1
        while nextIndex < domain.numElem
            domain.regNumList[nextIndex+1] = 1
            nextIndex += 1
        end
        domain.regElemSize[1] = 0
    else
        lastReg = -1
        runto = 0
        costDenominator = Int_t(0)
        regBinEnd = Vector{Int_t}(undef, domain.numReg)
        # relative weights of the regions, from the -b flag
        for i in 0:domain.numReg-1
            domain.regElemSize[i+1] = 0
            costDenominator = trunc(Int_t, costDenominator + Float64(i + 1)^Float64(balance))
            regBinEnd[i+1] = costDenominator
        end
        while nextIndex < domain.numElem
            # pick the region
            regionVar = ccall(:rand, Cint, ()) % costDenominator
            i = 0
            while regionVar >= regBinEnd[i+1]
                i += 1
            end
            regionNum = ((i + myRank) % domain.numReg) + 1
            # make sure we don't pick the same region twice in a row
            while regionNum == lastReg
                regionVar = ccall(:rand, Cint, ()) % costDenominator
                i = 0
                while regionVar >= regBinEnd[i+1]
                    i += 1
                end
                regionNum = ((i + myRank) % domain.numReg) + 1
            end
            # pick the bin size of the region and determine the number of elements
            binSize = ccall(:rand, Cint, ()) % 1000
            if binSize < 773
                elements = ccall(:rand, Cint, ()) % 15 + 1
            elseif binSize < 937
                elements = ccall(:rand, Cint, ()) % 16 + 16
            elseif binSize < 970
                elements = ccall(:rand, Cint, ()) % 32 + 32
            elseif binSize < 974
                elements = ccall(:rand, Cint, ()) % 64 + 64
            elseif binSize < 978
                elements = ccall(:rand, Cint, ()) % 128 + 128
            elseif binSize < 981
                elements = ccall(:rand, Cint, ()) % 256 + 256
            else
                elements = ccall(:rand, Cint, ()) % 1537 + 512
            end
            runto = elements + nextIndex
            # store the elements; stop if we hit the end before we run out of elements
            while nextIndex < runto && nextIndex < domain.numElem
                domain.regNumList[nextIndex+1] = regionNum
                nextIndex += 1
            end
            lastReg = regionNum
        end
    end
    # convert regNumList to region index sets: count, allocate, fill
    for i in 1:domain.numElem
        r = domain.regNumList[i]
        domain.regElemSize[r] += 1
    end
    for i in 1:domain.numReg
        domain.regElemlist[i] = Vector{Index_t}(undef, domain.regElemSize[i])
        domain.regElemSize[i] = 0
    end
    for i in 1:domain.numElem
        r = domain.regNumList[i]
        regndx = domain.regElemSize[r] += 1
        domain.regElemlist[r][regndx] = i
    end
end

function SetupSymmetryPlanes(domain::Domain, edgeNodes)
    nidx = 1
    for i in 0:edgeNodes-1
        planeInc = i * edgeNodes * edgeNodes
        rowInc = i * edgeNodes
        for j in 0:edgeNodes-1
            if domain.planeLoc == 0
                domain.symmZ[nidx] = rowInc + j + 1
            end
            if domain.rowLoc == 0
                domain.symmY[nidx] = planeInc + j + 1
            end
            if domain.colLoc == 0
                domain.symmX[nidx] = planeInc + j * edgeNodes + 1
            end
            nidx += 1
        end
    end
end

function SetupElementConnectivities(domain::Domain, edgeElems)
    numElem = domain.numElem
    domain.lxim[1] = 1
    for i in 2:numElem
        domain.lxim[i] = i - 1
        domain.lxip[i-1] = i
    end
    domain.lxip[numElem] = numElem

    for i in 1:edgeElems
        domain.letam[i] = i
        domain.letap[numElem-edgeElems+i] = numElem - edgeElems + i
    end
    for i in edgeElems+1:numElem
        domain.letam[i] = i - edgeElems
        domain.letap[i-edgeElems] = i
    end

    for i in 1:edgeElems*edgeElems
        domain.lzetam[i] = i
        domain.lzetap[numElem-edgeElems*edgeElems+i] = numElem - edgeElems * edgeElems + i
    end
    for i in edgeElems*edgeElems+1:numElem
        domain.lzetam[i] = i - edgeElems * edgeElems
        domain.lzetap[i-edgeElems*edgeElems] = i
    end
end

function SetupBoundaryConditions(domain::Domain, edgeElems)
    numElem = domain.numElem
    ghostIdx = Vector{Index_t}(undef, 6) # 0-based offsets to ghost locations

    for i in 1:numElem
        domain.elemBC[i] = Int_t(0)
    end

    for i in 1:6
        ghostIdx[i] = typemin(Index_t)
    end

    pidx = numElem
    if domain.planeMin != 0
        ghostIdx[1] = pidx
        pidx += domain.sizeX * domain.sizeY
    end

    if domain.planeMax != 0
        ghostIdx[2] = pidx
        pidx += domain.sizeX * domain.sizeY
    end

    if domain.rowMin != 0
        ghostIdx[3] = pidx
        pidx += domain.sizeX * domain.sizeZ
    end

    if domain.rowMax != 0
        ghostIdx[4] = pidx
        pidx += domain.sizeX * domain.sizeZ
    end

    if domain.colMin != 0
        ghostIdx[5] = pidx
        pidx += domain.sizeY * domain.sizeZ
    end

    if domain.colMax != 0
        ghostIdx[6] = pidx
    end

    # symmetry plane or free surface BCs
    for i in 0:edgeElems-1
        planeInc = i * edgeElems * edgeElems
        rowInc = i * edgeElems
        for j in 0:edgeElems-1
            if domain.planeLoc == 0
                domain.elemBC[rowInc+j+1] |= ZETA_M_SYMM
            else
                domain.elemBC[rowInc+j+1] |= ZETA_M_COMM
                domain.lzetam[rowInc+j+1] = ghostIdx[1] + rowInc + j + 1
            end

            if domain.planeLoc == domain.tp - 1
                domain.elemBC[rowInc+j+numElem-edgeElems*edgeElems+1] |= ZETA_P_FREE
            else
                domain.elemBC[rowInc+j+numElem-edgeElems*edgeElems+1] |= ZETA_P_COMM
                domain.lzetap[rowInc+j+numElem-edgeElems*edgeElems+1] = ghostIdx[2] + rowInc + j + 1
            end

            if domain.rowLoc == 0
                domain.elemBC[planeInc+j+1] |= ETA_M_SYMM
            else
                domain.elemBC[planeInc+j+1] |= ETA_M_COMM
                domain.letam[planeInc+j+1] = ghostIdx[3] + rowInc + j + 1
            end

            if domain.rowLoc == domain.tp - 1
                domain.elemBC[planeInc+j+edgeElems*edgeElems-edgeElems+1] |= ETA_P_FREE
            else
                domain.elemBC[planeInc+j+edgeElems*edgeElems-edgeElems+1] |= ETA_P_COMM
                domain.letap[planeInc+j+edgeElems*edgeElems-edgeElems+1] = ghostIdx[4] + rowInc + j + 1
            end

            if domain.colLoc == 0
                domain.elemBC[planeInc+j*edgeElems+1] |= XI_M_SYMM
            else
                domain.elemBC[planeInc+j*edgeElems+1] |= XI_M_COMM
                domain.lxim[planeInc+j*edgeElems+1] = ghostIdx[5] + rowInc + j + 1
            end

            if domain.colLoc == domain.tp - 1
                domain.elemBC[planeInc+j*edgeElems+edgeElems-1+1] |= XI_P_FREE
            else
                domain.elemBC[planeInc+j*edgeElems+edgeElems-1+1] |= XI_P_COMM
                domain.lxip[planeInc+j*edgeElems+edgeElems-1+1] = ghostIdx[6] + rowInc + j + 1
            end
        end
    end
end

function InitMeshDecomp(numRanks, myRank)
    # assume cube processor layout for now
    testProcs = trunc(Int_t, CBRT(Real_t(numRanks)) + 0.5)
    if testProcs * testProcs * testProcs != numRanks
        print("Num processors must be a cube of an integer (1, 8, 27, ...)\n")
        exit(-1)
    end

    dx = testProcs
    dy = testProcs
    dz = testProcs

    if dx * dy * dz != numRanks
        print("error -- must have as many domains as procs\n")
        exit(-1)
    end
    remainder = dx * dy * dz % numRanks
    if myRank < remainder
        myDom = myRank * (1 + (dx * dy * dz ÷ numRanks))
    else
        myDom = remainder * (1 + (dx * dy * dz ÷ numRanks)) + (myRank - remainder) * (dx * dy * dz ÷ numRanks)
    end

    col = myDom % dx
    row = (myDom ÷ dx) % dy
    plane = myDom ÷ (dx * dy)
    side = testProcs

    return col, row, plane, side
end
