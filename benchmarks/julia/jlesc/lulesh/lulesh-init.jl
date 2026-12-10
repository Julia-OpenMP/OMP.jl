# jlesc lulesh: port of jlesc/openmp/lulesh/lulesh-init.cc (BSD-3-Clause)

function Domain(numRanks, colLoc, rowLoc, planeLoc, nx, tp, nr, balance, cost)
    d = Domain()
    d.e_cut = Real_t(1.0e-7)
    d.p_cut = Real_t(1.0e-7)
    d.q_cut = Real_t(1.0e-7)
    d.v_cut = Real_t(1.0e-10)
    d.u_cut = Real_t(1.0e-7)
    d.hgcoef = Real_t(3.0)
    d.ss4o3 = Real_t(4.0) / Real_t(3.0)
    d.qstop = Real_t(1.0e+12)
    d.monoq_max_slope = Real_t(1.0)
    d.monoq_limiter_mult = Real_t(2.0)
    d.qlc_monoq = Real_t(0.5)
    d.qqc_monoq = Real_t(2.0) / Real_t(3.0)
    d.qqc = Real_t(2.0)
    d.eosvmax = Real_t(1.0e+9)
    d.eosvmin = Real_t(1.0e-9)
    d.pmin = Real_t(0.0)
    d.emin = Real_t(-1.0e+15)
    d.dvovmax = Real_t(0.1)
    d.refdens = Real_t(1.0)

    edgeElems = nx
    edgeNodes = edgeElems + 1
    d.cost = cost

    d.tp = tp
    d.numRanks = numRanks

    # construct a uniform box for this processor
    d.colLoc = colLoc
    d.rowLoc = rowLoc
    d.planeLoc = planeLoc

    d.sizeX = edgeElems
    d.sizeY = edgeElems
    d.sizeZ = edgeElems
    d.numElem = edgeElems * edgeElems * edgeElems
    d.numNode = edgeNodes * edgeNodes * edgeNodes

    d.regNumList = Vector{Index_t}(undef, d.numElem)

    AllocateElemPersistent(d, d.numElem)
    AllocateNodePersistent(d, d.numNode)

    SetupCommBuffers(d, edgeNodes)

    # Basic field initialization
    fill!(d.e, Real_t(0.0))
    fill!(d.p, Real_t(0.0))
    fill!(d.q, Real_t(0.0))
    fill!(d.ss, Real_t(0.0))

    # v initializes to 1.0, not 0.0
    fill!(d.v, Real_t(1.0))

    fill!(d.xd, Real_t(0.0))
    fill!(d.yd, Real_t(0.0))
    fill!(d.zd, Real_t(0.0))

    fill!(d.xdd, Real_t(0.0))
    fill!(d.ydd, Real_t(0.0))
    fill!(d.zdd, Real_t(0.0))

    fill!(d.nodalMass, Real_t(0.0))

    BuildMesh(d, nx, edgeNodes, edgeElems)

    SetupThreadSupportStructures(d)

    CreateRegionIndexSets(d, nr, balance)

    SetupSymmetryPlanes(d, edgeNodes)

    SetupElementConnectivities(d, edgeElems)

    SetupBoundaryConditions(d, edgeElems)

    d.dtfixed = Real_t(-1.0e-6) # negative means use courant condition
    d.stoptime = Real_t(1.0e-2)

    # Initial conditions
    d.deltatimemultlb = Real_t(1.1)
    d.deltatimemultub = Real_t(1.2)
    d.dtcourant = Real_t(1.0e+20)
    d.dthydro = Real_t(1.0e+20)
    d.dtmax = Real_t(1.0e-2)
    d.time = Real_t(0.0)
    d.cycle = 0

    # initialize field data
    for i in 1:d.numElem
        nd = load8(d.nodelist, 8 * (i - 1))
        x_local = gather8(d.x, nd)
        y_local = gather8(d.y, nd)
        z_local = gather8(d.z, nd)

        volume = CalcElemVolume(x_local, y_local, z_local)
        d.volo[i] = volume
        d.elemMass[i] = volume
        for j in 1:8
            d.nodalMass[nd[j]] += volume / Real_t(8.0)
        end
    end

    # deposit initial energy: 3.948746e+7 is correct for 45 zones along a side, scale it
    ebase = Real_t(3.948746e+7)
    scale = (nx * d.tp) / Real_t(45.0)
    einit = ebase * scale * scale * scale
    if d.rowLoc + d.colLoc + d.planeLoc == 0
        # dump into the first zone (in the corner) of the domain at the origin
        d.e[1] = einit
    end
    # initial deltatime from an analytic CFL calculation
    d.deltatime = (Real_t(0.5) * cbrt(d.volo[1])) / sqrt(Real_t(2.0) * einit)

    return d
end

function BuildMesh(d::Domain, nx, edgeNodes, edgeElems)
    meshEdgeElems = d.tp * nx

    # initialize nodal coordinates
    nidx = 1
    tz = Real_t(1.125) * Real_t(d.planeLoc * nx) / Real_t(meshEdgeElems)
    for plane in 0:edgeNodes-1
        ty = Real_t(1.125) * Real_t(d.rowLoc * nx) / Real_t(meshEdgeElems)
        for row in 0:edgeNodes-1
            tx = Real_t(1.125) * Real_t(d.colLoc * nx) / Real_t(meshEdgeElems)
            for col in 0:edgeNodes-1
                d.x[nidx] = tx
                d.y[nidx] = ty
                d.z[nidx] = tz
                nidx += 1
                tx = Real_t(1.125) * Real_t(d.colLoc * nx + col + 1) / Real_t(meshEdgeElems)
            end
            ty = Real_t(1.125) * Real_t(d.rowLoc * nx + row + 1) / Real_t(meshEdgeElems)
        end
        tz = Real_t(1.125) * Real_t(d.planeLoc * nx + plane + 1) / Real_t(meshEdgeElems)
    end

    # embed hexehedral elements in nodal point lattice
    zidx = 0
    nidx = 1
    for plane in 0:edgeElems-1
        for row in 0:edgeElems-1
            for col in 0:edgeElems-1
                localNode = 8 * zidx
                d.nodelist[localNode+1] = nidx
                d.nodelist[localNode+2] = nidx + 1
                d.nodelist[localNode+3] = nidx + edgeNodes + 1
                d.nodelist[localNode+4] = nidx + edgeNodes
                d.nodelist[localNode+5] = nidx + edgeNodes * edgeNodes
                d.nodelist[localNode+6] = nidx + edgeNodes * edgeNodes + 1
                d.nodelist[localNode+7] = nidx + edgeNodes * edgeNodes + edgeNodes + 1
                d.nodelist[localNode+8] = nidx + edgeNodes * edgeNodes + edgeNodes
                zidx += 1
                nidx += 1
            end
            nidx += 1
        end
        nidx += edgeNodes
    end
end

# Built unconditionally: the C builds them only when omp_get_max_threads() > 1, but every kernel needs them.
function SetupThreadSupportStructures(d::Domain)
    numNode, numElem = d.numNode, d.numElem
    # set up node-centered indexing of elements
    nodeElemCount = zeros(Index_t, numNode)

    for i in 1:numElem, j in 1:8
        nodeElemCount[d.nodelist[8*(i-1)+j]] += 1
    end

    d.nodeElemStart = Vector{Index_t}(undef, numNode + 1)

    d.nodeElemStart[1] = 1

    for i in 2:numNode+1
        d.nodeElemStart[i] = d.nodeElemStart[i-1] + nodeElemCount[i-1]
    end

    d.nodeElemCornerList = Vector{Index_t}(undef, d.nodeElemStart[numNode+1] - 1)

    fill!(nodeElemCount, 0)

    for i in 1:numElem, j in 1:8
        m = d.nodelist[8*(i-1)+j]
        k = 8 * (i - 1) + j
        offset = d.nodeElemStart[m] + nodeElemCount[m]
        d.nodeElemCornerList[offset] = k
        nodeElemCount[m] += 1
    end

    for clv in d.nodeElemCornerList
        if (clv < 1) || (clv > numElem * 8)
            print(stderr, "AllocateNodeElemIndexes(): nodeElemCornerList entry out of range!\n")
            exit(-1)
        end
    end
end

function SetupCommBuffers(d::Domain, edgeNodes)
    # allocate a buffer large enough for nodal ghost data
    maxEdgeSize = max(d.sizeX, max(d.sizeY, d.sizeZ)) + 1
    d.maxPlaneSize = CACHE_ALIGN_REAL(maxEdgeSize * maxEdgeSize)
    d.maxEdgeSize = CACHE_ALIGN_REAL(maxEdgeSize)

    # assume communication to 6 neighbors by default
    d.rowMin = (d.rowLoc == 0) ? 0 : 1
    d.rowMax = (d.rowLoc == d.tp - 1) ? 0 : 1
    d.colMin = (d.colLoc == 0) ? 0 : 1
    d.colMax = (d.colLoc == d.tp - 1) ? 0 : 1
    d.planeMin = (d.planeLoc == 0) ? 0 : 1
    d.planeMax = (d.planeLoc == d.tp - 1) ? 0 : 1

    # Boundary nodesets
    d.symmX = d.colLoc == 0 ? zeros(Index_t, edgeNodes * edgeNodes) : Index_t[]
    d.symmY = d.rowLoc == 0 ? zeros(Index_t, edgeNodes * edgeNodes) : Index_t[]
    d.symmZ = d.planeLoc == 0 ? zeros(Index_t, edgeNodes * edgeNodes) : Index_t[]
end

crand() = ccall(:rand, Cint, ())

function CreateRegionIndexSets(d::Domain, nr, balance)
    ccall(:srand, Cvoid, (Cuint,), 0)
    myRank = 0
    d.numReg = nr
    d.regElemSize = Vector{Index_t}(undef, d.numReg)
    d.regElemlist = Vector{Vector{Index_t}}(undef, d.numReg)
    nextIndex = 0
    # if we only have one region just fill it; region numbers are the region index plus one
    if d.numReg == 1
        while nextIndex < d.numElem
            d.regNumList[nextIndex+1] = 1
            nextIndex += 1
        end
        d.regElemSize[1] = 0
    # if we have more than one region distribute the elements
    else
        lastReg = -1
        runto = 0
        costDenominator = 0
        regBinEnd = Vector{Int}(undef, d.numReg)
        # relative weights of all the regions, based off the -b flag
        for i in 0:d.numReg-1
            d.regElemSize[i+1] = 0
            costDenominator = trunc(Int, costDenominator + Float64(i + 1)^balance)
            regBinEnd[i+1] = costDenominator
        end
        # until all elements are assigned
        while nextIndex < d.numElem
            # pick the region
            regionVar = crand() % costDenominator
            i = 0
            while regionVar >= regBinEnd[i+1]
                i += 1
            end
            # rotate the regions based on MPI rank
            regionNum = ((i + myRank) % d.numReg) + 1
            # make sure we don't pick the same region twice in a row
            while regionNum == lastReg
                regionVar = crand() % costDenominator
                i = 0
                while regionVar >= regBinEnd[i+1]
                    i += 1
                end
                regionNum = ((i + myRank) % d.numReg) + 1
            end
            # pick the bin size of the region and determine the number of elements
            binSize = crand() % 1000
            if binSize < 773
                elements = crand() % 15 + 1
            elseif binSize < 937
                elements = crand() % 16 + 16
            elseif binSize < 970
                elements = crand() % 32 + 32
            elseif binSize < 974
                elements = crand() % 64 + 64
            elseif binSize < 978
                elements = crand() % 128 + 128
            elseif binSize < 981
                elements = crand() % 256 + 256
            else
                elements = crand() % 1537 + 512
            end
            runto = elements + nextIndex
            # store the elements; stop if we hit the end before we run out of elements
            while nextIndex < runto && nextIndex < d.numElem
                d.regNumList[nextIndex+1] = regionNum
                nextIndex += 1
            end
            lastReg = regionNum
        end
    end
    # convert regNumList to region index sets: count, allocate, fill
    for i in 1:d.numElem
        r = d.regNumList[i]
        d.regElemSize[r] += 1
    end
    for i in 1:d.numReg
        d.regElemlist[i] = Vector{Index_t}(undef, d.regElemSize[i])
        d.regElemSize[i] = 0
    end
    for i in 1:d.numElem
        r = d.regNumList[i]
        d.regElemSize[r] += 1
        d.regElemlist[r][d.regElemSize[r]] = i
    end
end

function SetupSymmetryPlanes(d::Domain, edgeNodes)
    nidx = 1
    for i in 0:edgeNodes-1
        planeInc = i * edgeNodes * edgeNodes
        rowInc = i * edgeNodes
        for j in 0:edgeNodes-1
            if d.planeLoc == 0
                d.symmZ[nidx] = rowInc + j + 1
            end
            if d.rowLoc == 0
                d.symmY[nidx] = planeInc + j + 1
            end
            if d.colLoc == 0
                d.symmX[nidx] = planeInc + j * edgeNodes + 1
            end
            nidx += 1
        end
    end
end

function SetupElementConnectivities(d::Domain, edgeElems)
    numElem = d.numElem
    d.lxim[1] = 1
    for i in 2:numElem
        d.lxim[i] = i - 1
        d.lxip[i-1] = i
    end
    d.lxip[numElem] = numElem

    for i in 1:edgeElems
        d.letam[i] = i
        d.letap[numElem-edgeElems+i] = numElem - edgeElems + i
    end
    for i in edgeElems+1:numElem
        d.letam[i] = i - edgeElems
        d.letap[i-edgeElems] = i
    end

    for i in 1:edgeElems*edgeElems
        d.lzetam[i] = i
        d.lzetap[numElem-edgeElems*edgeElems+i] = numElem - edgeElems * edgeElems + i
    end
    for i in edgeElems*edgeElems+1:numElem
        d.lzetam[i] = i - edgeElems * edgeElems
        d.lzetap[i-edgeElems*edgeElems] = i
    end
end

function SetupBoundaryConditions(d::Domain, edgeElems)
    numElem = d.numElem
    ghostIdx = fill(typemin(Int32), 6) # 1-based first index of each ghost face

    # set up boundary condition information
    fill!(d.elemBC, Int_t(0))

    pidx = numElem + 1
    if d.planeMin != 0
        ghostIdx[1] = pidx
        pidx += d.sizeX * d.sizeY
    end

    if d.planeMax != 0
        ghostIdx[2] = pidx
        pidx += d.sizeX * d.sizeY
    end

    if d.rowMin != 0
        ghostIdx[3] = pidx
        pidx += d.sizeX * d.sizeZ
    end

    if d.rowMax != 0
        ghostIdx[4] = pidx
        pidx += d.sizeX * d.sizeZ
    end

    if d.colMin != 0
        ghostIdx[5] = pidx
        pidx += d.sizeY * d.sizeZ
    end

    if d.colMax != 0
        ghostIdx[6] = pidx
    end

    # symmetry plane or free surface BCs (planeInc, rowInc, j: 0-based offsets)
    for i in 0:edgeElems-1
        planeInc = i * edgeElems * edgeElems
        rowInc = i * edgeElems
        for j in 0:edgeElems-1
            if d.planeLoc == 0
                d.elemBC[rowInc+j+1] |= ZETA_M_SYMM
            else
                d.elemBC[rowInc+j+1] |= ZETA_M_COMM
                d.lzetam[rowInc+j+1] = ghostIdx[1] + rowInc + j
            end

            if d.planeLoc == d.tp - 1
                d.elemBC[rowInc+j+numElem-edgeElems*edgeElems+1] |= ZETA_P_FREE
            else
                d.elemBC[rowInc+j+numElem-edgeElems*edgeElems+1] |= ZETA_P_COMM
                d.lzetap[rowInc+j+numElem-edgeElems*edgeElems+1] = ghostIdx[2] + rowInc + j
            end

            if d.rowLoc == 0
                d.elemBC[planeInc+j+1] |= ETA_M_SYMM
            else
                d.elemBC[planeInc+j+1] |= ETA_M_COMM
                d.letam[planeInc+j+1] = ghostIdx[3] + rowInc + j
            end

            if d.rowLoc == d.tp - 1
                d.elemBC[planeInc+j+edgeElems*edgeElems-edgeElems+1] |= ETA_P_FREE
            else
                d.elemBC[planeInc+j+edgeElems*edgeElems-edgeElems+1] |= ETA_P_COMM
                d.letap[planeInc+j+edgeElems*edgeElems-edgeElems+1] = ghostIdx[4] + rowInc + j
            end

            if d.colLoc == 0
                d.elemBC[planeInc+j*edgeElems+1] |= XI_M_SYMM
            else
                d.elemBC[planeInc+j*edgeElems+1] |= XI_M_COMM
                d.lxim[planeInc+j*edgeElems+1] = ghostIdx[5] + rowInc + j
            end

            if d.colLoc == d.tp - 1
                d.elemBC[planeInc+j*edgeElems+edgeElems-1+1] |= XI_P_FREE
            else
                d.elemBC[planeInc+j*edgeElems+edgeElems-1+1] |= XI_P_COMM
                d.lxip[planeInc+j*edgeElems+edgeElems-1+1] = ghostIdx[6] + rowInc + j
            end
        end
    end
end

# Returns (col, row, plane, side).
function InitMeshDecomp(numRanks, myRank)
    # Assume cube processor layout for now
    testProcs = trunc(Int, cbrt(Real_t(numRanks)) + 0.5)
    if testProcs * testProcs * testProcs != numRanks
        print("Num processors must be a cube of an integer (1, 8, 27, ...)\n")
        exit(-1)
    end
    if sizeof(Real_t) != 4 && sizeof(Real_t) != 8
        print("Operations only support float and double right now...\n")
        exit(-1)
    end

    dx = testProcs
    dy = testProcs
    dz = testProcs

    # temporary test
    if dx * dy * dz != numRanks
        print("error -- must have as many domains as procs\n")
        exit(-1)
    end
    remainder = dx * dy * dz % numRanks
    if myRank < remainder
        myDom = myRank * (1 + (dx * dy * dz ÷ numRanks))
    else
        myDom = remainder * (1 + (dx * dy * dz ÷ numRanks)) +
                (myRank - remainder) * (dx * dy * dz ÷ numRanks)
    end

    return myDom % dx, (myDom ÷ dx) % dy, myDom ÷ (dx * dy), testProcs
end
