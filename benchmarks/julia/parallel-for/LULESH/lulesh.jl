# parallel-for LULESH: port of parallel-for/LULESH/lulesh.cc (BSD-3-Clause)
using OMP, Printf

include(joinpath(@__DIR__, "lulesh-init.jl"))
include(joinpath(@__DIR__, "lulesh-util.jl"))

# The C's per-element local arrays (Real_t x[8], b[3][8], hourgam[8][4], ...) are tuples.

@inline gather8(a::Vector, idx::NTuple{8,Index_t}) =
    @inbounds (a[idx[1]], a[idx[2]], a[idx[3]], a[idx[4]], a[idx[5]], a[idx[6]], a[idx[7]], a[idx[8]])
@inline gather8(a::Vector, off::Int) =
    @inbounds (a[off+1], a[off+2], a[off+3], a[off+4], a[off+5], a[off+6], a[off+7], a[off+8])

# std::max
@inline std_max(a, b) = a < b ? b : a

# Volume errors detected inside parallel loops exit after the loop.
const VolumeErrorFlag = Threads.Atomic{Bool}

# Work Routines

function TimeIncrement(domain::Domain)
    targetdt = domain.stoptime - domain.time

    if (domain.dtfixed <= Real_t(0.0)) && (domain.cycle != Int_t(0))
        olddt = domain.deltatime

        gnewdt = Real_t(1.0e+20)
        if domain.dtcourant < gnewdt
            gnewdt = domain.dtcourant / Real_t(2.0)
        end
        if domain.dthydro < gnewdt
            gnewdt = domain.dthydro * Real_t(2.0) / Real_t(3.0)
        end

        newdt = gnewdt

        ratio = newdt / olddt
        if ratio >= Real_t(1.0)
            if ratio < domain.deltatimemultlb
                newdt = olddt
            elseif ratio > domain.deltatimemultub
                newdt = olddt * domain.deltatimemultub
            end
        end

        if newdt > domain.dtmax
            newdt = domain.dtmax
        end
        domain.deltatime = newdt
    end

    # TRY TO PREVENT VERY SMALL SCALING ON THE NEXT CYCLE
    if (targetdt > domain.deltatime) && (targetdt < (Real_t(4.0) * domain.deltatime / Real_t(3.0)))
        targetdt = Real_t(2.0) * domain.deltatime / Real_t(3.0)
    end

    if targetdt < domain.deltatime
        domain.deltatime = targetdt
    end

    domain.time += domain.deltatime

    domain.cycle += 1
end

@inline CollectDomainNodesToElemNodes(domain::Domain, elemToNode::NTuple{8,Index_t}) =
    gather8(domain.x, elemToNode), gather8(domain.y, elemToNode), gather8(domain.z, elemToNode)

function InitStressTermsForElems(domain::Domain, sigxx::Vector{Real_t}, sigyy::Vector{Real_t}, sigzz::Vector{Real_t},
                                 numElem::Index_t)
    @pragma "omp parallel for firstprivate(numElem)" for i in 1:numElem
        @inbounds sigxx[i] = sigyy[i] = sigzz[i] = -domain.p[i] - domain.q[i]
    end
end

@inline function CalcElemShapeFunctionDerivatives(x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t})
    x0, x1, x2, x3, x4, x5, x6, x7 = x
    y0, y1, y2, y3, y4, y5, y6, y7 = y
    z0, z1, z2, z3, z4, z5, z6, z7 = z

    fjxxi = Real_t(.125) * ((x6 - x0) + (x5 - x3) - (x7 - x1) - (x4 - x2))
    fjxet = Real_t(.125) * ((x6 - x0) - (x5 - x3) + (x7 - x1) - (x4 - x2))
    fjxze = Real_t(.125) * ((x6 - x0) + (x5 - x3) + (x7 - x1) + (x4 - x2))

    fjyxi = Real_t(.125) * ((y6 - y0) + (y5 - y3) - (y7 - y1) - (y4 - y2))
    fjyet = Real_t(.125) * ((y6 - y0) - (y5 - y3) + (y7 - y1) - (y4 - y2))
    fjyze = Real_t(.125) * ((y6 - y0) + (y5 - y3) + (y7 - y1) + (y4 - y2))

    fjzxi = Real_t(.125) * ((z6 - z0) + (z5 - z3) - (z7 - z1) - (z4 - z2))
    fjzet = Real_t(.125) * ((z6 - z0) - (z5 - z3) + (z7 - z1) - (z4 - z2))
    fjzze = Real_t(.125) * ((z6 - z0) + (z5 - z3) + (z7 - z1) + (z4 - z2))

    # compute cofactors
    cjxxi = (fjyet * fjzze) - (fjzet * fjyze)
    cjxet = -(fjyxi * fjzze) + (fjzxi * fjyze)
    cjxze = (fjyxi * fjzet) - (fjzxi * fjyet)

    cjyxi = -(fjxet * fjzze) + (fjzet * fjxze)
    cjyet = (fjxxi * fjzze) - (fjzxi * fjxze)
    cjyze = -(fjxxi * fjzet) + (fjzxi * fjxet)

    cjzxi = (fjxet * fjyze) - (fjyet * fjxze)
    cjzet = -(fjxxi * fjyze) + (fjyxi * fjxze)
    cjzze = (fjxxi * fjyet) - (fjyxi * fjxet)

    # partials: by symmetry (6,7,4,5) = - (0,1,2,3)
    b00 = -cjxxi - cjxet - cjxze
    b01 = cjxxi - cjxet - cjxze
    b02 = cjxxi + cjxet - cjxze
    b03 = -cjxxi + cjxet - cjxze

    b10 = -cjyxi - cjyet - cjyze
    b11 = cjyxi - cjyet - cjyze
    b12 = cjyxi + cjyet - cjyze
    b13 = -cjyxi + cjyet - cjyze

    b20 = -cjzxi - cjzet - cjzze
    b21 = cjzxi - cjzet - cjzze
    b22 = cjzxi + cjzet - cjzze
    b23 = -cjzxi + cjzet - cjzze

    b = ((b00, b01, b02, b03, -b02, -b03, -b00, -b01),
         (b10, b11, b12, b13, -b12, -b13, -b10, -b11),
         (b20, b21, b22, b23, -b22, -b23, -b20, -b21))

    # jacobian determinant (volume)
    volume = Real_t(8.0) * (fjxet * cjxet + fjyet * cjyet + fjzet * cjzet)
    return b, volume
end

# `t` with `v` added to the entries n0, n1, n2, n3
@inline add4(t::NTuple{8,Real_t}, (n0, n1, n2, n3), v::Real_t) =
    ntuple(i -> (i == n0 || i == n1 || i == n2 || i == n3) ? t[i] + v : t[i], Val(8))

# Adds the area of face `n` (1-based nodes n0, n1, n2, n3) to its nodes' normals
@inline function SumElemFaceNormal(pfx::NTuple{8,Real_t}, pfy::NTuple{8,Real_t}, pfz::NTuple{8,Real_t}, n::NTuple{4,Int},
                                   x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t})
    x0, x1, x2, x3 = x[n[1]], x[n[2]], x[n[3]], x[n[4]]
    y0, y1, y2, y3 = y[n[1]], y[n[2]], y[n[3]], y[n[4]]
    z0, z1, z2, z3 = z[n[1]], z[n[2]], z[n[3]], z[n[4]]

    bisectX0 = Real_t(0.5) * (x3 + x2 - x1 - x0)
    bisectY0 = Real_t(0.5) * (y3 + y2 - y1 - y0)
    bisectZ0 = Real_t(0.5) * (z3 + z2 - z1 - z0)
    bisectX1 = Real_t(0.5) * (x2 + x1 - x3 - x0)
    bisectY1 = Real_t(0.5) * (y2 + y1 - y3 - y0)
    bisectZ1 = Real_t(0.5) * (z2 + z1 - z3 - z0)
    areaX = Real_t(0.25) * (bisectY0 * bisectZ1 - bisectZ0 * bisectY1)
    areaY = Real_t(0.25) * (bisectZ0 * bisectX1 - bisectX0 * bisectZ1)
    areaZ = Real_t(0.25) * (bisectX0 * bisectY1 - bisectY0 * bisectX1)

    return add4(pfx, n, areaX), add4(pfy, n, areaY), add4(pfz, n, areaZ)
end

@inline function CalcElemNodeNormals(x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t})
    pfx = pfy = pfz = ntuple(_ -> Real_t(0.0), Val(8))
    # evaluate face one: nodes 0, 1, 2, 3
    pfx, pfy, pfz = SumElemFaceNormal(pfx, pfy, pfz, (1, 2, 3, 4), x, y, z)
    # evaluate face two: nodes 0, 4, 5, 1
    pfx, pfy, pfz = SumElemFaceNormal(pfx, pfy, pfz, (1, 5, 6, 2), x, y, z)
    # evaluate face three: nodes 1, 5, 6, 2
    pfx, pfy, pfz = SumElemFaceNormal(pfx, pfy, pfz, (2, 6, 7, 3), x, y, z)
    # evaluate face four: nodes 2, 6, 7, 3
    pfx, pfy, pfz = SumElemFaceNormal(pfx, pfy, pfz, (3, 7, 8, 4), x, y, z)
    # evaluate face five: nodes 3, 7, 4, 0
    pfx, pfy, pfz = SumElemFaceNormal(pfx, pfy, pfz, (4, 8, 5, 1), x, y, z)
    # evaluate face six: nodes 4, 7, 6, 5
    pfx, pfy, pfz = SumElemFaceNormal(pfx, pfy, pfz, (5, 8, 7, 6), x, y, z)
    return pfx, pfy, pfz
end

@inline SumElemStressesToNodeForces(B, stress_xx::Real_t, stress_yy::Real_t, stress_zz::Real_t) =
    (ntuple(i -> -(stress_xx * B[1][i]), Val(8)),
     ntuple(i -> -(stress_yy * B[2][i]), Val(8)),
     ntuple(i -> -(stress_zz * B[3][i]), Val(8)))

function IntegrateStressForElems(domain::Domain, sigxx::Vector{Real_t}, sigyy::Vector{Real_t}, sigzz::Vector{Real_t},
                                 determ::Vector{Real_t}, numElem::Index_t, numNode::Index_t)
    numthreads = omp_get_max_threads()

    numElem8 = numElem * 8
    fx_elem = Vector{Real_t}(undef, numthreads > 1 ? numElem8 : 0)
    fy_elem = Vector{Real_t}(undef, numthreads > 1 ? numElem8 : 0)
    fz_elem = Vector{Real_t}(undef, numthreads > 1 ? numElem8 : 0)

    # loop over all elements
    @pragma "omp parallel for firstprivate(numElem)" for k in 1:numElem
        @inbounds begin
            elemToNode = nodelist(domain, k)

            # get nodal coordinates from global arrays and copy into local arrays.
            x_local, y_local, z_local = CollectDomainNodesToElemNodes(domain, elemToNode)

            # Volume calculation involves extra work for numerical consistency
            B, determ[k] = CalcElemShapeFunctionDerivatives(x_local, y_local, z_local)

            B = CalcElemNodeNormals(x_local, y_local, z_local)

            if numthreads > 1
                # Eliminate thread writing conflicts at the nodes by giving
                # each element its own copy to write to
                fxl, fyl, fzl = SumElemStressesToNodeForces(B, sigxx[k], sigyy[k], sigzz[k])
                for lnode in 1:8
                    fx_elem[8*(k-1)+lnode] = fxl[lnode]
                    fy_elem[8*(k-1)+lnode] = fyl[lnode]
                    fz_elem[8*(k-1)+lnode] = fzl[lnode]
                end
            else
                fx_local, fy_local, fz_local = SumElemStressesToNodeForces(B, sigxx[k], sigyy[k], sigzz[k])

                # copy nodal force contributions to global force arrray.
                for lnode in 1:8
                    gnode = elemToNode[lnode]
                    domain.fx[gnode] += fx_local[lnode]
                    domain.fy[gnode] += fy_local[lnode]
                    domain.fz[gnode] += fz_local[lnode]
                end
            end
        end
    end

    if numthreads > 1
        # If threaded, then we need to copy the data out of the temporary
        # arrays used above into the final forces field
        @pragma "omp parallel for firstprivate(numNode)" for gnode in 1:numNode
            @inbounds begin
                count = nodeElemCount(domain, gnode)
                cornerList = domain.nodeElemStart[gnode]
                fx_tmp = Real_t(0.0)
                fy_tmp = Real_t(0.0)
                fz_tmp = Real_t(0.0)
                for i in 1:count
                    ielem = domain.nodeElemCornerList[cornerList+i]
                    fx_tmp += fx_elem[ielem]
                    fy_tmp += fy_elem[ielem]
                    fz_tmp += fz_elem[ielem]
                end
                domain.fx[gnode] = fx_tmp
                domain.fy[gnode] = fy_tmp
                domain.fz[gnode] = fz_tmp
            end
        end
    end
end

@inline function VoluDer(x0::Real_t, x1::Real_t, x2::Real_t, x3::Real_t, x4::Real_t, x5::Real_t,
                         y0::Real_t, y1::Real_t, y2::Real_t, y3::Real_t, y4::Real_t, y5::Real_t,
                         z0::Real_t, z1::Real_t, z2::Real_t, z3::Real_t, z4::Real_t, z5::Real_t)
    twelfth = Real_t(1.0) / Real_t(12.0)

    dvdx = (y1 + y2) * (z0 + z1) - (y0 + y1) * (z1 + z2) +
           (y0 + y4) * (z3 + z4) - (y3 + y4) * (z0 + z4) -
           (y2 + y5) * (z3 + z5) + (y3 + y5) * (z2 + z5)
    dvdy = -(x1 + x2) * (z0 + z1) + (x0 + x1) * (z1 + z2) -
           (x0 + x4) * (z3 + z4) + (x3 + x4) * (z0 + z4) +
           (x2 + x5) * (z3 + z5) - (x3 + x5) * (z2 + z5)

    dvdz = -(y1 + y2) * (x0 + x1) + (y0 + y1) * (x1 + x2) -
           (y0 + y4) * (x3 + x4) + (y3 + y4) * (x0 + x4) +
           (y2 + y5) * (x3 + x5) - (y3 + y5) * (x2 + x5)

    return dvdx * twelfth, dvdy * twelfth, dvdz * twelfth
end

@inline function CalcElemVolumeDerivative(x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t})
    # VoluDer on the 0-based nodes of the C
    @inline vd(a, b, c, d, e, f) =
        VoluDer(x[a+1], x[b+1], x[c+1], x[d+1], x[e+1], x[f+1],
                y[a+1], y[b+1], y[c+1], y[d+1], y[e+1], y[f+1],
                z[a+1], z[b+1], z[c+1], z[d+1], z[e+1], z[f+1])
    d0 = vd(1, 2, 3, 4, 5, 7)
    d3 = vd(0, 1, 2, 7, 4, 6)
    d2 = vd(3, 0, 1, 6, 7, 5)
    d1 = vd(2, 3, 0, 5, 6, 4)
    d4 = vd(7, 6, 5, 0, 3, 1)
    d5 = vd(4, 7, 6, 1, 0, 2)
    d6 = vd(5, 4, 7, 2, 1, 3)
    d7 = vd(6, 5, 4, 3, 2, 0)
    return (d0[1], d1[1], d2[1], d3[1], d4[1], d5[1], d6[1], d7[1]),
           (d0[2], d1[2], d2[2], d3[2], d4[2], d5[2], d6[2], d7[2]),
           (d0[3], d1[3], d2[3], d3[3], d4[3], d5[3], d6[3], d7[3])
end

# hourgam[node][mode], as the C's Real_t hourgam[8][4]
@inline function CalcElemFBHourglassForce(xd::NTuple{8,Real_t}, yd::NTuple{8,Real_t}, zd::NTuple{8,Real_t},
                                          hourgam::NTuple{8,NTuple{4,Real_t}}, coefficient::Real_t)
    hxx = ntuple(i -> hourgam[1][i] * xd[1] + hourgam[2][i] * xd[2] +
                      hourgam[3][i] * xd[3] + hourgam[4][i] * xd[4] +
                      hourgam[5][i] * xd[5] + hourgam[6][i] * xd[6] +
                      hourgam[7][i] * xd[7] + hourgam[8][i] * xd[8], Val(4))
    hgfx = ntuple(i -> coefficient *
                       (hourgam[i][1] * hxx[1] + hourgam[i][2] * hxx[2] +
                        hourgam[i][3] * hxx[3] + hourgam[i][4] * hxx[4]), Val(8))
    hyy = ntuple(i -> hourgam[1][i] * yd[1] + hourgam[2][i] * yd[2] +
                      hourgam[3][i] * yd[3] + hourgam[4][i] * yd[4] +
                      hourgam[5][i] * yd[5] + hourgam[6][i] * yd[6] +
                      hourgam[7][i] * yd[7] + hourgam[8][i] * yd[8], Val(4))
    hgfy = ntuple(i -> coefficient *
                       (hourgam[i][1] * hyy[1] + hourgam[i][2] * hyy[2] +
                        hourgam[i][3] * hyy[3] + hourgam[i][4] * hyy[4]), Val(8))
    hzz = ntuple(i -> hourgam[1][i] * zd[1] + hourgam[2][i] * zd[2] +
                      hourgam[3][i] * zd[3] + hourgam[4][i] * zd[4] +
                      hourgam[5][i] * zd[5] + hourgam[6][i] * zd[6] +
                      hourgam[7][i] * zd[7] + hourgam[8][i] * zd[8], Val(4))
    hgfz = ntuple(i -> coefficient *
                       (hourgam[i][1] * hzz[1] + hourgam[i][2] * hzz[2] +
                        hourgam[i][3] * hzz[3] + hourgam[i][4] * hzz[4]), Val(8))
    return hgfx, hgfy, hgfz
end

function CalcFBHourglassForceForElems(domain::Domain, determ::Vector{Real_t},
                                      x8n::Vector{Real_t}, y8n::Vector{Real_t}, z8n::Vector{Real_t},
                                      dvdx::Vector{Real_t}, dvdy::Vector{Real_t}, dvdz::Vector{Real_t},
                                      hourg::Real_t, numElem::Index_t, numNode::Index_t)
    numthreads = omp_get_max_threads()

    # Calculates the Flanagan-Belytschko anti-hourglass force.

    numElem8 = numElem * 8

    fx_elem = Vector{Real_t}(undef, numthreads > 1 ? numElem8 : 0)
    fy_elem = Vector{Real_t}(undef, numthreads > 1 ? numElem8 : 0)
    fz_elem = Vector{Real_t}(undef, numthreads > 1 ? numElem8 : 0)

    gamma = ((Real_t(1.), Real_t(1.), Real_t(-1.), Real_t(-1.), Real_t(-1.), Real_t(-1.), Real_t(1.), Real_t(1.)),
             (Real_t(1.), Real_t(-1.), Real_t(-1.), Real_t(1.), Real_t(-1.), Real_t(1.), Real_t(1.), Real_t(-1.)),
             (Real_t(1.), Real_t(-1.), Real_t(1.), Real_t(-1.), Real_t(1.), Real_t(-1.), Real_t(1.), Real_t(-1.)),
             (Real_t(-1.), Real_t(1.), Real_t(-1.), Real_t(1.), Real_t(1.), Real_t(-1.), Real_t(1.), Real_t(-1.)))

    # compute the hourglass modes
    @pragma "omp parallel for firstprivate(numElem, hourg)" for i2 in 1:numElem
        @inbounds begin
            elemToNode = nodelist(domain, i2)
            i3 = 8 * (i2 - 1)
            volinv = Real_t(1.0) / determ[i2]
            x8 = gather8(x8n, i3)
            y8 = gather8(y8n, i3)
            z8 = gather8(z8n, i3)
            dx8 = gather8(dvdx, i3)
            dy8 = gather8(dvdy, i3)
            dz8 = gather8(dvdz, i3)

            hourmodx = ntuple(i1 -> x8[1] * gamma[i1][1] + x8[2] * gamma[i1][2] +
                                    x8[3] * gamma[i1][3] + x8[4] * gamma[i1][4] +
                                    x8[5] * gamma[i1][5] + x8[6] * gamma[i1][6] +
                                    x8[7] * gamma[i1][7] + x8[8] * gamma[i1][8], Val(4))
            hourmody = ntuple(i1 -> y8[1] * gamma[i1][1] + y8[2] * gamma[i1][2] +
                                    y8[3] * gamma[i1][3] + y8[4] * gamma[i1][4] +
                                    y8[5] * gamma[i1][5] + y8[6] * gamma[i1][6] +
                                    y8[7] * gamma[i1][7] + y8[8] * gamma[i1][8], Val(4))
            hourmodz = ntuple(i1 -> z8[1] * gamma[i1][1] + z8[2] * gamma[i1][2] +
                                    z8[3] * gamma[i1][3] + z8[4] * gamma[i1][4] +
                                    z8[5] * gamma[i1][5] + z8[6] * gamma[i1][6] +
                                    z8[7] * gamma[i1][7] + z8[8] * gamma[i1][8], Val(4))

            hourgam = ntuple(n -> ntuple(i1 -> gamma[i1][n] - volinv * (dx8[n] * hourmodx[i1] +
                                                                         dy8[n] * hourmody[i1] +
                                                                         dz8[n] * hourmodz[i1]), Val(4)), Val(8))

            # compute forces
            # store forces into h arrays (force arrays)

            ss1 = domain.ss[i2]
            mass1 = domain.elemMass[i2]
            volume13 = CBRT(determ[i2])

            xd1 = gather8(domain.xd, elemToNode)
            yd1 = gather8(domain.yd, elemToNode)
            zd1 = gather8(domain.zd, elemToNode)

            coefficient = -hourg * Real_t(0.01) * ss1 * mass1 / volume13

            hgfx, hgfy, hgfz = CalcElemFBHourglassForce(xd1, yd1, zd1, hourgam, coefficient)

            # With the threaded version, we write into local arrays per elem
            # so we don't have to worry about race conditions
            if numthreads > 1
                for j in 1:8
                    fx_elem[i3+j] = hgfx[j]
                end
                for j in 1:8
                    fy_elem[i3+j] = hgfy[j]
                end
                for j in 1:8
                    fz_elem[i3+j] = hgfz[j]
                end
            else
                for j in 1:8
                    nsi2 = elemToNode[j]
                    domain.fx[nsi2] += hgfx[j]
                    domain.fy[nsi2] += hgfy[j]
                    domain.fz[nsi2] += hgfz[j]
                end
            end
        end
    end

    if numthreads > 1
        # Collect the data from the local arrays into the final force arrays
        @pragma "omp parallel for firstprivate(numNode)" for gnode in 1:numNode
            @inbounds begin
                count = nodeElemCount(domain, gnode)
                cornerList = domain.nodeElemStart[gnode]
                fx_tmp = Real_t(0.0)
                fy_tmp = Real_t(0.0)
                fz_tmp = Real_t(0.0)
                for i in 1:count
                    ielem = domain.nodeElemCornerList[cornerList+i]
                    fx_tmp += fx_elem[ielem]
                    fy_tmp += fy_elem[ielem]
                    fz_tmp += fz_elem[ielem]
                end
                domain.fx[gnode] += fx_tmp
                domain.fy[gnode] += fy_tmp
                domain.fz[gnode] += fz_tmp
            end
        end
    end
end

function CalcHourglassControlForElems(domain::Domain, determ::Vector{Real_t}, hgcoef::Real_t)
    numElem = domain.numElem
    numElem8 = numElem * 8
    dvdx = Vector{Real_t}(undef, numElem8)
    dvdy = Vector{Real_t}(undef, numElem8)
    dvdz = Vector{Real_t}(undef, numElem8)
    x8n = Vector{Real_t}(undef, numElem8)
    y8n = Vector{Real_t}(undef, numElem8)
    z8n = Vector{Real_t}(undef, numElem8)
    volumeError = VolumeErrorFlag(false)

    # start loop over elements
    @pragma "omp parallel for firstprivate(numElem)" for i in 1:numElem
        @inbounds begin
            elemToNode = nodelist(domain, i)
            x1, y1, z1 = CollectDomainNodesToElemNodes(domain, elemToNode)

            pfx, pfy, pfz = CalcElemVolumeDerivative(x1, y1, z1)

            # load into temporary storage for FB Hour Glass control
            for ii in 1:8
                jj = 8 * (i - 1) + ii

                dvdx[jj] = pfx[ii]
                dvdy[jj] = pfy[ii]
                dvdz[jj] = pfz[ii]
                x8n[jj] = x1[ii]
                y8n[jj] = y1[ii]
                z8n[jj] = z1[ii]
            end

            determ[i] = domain.volo[i] * domain.v[i]

            # Do a check for negative volumes
            if domain.v[i] <= Real_t(0.0)
                volumeError[] = true
            end
        end
    end
    volumeError[] && exit(VolumeError)

    if hgcoef > Real_t(0.)
        CalcFBHourglassForceForElems(domain, determ, x8n, y8n, z8n, dvdx, dvdy, dvdz,
                                     hgcoef, numElem, domain.numNode)
    end

    return
end

function CalcVolumeForceForElems(domain::Domain)
    numElem = domain.numElem
    if numElem != 0
        hgcoef = domain.hgcoef
        sigxx = Vector{Real_t}(undef, numElem)
        sigyy = Vector{Real_t}(undef, numElem)
        sigzz = Vector{Real_t}(undef, numElem)
        determ = Vector{Real_t}(undef, numElem)

        # Sum contributions to total stress tensor
        InitStressTermsForElems(domain, sigxx, sigyy, sigzz, numElem)

        # call elemlib stress integration loop to produce nodal forces from
        # material stresses.
        IntegrateStressForElems(domain, sigxx, sigyy, sigzz, determ, numElem, domain.numNode)

        # check for negative element volume
        volumeError = VolumeErrorFlag(false)
        @pragma "omp parallel for firstprivate(numElem)" for k in 1:numElem
            if @inbounds determ[k] <= Real_t(0.0)
                volumeError[] = true
            end
        end
        volumeError[] && exit(VolumeError)

        CalcHourglassControlForElems(domain, determ, hgcoef)
    end
end

function CalcForceForNodes(domain::Domain)
    numNode = domain.numNode

    @pragma "omp parallel for firstprivate(numNode)" for i in 1:numNode
        @inbounds begin
            domain.fx[i] = Real_t(0.0)
            domain.fy[i] = Real_t(0.0)
            domain.fz[i] = Real_t(0.0)
        end
    end

    # Calcforce calls partial, force, hourq
    CalcVolumeForceForElems(domain)
end

function CalcAccelerationForNodes(domain::Domain, numNode::Index_t)
    @pragma "omp parallel for firstprivate(numNode)" for i in 1:numNode
        @inbounds begin
            domain.xdd[i] = domain.fx[i] / domain.nodalMass[i]
            domain.ydd[i] = domain.fy[i] / domain.nodalMass[i]
            domain.zdd[i] = domain.fz[i] / domain.nodalMass[i]
        end
    end
end

function ApplyAccelerationBoundaryConditionsForNodes(domain::Domain)
    size = domain.sizeX
    numNodeBC = (size + 1) * (size + 1)

    @pragma "omp parallel" begin
        if !isempty(domain.symmX)
            @pragma "omp for nowait firstprivate(numNodeBC)" for i in 1:numNodeBC
                @inbounds domain.xdd[domain.symmX[i]] = Real_t(0.0)
            end
        end

        if !isempty(domain.symmY)
            @pragma "omp for nowait firstprivate(numNodeBC)" for i in 1:numNodeBC
                @inbounds domain.ydd[domain.symmY[i]] = Real_t(0.0)
            end
        end

        if !isempty(domain.symmZ)
            @pragma "omp for nowait firstprivate(numNodeBC)" for i in 1:numNodeBC
                @inbounds domain.zdd[domain.symmZ[i]] = Real_t(0.0)
            end
        end
    end
end

function CalcVelocityForNodes(domain::Domain, dt::Real_t, u_cut::Real_t, numNode::Index_t)
    @pragma "omp parallel for firstprivate(numNode)" for i in 1:numNode
        @inbounds begin
            xdtmp = domain.xd[i] + domain.xdd[i] * dt
            if FABS(xdtmp) < u_cut
                xdtmp = Real_t(0.0)
            end
            domain.xd[i] = xdtmp

            ydtmp = domain.yd[i] + domain.ydd[i] * dt
            if FABS(ydtmp) < u_cut
                ydtmp = Real_t(0.0)
            end
            domain.yd[i] = ydtmp

            zdtmp = domain.zd[i] + domain.zdd[i] * dt
            if FABS(zdtmp) < u_cut
                zdtmp = Real_t(0.0)
            end
            domain.zd[i] = zdtmp
        end
    end
end

function CalcPositionForNodes(domain::Domain, dt::Real_t, numNode::Index_t)
    @pragma "omp parallel for firstprivate(numNode)" for i in 1:numNode
        @inbounds begin
            domain.x[i] += domain.xd[i] * dt
            domain.y[i] += domain.yd[i] * dt
            domain.z[i] += domain.zd[i] * dt
        end
    end
end

function LagrangeNodal(domain::Domain)
    delt = domain.deltatime
    u_cut = domain.u_cut

    # time of boundary condition evaluation is beginning of step for force and
    # acceleration boundary conditions.
    CalcForceForNodes(domain)

    CalcAccelerationForNodes(domain, domain.numNode)

    ApplyAccelerationBoundaryConditionsForNodes(domain)

    CalcVelocityForNodes(domain, delt, u_cut, domain.numNode)

    CalcPositionForNodes(domain, delt, domain.numNode)

    return
end

@inline TRIPLE_PRODUCT(x1, y1, z1, x2, y2, z2, x3, y3, z3) =
    ((x1) * ((y2) * (z3) - (z2) * (y3)) + (x2) * ((z1) * (y3) - (y1) * (z3)) + (x3) * ((y1) * (z2) - (z1) * (y2)))

@inline function CalcElemVolume(x0::Real_t, x1::Real_t, x2::Real_t, x3::Real_t,
                                x4::Real_t, x5::Real_t, x6::Real_t, x7::Real_t,
                                y0::Real_t, y1::Real_t, y2::Real_t, y3::Real_t,
                                y4::Real_t, y5::Real_t, y6::Real_t, y7::Real_t,
                                z0::Real_t, z1::Real_t, z2::Real_t, z3::Real_t,
                                z4::Real_t, z5::Real_t, z6::Real_t, z7::Real_t)
    twelveth = Real_t(1.0) / Real_t(12.0)

    dx61 = x6 - x1
    dy61 = y6 - y1
    dz61 = z6 - z1

    dx70 = x7 - x0
    dy70 = y7 - y0
    dz70 = z7 - z0

    dx63 = x6 - x3
    dy63 = y6 - y3
    dz63 = z6 - z3

    dx20 = x2 - x0
    dy20 = y2 - y0
    dz20 = z2 - z0

    dx50 = x5 - x0
    dy50 = y5 - y0
    dz50 = z5 - z0

    dx64 = x6 - x4
    dy64 = y6 - y4
    dz64 = z6 - z4

    dx31 = x3 - x1
    dy31 = y3 - y1
    dz31 = z3 - z1

    dx72 = x7 - x2
    dy72 = y7 - y2
    dz72 = z7 - z2

    dx43 = x4 - x3
    dy43 = y4 - y3
    dz43 = z4 - z3

    dx57 = x5 - x7
    dy57 = y5 - y7
    dz57 = z5 - z7

    dx14 = x1 - x4
    dy14 = y1 - y4
    dz14 = z1 - z4

    dx25 = x2 - x5
    dy25 = y2 - y5
    dz25 = z2 - z5

    volume =
        TRIPLE_PRODUCT(dx31 + dx72, dx63, dx20,
                       dy31 + dy72, dy63, dy20,
                       dz31 + dz72, dz63, dz20) +
        TRIPLE_PRODUCT(dx43 + dx57, dx64, dx70,
                       dy43 + dy57, dy64, dy70,
                       dz43 + dz57, dz64, dz70) +
        TRIPLE_PRODUCT(dx14 + dx25, dx61, dx50,
                       dy14 + dy25, dy61, dy50,
                       dz14 + dz25, dz61, dz50)

    volume *= twelveth

    return volume
end

@inline CalcElemVolume(x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t}) =
    CalcElemVolume(x..., y..., z...)

@inline function AreaFace(x0::Real_t, x1::Real_t, x2::Real_t, x3::Real_t,
                          y0::Real_t, y1::Real_t, y2::Real_t, y3::Real_t,
                          z0::Real_t, z1::Real_t, z2::Real_t, z3::Real_t)
    fx = (x2 - x0) - (x3 - x1)
    fy = (y2 - y0) - (y3 - y1)
    fz = (z2 - z0) - (z3 - z1)
    gx = (x2 - x0) + (x3 - x1)
    gy = (y2 - y0) + (y3 - y1)
    gz = (z2 - z0) + (z3 - z1)
    area =
        (fx * fx + fy * fy + fz * fz) *
        (gx * gx + gy * gy + gz * gz) -
        (fx * gx + fy * gy + fz * gz) *
        (fx * gx + fy * gy + fz * gz)
    return area
end

@inline function CalcElemCharacteristicLength(x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t},
                                              volume::Real_t)
    # AreaFace on the 0-based nodes of the C
    @inline af(a, b, c, d) = AreaFace(x[a+1], x[b+1], x[c+1], x[d+1],
                                      y[a+1], y[b+1], y[c+1], y[d+1],
                                      z[a+1], z[b+1], z[c+1], z[d+1])
    charLength = Real_t(0.0)

    a = af(0, 1, 2, 3)
    charLength = std_max(a, charLength)

    a = af(4, 5, 6, 7)
    charLength = std_max(a, charLength)

    a = af(0, 1, 5, 4)
    charLength = std_max(a, charLength)

    a = af(1, 2, 6, 5)
    charLength = std_max(a, charLength)

    a = af(2, 3, 7, 6)
    charLength = std_max(a, charLength)

    a = af(3, 0, 4, 7)
    charLength = std_max(a, charLength)

    charLength = Real_t(4.0) * volume / SQRT(charLength)

    return charLength
end

@inline function CalcElemVelocityGradient(xvel::NTuple{8,Real_t}, yvel::NTuple{8,Real_t}, zvel::NTuple{8,Real_t},
                                          b::NTuple{3,NTuple{8,Real_t}}, detJ::Real_t)
    inv_detJ = Real_t(1.0) / detJ
    pfx, pfy, pfz = b
    # inv_detJ * (pf[0] * (vel[0]-vel[6]) + pf[1] * (vel[1]-vel[7]) + pf[2] * (vel[2]-vel[4]) + pf[3] * (vel[3]-vel[5]))
    @inline grad(pf, vel) = inv_detJ * (pf[1] * (vel[1] - vel[7]) +
                                        pf[2] * (vel[2] - vel[8]) +
                                        pf[3] * (vel[3] - vel[5]) +
                                        pf[4] * (vel[4] - vel[6]))

    d0 = grad(pfx, xvel)
    d1 = grad(pfy, yvel)
    d2 = grad(pfz, zvel)

    dyddx = grad(pfx, yvel)
    dxddy = grad(pfy, xvel)
    dzddx = grad(pfx, zvel)
    dxddz = grad(pfz, xvel)
    dzddy = grad(pfy, zvel)
    dyddz = grad(pfz, yvel)

    d5 = Real_t(.5) * (dxddy + dyddx)
    d4 = Real_t(.5) * (dxddz + dzddx)
    d3 = Real_t(.5) * (dzddy + dyddz)
    return d0, d1, d2, d3, d4, d5
end

@inline sub8(x::NTuple{8,Real_t}, a::Real_t, xd::NTuple{8,Real_t}) = ntuple(j -> x[j] - a * xd[j], Val(8))

function CalcKinematicsForElems(domain::Domain, deltaTime::Real_t, numElem::Index_t)
    # loop over all elements
    @pragma "omp parallel for firstprivate(numElem, deltaTime)" for k in 1:numElem
        @inbounds begin
            elemToNode = nodelist(domain, k)

            # get nodal coordinates from global arrays and copy into local arrays.
            x_local, y_local, z_local = CollectDomainNodesToElemNodes(domain, elemToNode)

            # volume calculations
            volume = CalcElemVolume(x_local, y_local, z_local)
            relativeVolume = volume / domain.volo[k]
            domain.vnew[k] = relativeVolume
            domain.delv[k] = relativeVolume - domain.v[k]

            # set characteristic length
            domain.arealg[k] = CalcElemCharacteristicLength(x_local, y_local, z_local, volume)

            # get nodal velocities from global array and copy into local arrays.
            xd_local = gather8(domain.xd, elemToNode)
            yd_local = gather8(domain.yd, elemToNode)
            zd_local = gather8(domain.zd, elemToNode)

            dt2 = Real_t(0.5) * deltaTime
            x_local = sub8(x_local, dt2, xd_local)
            y_local = sub8(y_local, dt2, yd_local)
            z_local = sub8(z_local, dt2, zd_local)

            B, detJ = CalcElemShapeFunctionDerivatives(x_local, y_local, z_local)

            D = CalcElemVelocityGradient(xd_local, yd_local, zd_local, B, detJ)

            # put velocity gradient quantities into their global arrays.
            domain.dxx[k] = D[1]
            domain.dyy[k] = D[2]
            domain.dzz[k] = D[3]
        end
    end
end

function CalcLagrangeElements(domain::Domain)
    numElem = domain.numElem
    if numElem > 0
        deltatime = domain.deltatime

        AllocateStrains(domain, numElem)

        CalcKinematicsForElems(domain, deltatime, numElem)

        # element loop to do some stuff not included in the elemlib function.
        volumeError = VolumeErrorFlag(false)
        @pragma "omp parallel for firstprivate(numElem)" for k in 1:numElem
            @inbounds begin
                # calc strain rate and apply as constraint (only done in FB element)
                vdov = domain.dxx[k] + domain.dyy[k] + domain.dzz[k]
                vdovthird = vdov / Real_t(3.0)

                # make the rate of deformation tensor deviatoric
                domain.vdov[k] = vdov
                domain.dxx[k] -= vdovthird
                domain.dyy[k] -= vdovthird
                domain.dzz[k] -= vdovthird

                # See if any volumes are negative, and take appropriate action.
                if domain.vnew[k] <= Real_t(0.0)
                    volumeError[] = true
                end
            end
        end
        volumeError[] && exit(VolumeError)
        DeallocateStrains(domain)
    end
end

function CalcMonotonicQGradientsForElems(domain::Domain)
    numElem = domain.numElem

    @pragma "omp parallel for firstprivate(numElem)" for i in 1:numElem
        @inbounds begin
            ptiny = Real_t(1.e-36)

            elemToNode = nodelist(domain, i)

            x0, x1, x2, x3, x4, x5, x6, x7 = gather8(domain.x, elemToNode)
            y0, y1, y2, y3, y4, y5, y6, y7 = gather8(domain.y, elemToNode)
            z0, z1, z2, z3, z4, z5, z6, z7 = gather8(domain.z, elemToNode)

            xv0, xv1, xv2, xv3, xv4, xv5, xv6, xv7 = gather8(domain.xd, elemToNode)
            yv0, yv1, yv2, yv3, yv4, yv5, yv6, yv7 = gather8(domain.yd, elemToNode)
            zv0, zv1, zv2, zv3, zv4, zv5, zv6, zv7 = gather8(domain.zd, elemToNode)

            vol = domain.volo[i] * domain.vnew[i]
            norm = Real_t(1.0) / (vol + ptiny)

            dxj = Real_t(-0.25) * ((x0 + x1 + x5 + x4) - (x3 + x2 + x6 + x7))
            dyj = Real_t(-0.25) * ((y0 + y1 + y5 + y4) - (y3 + y2 + y6 + y7))
            dzj = Real_t(-0.25) * ((z0 + z1 + z5 + z4) - (z3 + z2 + z6 + z7))

            dxi = Real_t(0.25) * ((x1 + x2 + x6 + x5) - (x0 + x3 + x7 + x4))
            dyi = Real_t(0.25) * ((y1 + y2 + y6 + y5) - (y0 + y3 + y7 + y4))
            dzi = Real_t(0.25) * ((z1 + z2 + z6 + z5) - (z0 + z3 + z7 + z4))

            dxk = Real_t(0.25) * ((x4 + x5 + x6 + x7) - (x0 + x1 + x2 + x3))
            dyk = Real_t(0.25) * ((y4 + y5 + y6 + y7) - (y0 + y1 + y2 + y3))
            dzk = Real_t(0.25) * ((z4 + z5 + z6 + z7) - (z0 + z1 + z2 + z3))

            # find delvk and delxk ( i cross j )

            ax = dyi * dzj - dzi * dyj
            ay = dzi * dxj - dxi * dzj
            az = dxi * dyj - dyi * dxj

            domain.delx_zeta[i] = vol / SQRT(ax * ax + ay * ay + az * az + ptiny)

            ax *= norm
            ay *= norm
            az *= norm

            dxv = Real_t(0.25) * ((xv4 + xv5 + xv6 + xv7) - (xv0 + xv1 + xv2 + xv3))
            dyv = Real_t(0.25) * ((yv4 + yv5 + yv6 + yv7) - (yv0 + yv1 + yv2 + yv3))
            dzv = Real_t(0.25) * ((zv4 + zv5 + zv6 + zv7) - (zv0 + zv1 + zv2 + zv3))

            domain.delv_zeta[i] = ax * dxv + ay * dyv + az * dzv

            # find delxi and delvi ( j cross k )

            ax = dyj * dzk - dzj * dyk
            ay = dzj * dxk - dxj * dzk
            az = dxj * dyk - dyj * dxk

            domain.delx_xi[i] = vol / SQRT(ax * ax + ay * ay + az * az + ptiny)

            ax *= norm
            ay *= norm
            az *= norm

            dxv = Real_t(0.25) * ((xv1 + xv2 + xv6 + xv5) - (xv0 + xv3 + xv7 + xv4))
            dyv = Real_t(0.25) * ((yv1 + yv2 + yv6 + yv5) - (yv0 + yv3 + yv7 + yv4))
            dzv = Real_t(0.25) * ((zv1 + zv2 + zv6 + zv5) - (zv0 + zv3 + zv7 + zv4))

            domain.delv_xi[i] = ax * dxv + ay * dyv + az * dzv

            # find delxj and delvj ( k cross i )

            ax = dyk * dzi - dzk * dyi
            ay = dzk * dxi - dxk * dzi
            az = dxk * dyi - dyk * dxi

            domain.delx_eta[i] = vol / SQRT(ax * ax + ay * ay + az * az + ptiny)

            ax *= norm
            ay *= norm
            az *= norm

            dxv = Real_t(-0.25) * ((xv0 + xv1 + xv5 + xv4) - (xv3 + xv2 + xv6 + xv7))
            dyv = Real_t(-0.25) * ((yv0 + yv1 + yv5 + yv4) - (yv3 + yv2 + yv6 + yv7))
            dzv = Real_t(-0.25) * ((zv0 + zv1 + zv5 + zv4) - (zv3 + zv2 + zv6 + zv7))

            domain.delv_eta[i] = ax * dxv + ay * dyv + az * dzv
        end
    end
end

# switch (bcMask & M) of CalcMonotonicQRegionForElems: the neighbor's (lnb) delv
@inline function delv_bc(bcMask::Int_t, M, COMM, SYMM, FREE, delv::Vector{Real_t}, lnb::Vector{Index_t}, ielem)
    m = bcMask & M
    @inbounds if m == COMM || m == 0 # COMM needs comm data
        return delv[lnb[ielem]]
    elseif m == SYMM
        return delv[ielem]
    elseif m == FREE
        return Real_t(0.0)
    else
        Core.print(Core.stderr, "Error in switch at ", @__FILE__, " line ", @__LINE__, "\n")
        return Real_t(0) # ERROR - but quiets the compiler
    end
end

function CalcMonotonicQRegionForElems(domain::Domain, r::Int, ptiny::Real_t)
    monoq_limiter_mult = domain.monoq_limiter_mult
    monoq_max_slope = domain.monoq_max_slope
    qlc_monoq = domain.qlc_monoq
    qqc_monoq = domain.qqc_monoq

    @pragma "omp parallel for firstprivate(qlc_monoq, qqc_monoq, monoq_limiter_mult, monoq_max_slope, ptiny)" for i in 1:domain.regElemSize[r]
        @inbounds begin
            ielem = domain.regElemlist[r][i]
            bcMask = domain.elemBC[ielem]

            # phixi
            norm = Real_t(1.) / (domain.delv_xi[ielem] + ptiny)

            delvm = delv_bc(bcMask, XI_M, XI_M_COMM, XI_M_SYMM, XI_M_FREE, domain.delv_xi, domain.lxim, ielem)
            delvp = delv_bc(bcMask, XI_P, XI_P_COMM, XI_P_SYMM, XI_P_FREE, domain.delv_xi, domain.lxip, ielem)

            delvm = delvm * norm
            delvp = delvp * norm

            phixi = Real_t(.5) * (delvm + delvp)

            delvm *= monoq_limiter_mult
            delvp *= monoq_limiter_mult

            if delvm < phixi
                phixi = delvm
            end
            if delvp < phixi
                phixi = delvp
            end
            if phixi < Real_t(0.)
                phixi = Real_t(0.)
            end
            if phixi > monoq_max_slope
                phixi = monoq_max_slope
            end

            # phieta
            norm = Real_t(1.) / (domain.delv_eta[ielem] + ptiny)

            delvm = delv_bc(bcMask, ETA_M, ETA_M_COMM, ETA_M_SYMM, ETA_M_FREE, domain.delv_eta, domain.letam, ielem)
            delvp = delv_bc(bcMask, ETA_P, ETA_P_COMM, ETA_P_SYMM, ETA_P_FREE, domain.delv_eta, domain.letap, ielem)

            delvm = delvm * norm
            delvp = delvp * norm

            phieta = Real_t(.5) * (delvm + delvp)

            delvm *= monoq_limiter_mult
            delvp *= monoq_limiter_mult

            if delvm < phieta
                phieta = delvm
            end
            if delvp < phieta
                phieta = delvp
            end
            if phieta < Real_t(0.)
                phieta = Real_t(0.)
            end
            if phieta > monoq_max_slope
                phieta = monoq_max_slope
            end

            # phizeta
            norm = Real_t(1.) / (domain.delv_zeta[ielem] + ptiny)

            delvm = delv_bc(bcMask, ZETA_M, ZETA_M_COMM, ZETA_M_SYMM, ZETA_M_FREE, domain.delv_zeta, domain.lzetam, ielem)
            delvp = delv_bc(bcMask, ZETA_P, ZETA_P_COMM, ZETA_P_SYMM, ZETA_P_FREE, domain.delv_zeta, domain.lzetap, ielem)

            delvm = delvm * norm
            delvp = delvp * norm

            phizeta = Real_t(.5) * (delvm + delvp)

            delvm *= monoq_limiter_mult
            delvp *= monoq_limiter_mult

            if delvm < phizeta
                phizeta = delvm
            end
            if delvp < phizeta
                phizeta = delvp
            end
            if phizeta < Real_t(0.)
                phizeta = Real_t(0.)
            end
            if phizeta > monoq_max_slope
                phizeta = monoq_max_slope
            end

            # Remove length scale

            if domain.vdov[ielem] > Real_t(0.)
                qlin = Real_t(0.)
                qquad = Real_t(0.)
            else
                delvxxi = domain.delv_xi[ielem] * domain.delx_xi[ielem]
                delvxeta = domain.delv_eta[ielem] * domain.delx_eta[ielem]
                delvxzeta = domain.delv_zeta[ielem] * domain.delx_zeta[ielem]

                if delvxxi > Real_t(0.)
                    delvxxi = Real_t(0.)
                end
                if delvxeta > Real_t(0.)
                    delvxeta = Real_t(0.)
                end
                if delvxzeta > Real_t(0.)
                    delvxzeta = Real_t(0.)
                end

                rho = domain.elemMass[ielem] / (domain.volo[ielem] * domain.vnew[ielem])

                qlin = -qlc_monoq * rho *
                       (delvxxi * (Real_t(1.) - phixi) +
                        delvxeta * (Real_t(1.) - phieta) +
                        delvxzeta * (Real_t(1.) - phizeta))

                qquad = qqc_monoq * rho *
                        (delvxxi * delvxxi * (Real_t(1.) - phixi * phixi) +
                         delvxeta * delvxeta * (Real_t(1.) - phieta * phieta) +
                         delvxzeta * delvxzeta * (Real_t(1.) - phizeta * phizeta))
            end

            domain.qq[ielem] = qquad
            domain.ql[ielem] = qlin
        end
    end
end

function CalcMonotonicQForElems(domain::Domain)
    ptiny = Real_t(1.e-36)

    # calculate the monotonic q for all regions
    for r in 1:domain.numReg
        if domain.regElemSize[r] > 0
            CalcMonotonicQRegionForElems(domain, r, ptiny)
        end
    end
end

function CalcQForElems(domain::Domain)
    # MONOTONIC Q option

    numElem = domain.numElem

    if numElem != 0
        allElem = numElem +                              # local elem
                  2 * domain.sizeX * domain.sizeY +      # plane ghosts
                  2 * domain.sizeX * domain.sizeZ +      # row ghosts
                  2 * domain.sizeY * domain.sizeZ        # col ghosts

        AllocateGradients(domain, numElem, allElem)

        # Calculate velocity gradients
        CalcMonotonicQGradientsForElems(domain)

        CalcMonotonicQForElems(domain)

        # Free up memory
        DeallocateGradients(domain)

        # Don't allow excessive artificial viscosity
        idx = -1
        for i in 1:numElem
            if domain.q[i] > domain.qstop
                idx = i
                break
            end
        end

        if idx >= 0
            exit(QStopError)
        end
    end
end

function CalcPressureForElems(p_new::Vector{Real_t}, bvc::Vector{Real_t}, pbvc::Vector{Real_t},
                              e_old::Vector{Real_t}, compression::Vector{Real_t}, vnewc::Vector{Real_t},
                              pmin::Real_t, p_cut::Real_t, eosvmax::Real_t,
                              length::Index_t, regElemList::Vector{Index_t})
    @pragma "omp parallel for firstprivate(length)" for i in 1:length
        @inbounds begin
            c1s = Real_t(2.0) / Real_t(3.0)
            bvc[i] = c1s * (compression[i] + Real_t(1.))
            pbvc[i] = c1s
        end
    end

    @pragma "omp parallel for firstprivate(length, pmin, p_cut, eosvmax)" for i in 1:length
        @inbounds begin
            ielem = regElemList[i]

            p_new[i] = bvc[i] * e_old[i]

            if FABS(p_new[i]) < p_cut
                p_new[i] = Real_t(0.0)
            end

            if vnewc[ielem] >= eosvmax # impossible condition here?
                p_new[i] = Real_t(0.0)
            end

            if p_new[i] < pmin
                p_new[i] = pmin
            end
        end
    end
end

function CalcEnergyForElems(p_new::Vector{Real_t}, e_new::Vector{Real_t}, q_new::Vector{Real_t},
                            bvc::Vector{Real_t}, pbvc::Vector{Real_t},
                            p_old::Vector{Real_t}, e_old::Vector{Real_t}, q_old::Vector{Real_t},
                            compression::Vector{Real_t}, compHalfStep::Vector{Real_t},
                            vnewc::Vector{Real_t}, work::Vector{Real_t}, delvc::Vector{Real_t}, pmin::Real_t,
                            p_cut::Real_t, e_cut::Real_t, q_cut::Real_t, emin::Real_t,
                            qq_old::Vector{Real_t}, ql_old::Vector{Real_t},
                            rho0::Real_t,
                            eosvmax::Real_t,
                            length::Index_t, regElemList::Vector{Index_t})
    pHalfStep = Vector{Real_t}(undef, length)

    @pragma "omp parallel for firstprivate(length, emin)" for i in 1:length
        @inbounds begin
            e_new[i] = e_old[i] - Real_t(0.5) * delvc[i] * (p_old[i] + q_old[i]) +
                       Real_t(0.5) * work[i]

            if e_new[i] < emin
                e_new[i] = emin
            end
        end
    end

    CalcPressureForElems(pHalfStep, bvc, pbvc, e_new, compHalfStep, vnewc,
                         pmin, p_cut, eosvmax, length, regElemList)

    @pragma "omp parallel for firstprivate(length, rho0)" for i in 1:length
        @inbounds begin
            vhalf = Real_t(1.) / (Real_t(1.) + compHalfStep[i])

            if delvc[i] > Real_t(0.)
                q_new[i] = Real_t(0.) # = qq_old[i] = ql_old[i]
            else
                ssc = (pbvc[i] * e_new[i] +
                       vhalf * vhalf * bvc[i] * pHalfStep[i]) / rho0

                if ssc <= Real_t(.1111111e-36)
                    ssc = Real_t(.3333333e-18)
                else
                    ssc = SQRT(ssc)
                end

                q_new[i] = (ssc * ql_old[i] + qq_old[i])
            end

            e_new[i] = e_new[i] + Real_t(0.5) * delvc[i] *
                                  (Real_t(3.0) * (p_old[i] + q_old[i]) -
                                   Real_t(4.0) * (pHalfStep[i] + q_new[i]))
        end
    end

    @pragma "omp parallel for firstprivate(length, emin, e_cut)" for i in 1:length
        @inbounds begin
            e_new[i] += Real_t(0.5) * work[i]

            if FABS(e_new[i]) < e_cut
                e_new[i] = Real_t(0.)
            end
            if e_new[i] < emin
                e_new[i] = emin
            end
        end
    end

    CalcPressureForElems(p_new, bvc, pbvc, e_new, compression, vnewc,
                         pmin, p_cut, eosvmax, length, regElemList)

    @pragma "omp parallel for firstprivate(length, rho0, emin, e_cut)" for i in 1:length
        @inbounds begin
            sixth = Real_t(1.0) / Real_t(6.0)
            ielem = regElemList[i]

            if delvc[i] > Real_t(0.)
                q_tilde = Real_t(0.)
            else
                ssc = (pbvc[i] * e_new[i] +
                       vnewc[ielem] * vnewc[ielem] * bvc[i] * p_new[i]) / rho0

                if ssc <= Real_t(.1111111e-36)
                    ssc = Real_t(.3333333e-18)
                else
                    ssc = SQRT(ssc)
                end

                q_tilde = (ssc * ql_old[i] + qq_old[i])
            end

            e_new[i] = e_new[i] - (Real_t(7.0) * (p_old[i] + q_old[i]) -
                                   Real_t(8.0) * (pHalfStep[i] + q_new[i]) +
                                   (p_new[i] + q_tilde)) * delvc[i] * sixth

            if FABS(e_new[i]) < e_cut
                e_new[i] = Real_t(0.)
            end
            if e_new[i] < emin
                e_new[i] = emin
            end
        end
    end

    CalcPressureForElems(p_new, bvc, pbvc, e_new, compression, vnewc,
                         pmin, p_cut, eosvmax, length, regElemList)

    @pragma "omp parallel for firstprivate(length, rho0, q_cut)" for i in 1:length
        @inbounds begin
            ielem = regElemList[i]

            if delvc[i] <= Real_t(0.)
                ssc = (pbvc[i] * e_new[i] +
                       vnewc[ielem] * vnewc[ielem] * bvc[i] * p_new[i]) / rho0

                if ssc <= Real_t(.1111111e-36)
                    ssc = Real_t(.3333333e-18)
                else
                    ssc = SQRT(ssc)
                end

                q_new[i] = (ssc * ql_old[i] + qq_old[i])

                if FABS(q_new[i]) < q_cut
                    q_new[i] = Real_t(0.)
                end
            end
        end
    end

    return
end

function CalcSoundSpeedForElems(domain::Domain, vnewc::Vector{Real_t}, rho0::Real_t, enewc::Vector{Real_t},
                                pnewc::Vector{Real_t}, pbvc::Vector{Real_t}, bvc::Vector{Real_t}, ss4o3::Real_t,
                                len::Index_t, regElemList::Vector{Index_t})
    @pragma "omp parallel for firstprivate(rho0, ss4o3)" for i in 1:len
        @inbounds begin
            ielem = regElemList[i]
            ssTmp = (pbvc[i] * enewc[i] + vnewc[ielem] * vnewc[ielem] *
                                          bvc[i] * pnewc[i]) / rho0
            if ssTmp <= Real_t(.1111111e-36)
                ssTmp = Real_t(.3333333e-18)
            else
                ssTmp = SQRT(ssTmp)
            end
            domain.ss[ielem] = ssTmp
        end
    end
end

function EvalEOSForElems(domain::Domain, vnewc::Vector{Real_t}, numElemReg::Index_t,
                         regElemList::Vector{Index_t}, rep::Int)
    e_cut = domain.e_cut
    p_cut = domain.p_cut
    ss4o3 = domain.ss4o3
    q_cut = domain.q_cut

    eosvmax = domain.eosvmax
    eosvmin = domain.eosvmin
    pmin = domain.pmin
    emin = domain.emin
    rho0 = domain.refdens

    # temporaries of the size of each region's element list
    e_old = Vector{Real_t}(undef, numElemReg)
    delvc = Vector{Real_t}(undef, numElemReg)
    p_old = Vector{Real_t}(undef, numElemReg)
    q_old = Vector{Real_t}(undef, numElemReg)
    compression = Vector{Real_t}(undef, numElemReg)
    compHalfStep = Vector{Real_t}(undef, numElemReg)
    qq_old = Vector{Real_t}(undef, numElemReg)
    ql_old = Vector{Real_t}(undef, numElemReg)
    work = Vector{Real_t}(undef, numElemReg)
    p_new = Vector{Real_t}(undef, numElemReg)
    e_new = Vector{Real_t}(undef, numElemReg)
    q_new = Vector{Real_t}(undef, numElemReg)
    bvc = Vector{Real_t}(undef, numElemReg)
    pbvc = Vector{Real_t}(undef, numElemReg)

    # loop to add load imbalance based on region number
    for j in 0:rep-1
        # compress data, minimal set
        @pragma "omp parallel" begin
            @pragma "omp for nowait firstprivate(numElemReg)" for i in 1:numElemReg
                @inbounds begin
                    ielem = regElemList[i]
                    e_old[i] = domain.e[ielem]
                    delvc[i] = domain.delv[ielem]
                    p_old[i] = domain.p[ielem]
                    q_old[i] = domain.q[ielem]
                    qq_old[i] = domain.qq[ielem]
                    ql_old[i] = domain.ql[ielem]
                end
            end

            @pragma "omp for firstprivate(numElemReg)" for i in 1:numElemReg
                @inbounds begin
                    ielem = regElemList[i]
                    compression[i] = Real_t(1.) / vnewc[ielem] - Real_t(1.)
                    vchalf = vnewc[ielem] - delvc[i] * Real_t(.5)
                    compHalfStep[i] = Real_t(1.) / vchalf - Real_t(1.)
                end
            end

            # Check for v > eosvmax or v < eosvmin
            if eosvmin != Real_t(0.)
                @pragma "omp for nowait firstprivate(numElemReg, eosvmin)" for i in 1:numElemReg
                    @inbounds begin
                        ielem = regElemList[i]
                        if vnewc[ielem] <= eosvmin # impossible due to calling func?
                            compHalfStep[i] = compression[i]
                        end
                    end
                end
            end
            if eosvmax != Real_t(0.)
                @pragma "omp for nowait firstprivate(numElemReg, eosvmax)" for i in 1:numElemReg
                    @inbounds begin
                        ielem = regElemList[i]
                        if vnewc[ielem] >= eosvmax # impossible due to calling func?
                            p_old[i] = Real_t(0.)
                            compression[i] = Real_t(0.)
                            compHalfStep[i] = Real_t(0.)
                        end
                    end
                end
            end

            @pragma "omp for nowait firstprivate(numElemReg)" for i in 1:numElemReg
                @inbounds work[i] = Real_t(0.)
            end
        end
        CalcEnergyForElems(p_new, e_new, q_new, bvc, pbvc,
                           p_old, e_old, q_old, compression, compHalfStep,
                           vnewc, work, delvc, pmin,
                           p_cut, e_cut, q_cut, emin,
                           qq_old, ql_old, rho0, eosvmax,
                           numElemReg, regElemList)
    end

    @pragma "omp parallel for firstprivate(numElemReg)" for i in 1:numElemReg
        @inbounds begin
            ielem = regElemList[i]
            domain.p[ielem] = p_new[i]
            domain.e[ielem] = e_new[i]
            domain.q[ielem] = q_new[i]
        end
    end

    CalcSoundSpeedForElems(domain,
                           vnewc, rho0, e_new, p_new,
                           pbvc, bvc, ss4o3,
                           numElemReg, regElemList)
end

function ApplyMaterialPropertiesForElems(domain::Domain)
    numElem = domain.numElem

    if numElem != 0
        # Expose all of the variables needed for material evaluation
        eosvmin = domain.eosvmin
        eosvmax = domain.eosvmax
        vnewc = Vector{Real_t}(undef, numElem)
        volumeError = VolumeErrorFlag(false)

        @pragma "omp parallel" begin
            @pragma "omp for firstprivate(numElem)" for i in 1:numElem
                @inbounds vnewc[i] = domain.vnew[i]
            end

            # Bound the updated relative volumes with eosvmin/max
            if eosvmin != Real_t(0.)
                @pragma "omp for nowait firstprivate(numElem)" for i in 1:numElem
                    @inbounds if vnewc[i] < eosvmin
                        vnewc[i] = eosvmin
                    end
                end
            end

            if eosvmax != Real_t(0.)
                @pragma "omp for nowait firstprivate(numElem)" for i in 1:numElem
                    @inbounds if vnewc[i] > eosvmax
                        vnewc[i] = eosvmax
                    end
                end
            end

            # This check may not make perfect sense in LULESH, but
            # it's representative of something in the full code -
            # just leave it in, please
            @pragma "omp for nowait firstprivate(numElem)" for i in 1:numElem
                vc = @inbounds domain.v[i]
                if eosvmin != Real_t(0.)
                    if vc < eosvmin
                        vc = eosvmin
                    end
                end
                if eosvmax != Real_t(0.)
                    if vc > eosvmax
                        vc = eosvmax
                    end
                end
                if vc <= 0.
                    volumeError[] = true
                end
            end
        end
        volumeError[] && exit(VolumeError)

        for r in 1:domain.numReg
            numElemReg = domain.regElemSize[r]
            regElemList = domain.regElemlist[r]
            # Determine load imbalance for this region
            # round down the number with lowest cost
            if r - 1 < domain.numReg ÷ 2
                rep = 1
            # you don't get an expensive region unless you at least have 5 regions
            elseif r - 1 < (domain.numReg - (domain.numReg + 15) ÷ 20)
                rep = 1 + domain.cost
            # very expensive regions
            else
                rep = 10 * (1 + domain.cost)
            end
            EvalEOSForElems(domain, vnewc, numElemReg, regElemList, Int(rep))
        end
    end
end

function UpdateVolumesForElems(domain::Domain, v_cut::Real_t, length::Index_t)
    if length != 0
        @pragma "omp parallel for firstprivate(length, v_cut)" for i in 1:length
            @inbounds begin
                tmpV = domain.vnew[i]

                if FABS(tmpV - Real_t(1.0)) < v_cut
                    tmpV = Real_t(1.0)
                end

                domain.v[i] = tmpV
            end
        end
    end

    return
end

function LagrangeElements(domain::Domain, numElem::Index_t)
    CalcLagrangeElements(domain)

    # Calculate Q.  (Monotonic q option requires communication)
    CalcQForElems(domain)

    ApplyMaterialPropertiesForElems(domain)

    UpdateVolumesForElems(domain, domain.v_cut, numElem)
end

# The per-thread results start as "no constraint": entries of threads that run no
# iteration (or every entry but the first in the elided serial program) stay neutral.
function CalcCourantConstraintForElems(domain::Domain, length::Index_t, regElemlist::Vector{Index_t},
                                       qqc::Real_t, dtcourant::Real_t)
    threads = omp_get_max_threads()
    courant_elem_per_thread = fill(Index_t(-1), threads)
    dtcourant_per_thread = fill(dtcourant, threads)

    @pragma "omp parallel firstprivate(length, qqc)" begin
        qqc2 = Real_t(64.0) * qqc * qqc
        dtcourant_tmp = dtcourant
        courant_elem = Index_t(-1)

        thread_num = omp_get_thread_num()

        @pragma "omp for" for i in 1:length
            @inbounds begin
                indx = regElemlist[i]
                dtf = domain.ss[indx] * domain.ss[indx]

                if domain.vdov[indx] < Real_t(0.)
                    dtf = dtf +
                          qqc2 * domain.arealg[indx] * domain.arealg[indx] *
                          domain.vdov[indx] * domain.vdov[indx]
                end

                dtf = SQRT(dtf)
                dtf = domain.arealg[indx] / dtf

                if domain.vdov[indx] != Real_t(0.)
                    if dtf < dtcourant_tmp
                        dtcourant_tmp = dtf
                        courant_elem = indx
                    end
                end
            end
        end

        dtcourant_per_thread[thread_num+1] = dtcourant_tmp
        courant_elem_per_thread[thread_num+1] = courant_elem
    end

    for i in 2:threads
        if dtcourant_per_thread[i] < dtcourant_per_thread[1]
            dtcourant_per_thread[1] = dtcourant_per_thread[i]
            courant_elem_per_thread[1] = courant_elem_per_thread[i]
        end
    end

    return courant_elem_per_thread[1] != -1 ? dtcourant_per_thread[1] : dtcourant
end

function CalcHydroConstraintForElems(domain::Domain, length::Index_t, regElemlist::Vector{Index_t},
                                     dvovmax::Real_t, dthydro::Real_t)
    threads = omp_get_max_threads()
    hydro_elem_per_thread = fill(Index_t(-1), threads)
    dthydro_per_thread = fill(dthydro, threads)

    @pragma "omp parallel firstprivate(length, dvovmax)" begin
        dthydro_tmp = dthydro
        hydro_elem = Index_t(-1)

        thread_num = omp_get_thread_num()

        @pragma "omp for" for i in 1:length
            @inbounds begin
                indx = regElemlist[i]

                if domain.vdov[indx] != Real_t(0.)
                    dtdvov = dvovmax / (FABS(domain.vdov[indx]) + Real_t(1.e-20))

                    if dthydro_tmp > dtdvov
                        dthydro_tmp = dtdvov
                        hydro_elem = indx
                    end
                end
            end
        end

        dthydro_per_thread[thread_num+1] = dthydro_tmp
        hydro_elem_per_thread[thread_num+1] = hydro_elem
    end

    for i in 2:threads
        if dthydro_per_thread[i] < dthydro_per_thread[1]
            dthydro_per_thread[1] = dthydro_per_thread[i]
            hydro_elem_per_thread[1] = hydro_elem_per_thread[i]
        end
    end

    return hydro_elem_per_thread[1] != -1 ? dthydro_per_thread[1] : dthydro
end

function CalcTimeConstraintsForElems(domain::Domain)
    # Initialize conditions to a very large value
    domain.dtcourant = 1.0e+20
    domain.dthydro = 1.0e+20

    for r in 1:domain.numReg
        # evaluate time constraint
        domain.dtcourant = CalcCourantConstraintForElems(domain, domain.regElemSize[r],
                                                         domain.regElemlist[r],
                                                         domain.qqc,
                                                         domain.dtcourant)

        # check hydro constraint
        domain.dthydro = CalcHydroConstraintForElems(domain, domain.regElemSize[r],
                                                     domain.regElemlist[r],
                                                     domain.dvovmax,
                                                     domain.dthydro)
    end
end

function LagrangeLeapFrog(domain::Domain)
    # calculate nodal forces, accelerations, velocities, positions, with
    # applied boundary conditions and slide surface considerations
    LagrangeNodal(domain)

    # calculate element quantities (i.e. velocity gradient & q), and update
    # material states
    LagrangeElements(domain, domain.numElem)

    CalcTimeConstraintsForElems(domain)
end

function main(args::Vector{String})
    numRanks = 1
    myRank = 0

    # Set defaults that can be overridden by command line opts
    opts = cmdLineOpts(its = 9999999, nx = 30, numReg = 11, numFiles = (numRanks + 10) ÷ 9,
                       showProg = 0, quiet = 0, viz = 0, balance = 1, cost = 1)

    ParseCommandLineOptions(args, myRank, opts)

    if (myRank == 0) && (opts.quiet == 0)
        print("Running problem size ", opts.nx, "^3 per domain until completion\n")
        print("Num processors: ", numRanks, "\n")
        print("Num threads: ", omp_get_max_threads(), "\n")
        print("Total number of elements: ", Int64(numRanks) * opts.nx * opts.nx * opts.nx, " \n\n")
        print("To run other sizes, use -s <integer>.\n")
        print("To run a fixed number of iterations, use -i <integer>.\n")
        print("To run a more or less balanced region set, use -b <integer>.\n")
        print("To change the relative costs of regions, use -c <integer>.\n")
        print("To print out progress, use -p\n")
        print("To write an output file for VisIt, use -v\n")
        print("See help (-h) for more options\n\n")
    end

    # Set up the mesh and decompose. Assumes regular cubes for now
    col, row, plane, side = InitMeshDecomp(numRanks, myRank)

    # Build the main data structure and initialize it
    locDom = Domain(numRanks, col, row, plane, opts.nx, side, opts.numReg, opts.balance, opts.cost)

    # compiled before the timer starts
    precompile(TimeIncrement, (Domain,))
    precompile(LagrangeLeapFrog, (Domain,))

    # BEGIN timestep to solution
    start = Libc.TimeVal()
    while (locDom.time < locDom.stoptime) && (locDom.cycle < opts.its)
        TimeIncrement(locDom)
        LagrangeLeapFrog(locDom)

        if (opts.showProg != 0) && (opts.quiet == 0) && (myRank == 0)
            @printf("cycle = %d, time = %e, dt=%e\n", locDom.cycle, locDom.time, locDom.deltatime)
        end
    end

    # Use reduced max elapsed time
    stop = Libc.TimeVal()
    elapsed_time = Float64(stop.sec - start.sec) + Float64(stop.usec - start.usec) / 1000000
    elapsed_timeG = elapsed_time

    if (myRank == 0) && (opts.quiet == 0)
        VerifyAndWriteFinalOutput(elapsed_timeG, locDom, opts.nx, numRanks)
    end

    return 0
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
