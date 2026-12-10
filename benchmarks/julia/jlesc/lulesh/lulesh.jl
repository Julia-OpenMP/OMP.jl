# jlesc lulesh: port of jlesc/openmp/lulesh/lulesh.cc (BSD-3-Clause), USE_TARGET=1 backend
using OMP, Printf

include(joinpath(@__DIR__, "..", "common", "tasking.jl"))
include(joinpath(@__DIR__, "lulesh-domain.jl"))
include(joinpath(@__DIR__, "lulesh-init.jl"))
include(joinpath(@__DIR__, "lulesh-util.jl"))
include(joinpath(@__DIR__, "energy.jl"))

const THREADS = 256

const ZERO  = Real_t(0)
const HALF  = Real_t(0.5)
const ONE   = Real_t(1.0)
const THREE = Real_t(3.0)
const FOUR  = Real_t(4.0)
const C1    = Real_t(.1111111e-36)
const C2    = Real_t(.3333333e-18)
const SEVEN = Real_t(7.0)
const EIGHT = Real_t(8.0)
const C1S   = Real_t(2.0 / 3.0)
const SIXTH = Real_t(1.0 / 6.0)

const PTINY = Real_t(1e-36)

function warmup()
    N = 1024
    # run an axpy to warmup the offload runtime (H2D/kernel/D2H, sync and async)
    x = Vector{Float64}(undef, N)

    @pragma "omp parallel num_threads(2)" begin
        # Init
        @pragma "omp single" begin
            @pragma "omp target enter data map(alloc: x)"
        end

        # Synchronous version
        @pragma "omp single" begin
            @pragma "omp target update to(x)"

            @pragma "omp target teams distribute parallel for map(present: x)" for i in 1:N
                @inbounds x[i] = x[i] * 2
            end

            @pragma "omp target update from(x)"
        end

        # Asynchronous version
        @pragma "omp single" begin
            @pragma "omp target update to(x) depend(out: x) nowait"

            @pragma "omp target teams distribute parallel for depend(out: x) nowait map(present: x)" for i in 1:N
                @inbounds x[i] = x[i] * 2
            end

            @pragma "omp target update from(x) nowait depend(in: x)"
        end

        # Deinit
        @pragma "omp single" begin
            @pragma "omp target exit data map(release: x)"
        end
    end
end

#=== Work routines (device code): fixed-size element arrays are 8-tuples ===#

# a[o+1:o+8], a at the 8 nodes `nd`, and a[o+1:o+8] = t
@inline load8(a, o) = @inbounds (a[o+1], a[o+2], a[o+3], a[o+4], a[o+5], a[o+6], a[o+7], a[o+8])
@inline gather8(a, nd) = @inbounds (a[nd[1]], a[nd[2]], a[nd[3]], a[nd[4]], a[nd[5]], a[nd[6]], a[nd[7]], a[nd[8]])
@inline function store8!(a, o, t)
    @inbounds a[o+1], a[o+2], a[o+3], a[o+4], a[o+5], a[o+6], a[o+7], a[o+8] = t
    return nothing
end

@inline dot8(a, b) = a[1] * b[1] + a[2] * b[2] + a[3] * b[3] + a[4] * b[4] +
                     a[5] * b[5] + a[6] * b[6] + a[7] * b[7] + a[8] * b[8]

# Returns ((b[0], b[1], b[2]), volume).
@inline function CalcElemShapeFunctionDerivatives(x, y, z)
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

    # partials: by symmetry, (6,7,4,5) = - (0,1,2,3)
    b00 = -cjxxi - cjxet - cjxze
    b01 = cjxxi - cjxet - cjxze
    b02 = cjxxi + cjxet - cjxze
    b03 = -cjxxi + cjxet - cjxze
    b0 = (b00, b01, b02, b03, -b02, -b03, -b00, -b01)

    b10 = -cjyxi - cjyet - cjyze
    b11 = cjyxi - cjyet - cjyze
    b12 = cjyxi + cjyet - cjyze
    b13 = -cjyxi + cjyet - cjyze
    b1 = (b10, b11, b12, b13, -b12, -b13, -b10, -b11)

    b20 = -cjzxi - cjzet - cjzze
    b21 = cjzxi - cjzet - cjzze
    b22 = cjzxi + cjzet - cjzze
    b23 = -cjzxi + cjzet - cjzze
    b2 = (b20, b21, b22, b23, -b22, -b23, -b20, -b21)

    # jacobian determinant (volume)
    volume = Real_t(8.) * (fjxet * cjxet + fjyet * cjyet + fjzet * cjzet)
    return (b0, b1, b2), volume
end

@inline function SumElemFaceNormal(x0, y0, z0, x1, y1, z1, x2, y2, z2, x3, y3, z3)
    bisectX0 = Real_t(0.5) * (x3 + x2 - x1 - x0)
    bisectY0 = Real_t(0.5) * (y3 + y2 - y1 - y0)
    bisectZ0 = Real_t(0.5) * (z3 + z2 - z1 - z0)
    bisectX1 = Real_t(0.5) * (x2 + x1 - x3 - x0)
    bisectY1 = Real_t(0.5) * (y2 + y1 - y3 - y0)
    bisectZ1 = Real_t(0.5) * (z2 + z1 - z3 - z0)
    areaX = Real_t(0.25) * (bisectY0 * bisectZ1 - bisectZ0 * bisectY1)
    areaY = Real_t(0.25) * (bisectZ0 * bisectX1 - bisectX0 * bisectZ1)
    areaZ = Real_t(0.25) * (bisectX0 * bisectY1 - bisectY0 * bisectX1)
    return areaX, areaY, areaZ
end

# Adds `a` to the entries n0..n3 of the 8-tuple `p`.
@inline addface(p, a, n0, n1, n2, n3) =
    ntuple(i -> (i == n0 || i == n1 || i == n2 || i == n3) ? p[i] + a : p[i], Val(8))

@inline function SumElemFaceNormal(pf, x, y, z, n0, n1, n2, n3)
    pfx, pfy, pfz = pf
    areaX, areaY, areaZ = SumElemFaceNormal(x[n0], y[n0], z[n0], x[n1], y[n1], z[n1],
                                            x[n2], y[n2], z[n2], x[n3], y[n3], z[n3])
    return (addface(pfx, areaX, n0, n1, n2, n3), addface(pfy, areaY, n0, n1, n2, n3),
            addface(pfz, areaZ, n0, n1, n2, n3))
end

# Returns (pfx, pfy, pfz).
@inline function CalcElemNodeNormals(x, y, z)
    zero8 = ntuple(_ -> Real_t(0.0), Val(8))
    pf = (zero8, zero8, zero8)
    pf = SumElemFaceNormal(pf, x, y, z, 1, 2, 3, 4) # face one: nodes 0, 1, 2, 3
    pf = SumElemFaceNormal(pf, x, y, z, 1, 5, 6, 2) # face two: nodes 0, 4, 5, 1
    pf = SumElemFaceNormal(pf, x, y, z, 2, 6, 7, 3) # face three: nodes 1, 5, 6, 2
    pf = SumElemFaceNormal(pf, x, y, z, 3, 7, 8, 4) # face four: nodes 2, 6, 7, 3
    pf = SumElemFaceNormal(pf, x, y, z, 4, 8, 5, 1) # face five: nodes 3, 7, 4, 0
    pf = SumElemFaceNormal(pf, x, y, z, 5, 8, 7, 6) # face six: nodes 4, 7, 6, 5
    return pf
end

# Returns (fx, fy, fz).
@inline function SumElemStressesToNodeForces(B, stress_xx, stress_yy, stress_zz)
    return (ntuple(i -> -(stress_xx * B[1][i]), Val(8)),
            ntuple(i -> -(stress_yy * B[2][i]), Val(8)),
            ntuple(i -> -(stress_zz * B[3][i]), Val(8)))
end

# Returns (dvdx, dvdy, dvdz).
@inline function VoluDer(x0, x1, x2, x3, x4, x5, y0, y1, y2, y3, y4, y5, z0, z1, z2, z3, z4, z5)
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

@inline VoluDer(x, y, z, a, b, c, d, e, f) =
    VoluDer(x[a], x[b], x[c], x[d], x[e], x[f], y[a], y[b], y[c], y[d], y[e], y[f],
            z[a], z[b], z[c], z[d], z[e], z[f])

# Returns (dvdx, dvdy, dvdz).
@inline function CalcElemVolumeDerivative(x, y, z)
    d0 = VoluDer(x, y, z, 2, 3, 4, 5, 6, 8)
    d3 = VoluDer(x, y, z, 1, 2, 3, 8, 5, 7)
    d2 = VoluDer(x, y, z, 4, 1, 2, 7, 8, 6)
    d1 = VoluDer(x, y, z, 3, 4, 1, 6, 7, 5)
    d4 = VoluDer(x, y, z, 8, 7, 6, 1, 4, 2)
    d5 = VoluDer(x, y, z, 5, 8, 7, 2, 1, 3)
    d6 = VoluDer(x, y, z, 6, 5, 8, 3, 2, 4)
    d7 = VoluDer(x, y, z, 7, 6, 5, 4, 3, 1)
    return ((d0[1], d1[1], d2[1], d3[1], d4[1], d5[1], d6[1], d7[1]),
            (d0[2], d1[2], d2[2], d3[2], d4[2], d5[2], d6[2], d7[2]),
            (d0[3], d1[3], d2[3], d3[3], d4[3], d5[3], d6[3], d7[3]))
end

@inline TRIPLE_PRODUCT(x1, y1, z1, x2, y2, z2, x3, y3, z3) =
    x1 * (y2 * z3 - z2 * y3) + x2 * (z1 * y3 - y1 * z3) + x3 * (y1 * z2 - z1 * y2)

@inline function CalcElemVolume(x0, x1, x2, x3, x4, x5, x6, x7,
                                y0, y1, y2, y3, y4, y5, y6, y7,
                                z0, z1, z2, z3, z4, z5, z6, z7)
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

    volume = TRIPLE_PRODUCT(dx31 + dx72, dx63, dx20, dy31 + dy72, dy63, dy20, dz31 + dz72, dz63, dz20) +
             TRIPLE_PRODUCT(dx43 + dx57, dx64, dx70, dy43 + dy57, dy64, dy70, dz43 + dz57, dz64, dz70) +
             TRIPLE_PRODUCT(dx14 + dx25, dx61, dx50, dy14 + dy25, dy61, dy50, dz14 + dz25, dz61, dz50)

    volume *= twelveth

    return volume
end

@inline CalcElemVolume(x::NTuple{8,Real_t}, y::NTuple{8,Real_t}, z::NTuple{8,Real_t}) =
    CalcElemVolume(x..., y..., z...)

@inline function AreaFace(x0, x1, x2, x3, y0, y1, y2, y3, z0, z1, z2, z3)
    fx = (x2 - x0) - (x3 - x1)
    fy = (y2 - y0) - (y3 - y1)
    fz = (z2 - z0) - (z3 - z1)
    gx = (x2 - x0) + (x3 - x1)
    gy = (y2 - y0) + (y3 - y1)
    gz = (z2 - z0) + (z3 - z1)
    area = (fx * fx + fy * fy + fz * fz) *
           (gx * gx + gy * gy + gz * gz) -
           (fx * gx + fy * gy + fz * gz) *
           (fx * gx + fy * gy + fz * gz)
    return area
end

@inline AreaFace(x, y, z, n0, n1, n2, n3) =
    AreaFace(x[n0], x[n1], x[n2], x[n3], y[n0], y[n1], y[n2], y[n3], z[n0], z[n1], z[n2], z[n3])

# The C max macro (not Base.max, which differs on NaN and signed zeros).
@inline cmax(a, b) = a > b ? a : b

@inline function CalcElemCharacteristicLength(x, y, z, volume)
    charLength = Real_t(0.0)

    charLength = cmax(AreaFace(x, y, z, 1, 2, 3, 4), charLength)
    charLength = cmax(AreaFace(x, y, z, 5, 6, 7, 8), charLength)
    charLength = cmax(AreaFace(x, y, z, 1, 2, 6, 5), charLength)
    charLength = cmax(AreaFace(x, y, z, 2, 3, 7, 6), charLength)
    charLength = cmax(AreaFace(x, y, z, 3, 4, 8, 7), charLength)
    charLength = cmax(AreaFace(x, y, z, 4, 1, 5, 8), charLength)

    charLength = Real_t(4.0) * volume / sqrt(charLength)

    return charLength
end

@inline VelocityGradientTerm(pf, vel) =
    pf[1] * (vel[1] - vel[7]) + pf[2] * (vel[2] - vel[8]) + pf[3] * (vel[3] - vel[5]) + pf[4] * (vel[4] - vel[6])

# Returns d[0:5].
@inline function CalcElemVelocityGradient(xvel, yvel, zvel, b, detJ)
    inv_detJ = Real_t(1.0) / detJ
    pfx, pfy, pfz = b

    d0 = inv_detJ * VelocityGradientTerm(pfx, xvel)
    d1 = inv_detJ * VelocityGradientTerm(pfy, yvel)
    d2 = inv_detJ * VelocityGradientTerm(pfz, zvel)

    dyddx = inv_detJ * VelocityGradientTerm(pfx, yvel)
    dxddy = inv_detJ * VelocityGradientTerm(pfy, xvel)
    dzddx = inv_detJ * VelocityGradientTerm(pfx, zvel)
    dxddz = inv_detJ * VelocityGradientTerm(pfz, xvel)
    dzddy = inv_detJ * VelocityGradientTerm(pfy, zvel)
    dyddz = inv_detJ * VelocityGradientTerm(pfz, yvel)

    d5 = Real_t(.5) * (dxddy + dyddx)
    d4 = Real_t(.5) * (dxddz + dzddx)
    d3 = Real_t(.5) * (dzddy + dyddz)
    return (d0, d1, d2, d3, d4, d5)
end

# hourgam[i1][n] = C hourgam[n][i1] of an element.
@inline function CalcHourglassModes(x8n, y8n, z8n, dvdx, dvdy, dvdz, gamma, volinv)
    return ntuple(Val(4)) do i1
        g = load8(gamma, 8 * (i1 - 1))
        hourmodx = dot8(x8n, g)
        hourmody = dot8(y8n, g)
        hourmodz = dot8(z8n, g)
        ntuple(n -> g[n] - volinv * (dvdx[n] * hourmodx + dvdy[n] * hourmody + dvdz[n] * hourmodz), Val(8))
    end
end

@inline function CalcHourglassForce(hourgam, vel, coefficient)
    h = ntuple(i -> dot8(hourgam[i], vel), Val(4))
    return ntuple(n -> coefficient * (hourgam[1][n] * h[1] + hourgam[2][n] * h[2] +
                                      hourgam[3][n] * h[3] + hourgam[4][n] * h[4]), Val(8))
end

@inline sub8(x, a, v) = ntuple(j -> x[j] - a * v[j], Val(8))

# First index of the block of size `bs` holding index `i`.
blockof(i, bs) = ((i - 1) ÷ bs) * bs + 1

#=== One cycle: TimeIncrement + LagrangeLeapFrog, as asynchronous target tasks ===#

function cycle_tasks(d::Domain, w)
    (; x, y, z, xd, yd, zd, xdd, ydd, zdd, fx, fy, fz, nodalMass, symmX, symmY, symmZ, nodelist,
       lxim, lxip, letam, letap, lzetam, lzetap, elemBC, dxx, dyy, dzz, delv_xi, delv_eta, delv_zeta,
       delx_xi, delx_eta, delx_zeta, e, p, q, ql, qq, v, volo, delv, vdov, arealg, ss, elemMass, elemRep,
       nodeElemStart, nodeElemCornerList, regElemlist, numElem, numNode, numReg) = d
    (; hgcoef, monoq_limiter_mult, monoq_max_slope, qlc_monoq, qqc_monoq, qqc, qstop, e_cut, p_cut,
       q_cut, v_cut, u_cut, eosvmax, eosvmin, pmin, emin, dvovmax, dtfixed, stoptime,
       deltatimemultlb, deltatimemultub, dtmax) = d
    rho0 = d.refdens
    (; fx_elem, fy_elem, fz_elem, dvdx, dvdy, dvdz, x8n, y8n, z8n, determ, vnew, sigxx, sigyy, sigzz,
       gamma, time, cycle, deltatime, dtcourant, dthydro, vol_error, qstop_error, dtcourant_reduc,
       dtcourant_elem_reduc, dthydro_reduc, dthydro_elem_reduc, EBS, NBS, numNodeBC, elem_teams,
       node_teams, s1, s2, s3, dep_x_y_z, dep_xd_yd_zd, dep_fx_fy_fz_elem, dep_xdd, dep_ydd, dep_zdd,
       dep_delv_xi, dep_delv_eta, dep_delv_zeta, dep_dts) = w

    #==== TimeIncrement ====#

    @pragma "omp target replayable(USE_TASKGRAPH) nowait
             depend(in: dtcourant[1], dthydro[1], deltatime[1]) depend(out: deltatime[1], time[1], cycle[1])
             map(present: time, cycle, deltatime, dtcourant, dthydro)" begin
        @inbounds begin
            targetdt = stoptime - time[1]

            if (dtfixed <= Real_t(0.0)) && (cycle[1] != Int32(0))
                olddt = deltatime[1]

                gnewdt = Real_t(1.0e+20)
                if dtcourant[1] < gnewdt
                    gnewdt = dtcourant[1] / Real_t(2.0)
                end
                if dthydro[1] < gnewdt
                    gnewdt = dthydro[1] * Real_t(2.0) / Real_t(3.0)
                end

                newdt = gnewdt

                ratio = newdt / olddt
                if ratio >= Real_t(1.0)
                    if ratio < deltatimemultlb
                        newdt = olddt
                    elseif ratio > deltatimemultub
                        newdt = olddt * deltatimemultub
                    end
                end

                if newdt > dtmax
                    newdt = dtmax
                end
                deltatime[1] = newdt
            end

            # try to prevent very small scaling on the next cycle
            if (targetdt > deltatime[1]) && (targetdt < (Real_t(4.0) * deltatime[1] / Real_t(3.0)))
                targetdt = Real_t(2.0) * deltatime[1] / Real_t(3.0)
            end

            if targetdt < deltatime[1]
                deltatime[1] = targetdt
            end

            time[1] += deltatime[1]

            cycle[1] += Int32(1)
        end
    end

    @pragma "omp target update replayable(USE_TASKGRAPH) nowait from(deltatime, time, cycle)
             depend(inout: deltatime[1], time[1], cycle[1])"

    #==== LagrangeLeapFrog / LagrangeNodal / CalcForceForNodes / CalcVolumeForceForElems ====#

    # Sum contributions to total stress tensor
    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: q[b], p[b]) depend(out: sigxx[b])
                 map(present: p, q, sigxx, sigyy, sigzz) num_teams(elem_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds sigxx[i] = sigyy[i] = sigzz[i] = -p[i] - q[i]
        end
    end

    #==== IntegrateStressForElems ====#

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        dxyz = dep_x_y_z[(b-1)÷EBS+1]
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: sigxx[b]) depend(iterator(it = 1:length(dxyz)), in: x[dxyz[it]])
                 depend(out: fx_elem[8*(b-1)+1], determ[b])
                 map(present: nodelist, x, y, z, determ, sigxx, sigyy, sigzz, fx_elem, fy_elem, fz_elem)
                 num_teams(elem_teams) thread_limit(THREADS)" for k in b:eb
            @inbounds begin
                nd = load8(nodelist, 8 * (k - 1))
                determ[k] = Real_t(10.0)

                # get nodal coordinates from global arrays and copy into local arrays
                x_local = gather8(x, nd)
                y_local = gather8(y, nd)
                z_local = gather8(z, nd)

                # volume calculation involves extra work for numerical consistency
                _, determ[k] = CalcElemShapeFunctionDerivatives(x_local, y_local, z_local)

                B = CalcElemNodeNormals(x_local, y_local, z_local)

                # each element writes its own copy of the nodal forces (no write conflicts)
                fx_local, fy_local, fz_local = SumElemStressesToNodeForces(B, sigxx[k], sigyy[k], sigzz[k])
                store8!(fx_elem, 8 * (k - 1), fx_local)
                store8!(fy_elem, 8 * (k - 1), fy_local)
                store8!(fz_elem, 8 * (k - 1), fz_local)
            end
        end
    end

    for b in 1:NBS:numNode
        eb = min(b + NBS - 1, numNode)
        dfe = dep_fx_fy_fz_elem[(b-1)÷NBS+1]
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(iterator(it = 1:length(dfe)), in: fx_elem[dfe[it]]) depend(out: fx[b])
                 map(present: nodeElemStart, nodeElemCornerList, fx_elem, fy_elem, fz_elem, fx, fy, fz)
                 num_teams(node_teams) thread_limit(THREADS)" for gnode in b:eb
            @inbounds begin
                fx_tmp = Real_t(0.0)
                fy_tmp = Real_t(0.0)
                fz_tmp = Real_t(0.0)
                for i in nodeElemStart[gnode]:nodeElemStart[gnode+1]-1
                    elem = nodeElemCornerList[i]
                    fx_tmp += fx_elem[elem]
                    fy_tmp += fy_elem[elem]
                    fz_tmp += fz_elem[elem]
                end
                fx[gnode] = fx_tmp
                fy[gnode] = fy_tmp
                fz[gnode] = fz_tmp
            end
        end
    end

    #==== CalcHourglassControlForElems ====#

    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(out: vol_error[1]) map(present: vol_error)" begin
        @inbounds vol_error[1] = Cint(-1)
    end

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        dxyz = dep_x_y_z[(b-1)÷EBS+1]
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: v[b], vol_error[1]) depend(iterator(it = 1:length(dxyz)), in: x[dxyz[it]])
                 depend(out: determ[b], dvdx[8*(b-1)+1], x8n[8*(b-1)+1])
                 map(present: vol_error, nodelist, x, y, z, volo, v, determ, dvdx, dvdy, dvdz, x8n, y8n, z8n)
                 num_teams(elem_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds begin
                nd = load8(nodelist, 8 * (i - 1))
                x1 = gather8(x, nd)
                y1 = gather8(y, nd)
                z1 = gather8(z, nd)

                pfx, pfy, pfz = CalcElemVolumeDerivative(x1, y1, z1)

                # load into temporary storage for FB Hour Glass control
                jj = 8 * (i - 1)
                store8!(dvdx, jj, pfx)
                store8!(dvdy, jj, pfy)
                store8!(dvdz, jj, pfz)
                store8!(x8n, jj, x1)
                store8!(y8n, jj, y1)
                store8!(z8n, jj, z1)

                determ[i] = volo[i] * v[i]

                # check for negative volumes
                if v[i] <= Real_t(0.0)
                    vol_error[1] = (i - 1) % Cint
                end
            end
        end
    end

    @pragma "omp target update replayable(USE_TASKGRAPH) from(vol_error) nowait depend(inout: vol_error[1])"

    @pragma "omp task replayable(USE_TASKGRAPH) depend(in: vol_error[1])" begin
        if vol_error[1] >= 0
            @printf("VolumeError: negative volumn\n")
        end
    end

    if hgcoef > Real_t(0.0)
        for b in 1:EBS:numElem
            eb = min(b + EBS - 1, numElem)
            dxd = dep_xd_yd_zd[(b-1)÷EBS+1]
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(in: determ[b], x8n[8*(b-1)+1], ss[b], dvdx[8*(b-1)+1])
                     depend(iterator(it = 1:length(dxd)), in: xd[dxd[it]]) depend(out: fx_elem[8*(b-1)+1])
                     map(present: gamma, nodelist, determ, x8n, y8n, z8n, dvdx, dvdy, dvdz, ss, elemMass,
                                  xd, yd, zd, fx_elem, fy_elem, fz_elem)
                     num_teams(elem_teams) thread_limit(THREADS)" for i2 in b:eb
                @inbounds begin
                    i3 = 8 * (i2 - 1)
                    nd = load8(nodelist, i3)

                    volinv = ONE / determ[i2]

                    hourgam = CalcHourglassModes(load8(x8n, i3), load8(y8n, i3), load8(z8n, i3),
                                                 load8(dvdx, i3), load8(dvdy, i3), load8(dvdz, i3),
                                                 gamma, volinv)

                    # compute forces
                    ss1 = ss[i2]
                    mass1 = elemMass[i2]
                    volume13 = cbrt(determ[i2])

                    xd1 = gather8(xd, nd)
                    yd1 = gather8(yd, nd)
                    zd1 = gather8(zd, nd)

                    coefficient = hgcoef * Real_t(-0.01) * ss1 * mass1 / volume13

                    # each element writes its own copy of the nodal forces (no write conflicts)
                    store8!(fx_elem, i3, CalcHourglassForce(hourgam, xd1, coefficient))
                    store8!(fy_elem, i3, CalcHourglassForce(hourgam, yd1, coefficient))
                    store8!(fz_elem, i3, CalcHourglassForce(hourgam, zd1, coefficient))
                end
            end
        end

        for b in 1:NBS:numNode
            eb = min(b + NBS - 1, numNode)
            dfe = dep_fx_fy_fz_elem[(b-1)÷NBS+1]
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dfe)), in: fx_elem[dfe[it]]) depend(out: fx[b])
                     map(present: nodeElemStart, nodeElemCornerList, fx_elem, fy_elem, fz_elem, fx, fy, fz)
                     num_teams(node_teams) thread_limit(THREADS)" for gnode in b:eb
                @inbounds begin
                    fx_tmp = Real_t(0.0)
                    fy_tmp = Real_t(0.0)
                    fz_tmp = Real_t(0.0)
                    for i in nodeElemStart[gnode]:nodeElemStart[gnode+1]-1
                        elem = nodeElemCornerList[i]
                        fx_tmp += fx_elem[elem]
                        fy_tmp += fy_elem[elem]
                        fz_tmp += fz_elem[elem]
                    end
                    fx[gnode] += fx_tmp
                    fy[gnode] += fy_tmp
                    fz[gnode] += fz_tmp
                end
            end
        end
    end

    #==== CalcAccelerationForNodes ====#

    for b in 1:NBS:numNode
        eb = min(b + NBS - 1, numNode)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: fx[b]) depend(out: xdd[b])
                 map(present: nodalMass, fx, fy, fz, xdd, ydd, zdd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds begin
                one_over_nMass = Real_t(1.) / nodalMass[i]
                xdd[i] = fx[i] * one_over_nMass
                ydd[i] = fy[i] * one_over_nMass
                zdd[i] = fz[i] * one_over_nMass
            end
        end
    end

    #==== ApplyAccelerationBoundaryConditionsForNodes ====#

    for b in 1:NBS:numNodeBC
        eb = min(b + NBS - 1, numNodeBC)
        nb = (b - 1) ÷ NBS + 1
        dx_ = dep_xdd[nb]
        dy_ = dep_ydd[nb]
        dz_ = dep_zdd[nb]
        if s1 && s2 && s3 # 0 0 0
        elseif !s1 && s2 && s3 # 1 0 0
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dx_)), inout: xdd[dx_[it]])
                     map(present: symmX, xdd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds xdd[symmX[i]] = Real_t(0.0)
            end
        elseif s1 && !s2 && s3 # 0 1 0
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dy_)), inout: ydd[dy_[it]])
                     map(present: symmY, ydd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds ydd[symmY[i]] = Real_t(0.0)
            end
        elseif s1 && s2 && !s3 # 0 0 1
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dz_)), inout: zdd[dz_[it]])
                     map(present: symmZ, zdd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds zdd[symmZ[i]] = Real_t(0.0)
            end
        elseif !s1 && !s2 && s3 # 1 1 0
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dx_)), inout: xdd[dx_[it]])
                     depend(iterator(it = 1:length(dy_)), inout: ydd[dy_[it]])
                     map(present: symmX, symmY, xdd, ydd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds begin
                    xdd[symmX[i]] = Real_t(0.0)
                    ydd[symmY[i]] = Real_t(0.0)
                end
            end
        elseif !s1 && s2 && !s3 # 1 0 1
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dx_)), inout: xdd[dx_[it]])
                     depend(iterator(it = 1:length(dz_)), inout: zdd[dz_[it]])
                     map(present: symmX, symmZ, xdd, zdd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds begin
                    xdd[symmX[i]] = Real_t(0.0)
                    zdd[symmZ[i]] = Real_t(0.0)
                end
            end
        elseif s1 && !s2 && !s3 # 0 1 1
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dy_)), inout: ydd[dy_[it]])
                     depend(iterator(it = 1:length(dz_)), inout: zdd[dz_[it]])
                     map(present: symmY, symmZ, ydd, zdd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds begin
                    ydd[symmY[i]] = Real_t(0.0)
                    zdd[symmZ[i]] = Real_t(0.0)
                end
            end
        elseif !s1 && !s2 && !s3 # 1 1 1
            @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                     depend(iterator(it = 1:length(dx_)), inout: xdd[dx_[it]])
                     depend(iterator(it = 1:length(dy_)), inout: ydd[dy_[it]])
                     depend(iterator(it = 1:length(dz_)), inout: zdd[dz_[it]])
                     map(present: symmX, symmY, symmZ, xdd, ydd, zdd)
                     num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
                @inbounds begin
                    xdd[symmX[i]] = Real_t(0.0)
                    ydd[symmY[i]] = Real_t(0.0)
                    zdd[symmZ[i]] = Real_t(0.0)
                end
            end
        end
    end

    #==== CalcVelocityForNodes ====#

    for b in 1:NBS:numNode
        eb = min(b + NBS - 1, numNode)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: xdd[b], ydd[b], zdd[b], deltatime[1]) depend(inout: xd[b])
                 map(present: deltatime, xdd, ydd, zdd, xd, yd, zd) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds begin
                xdtmp = xd[i] + xdd[i] * deltatime[1]
                if abs(xdtmp) < u_cut
                    xdtmp = Real_t(0.0)
                end
                xd[i] = xdtmp

                ydtmp = yd[i] + ydd[i] * deltatime[1]
                if abs(ydtmp) < u_cut
                    ydtmp = Real_t(0.0)
                end
                yd[i] = ydtmp

                zdtmp = zd[i] + zdd[i] * deltatime[1]
                if abs(zdtmp) < u_cut
                    zdtmp = Real_t(0.0)
                end
                zd[i] = zdtmp
            end
        end
    end

    #==== CalcPositionForNodes ====#

    for b in 1:NBS:numNode
        eb = min(b + NBS - 1, numNode)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: xd[b], deltatime[1]) depend(inout: x[b])
                 map(present: deltatime, xd, yd, zd, x, y, z) num_teams(node_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds begin
                x[i] += xd[i] * deltatime[1]
                y[i] += yd[i] * deltatime[1]
                z[i] += zd[i] * deltatime[1]
            end
        end
    end

    #==== LagrangeElements / CalcKinematicsForElems ====#

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        dxyz = dep_x_y_z[(b-1)÷EBS+1]
        dxd = dep_xd_yd_zd[(b-1)÷EBS+1]
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: v[b], deltatime[1]) depend(iterator(it = 1:length(dxyz)), in: x[dxyz[it]])
                 depend(iterator(it = 1:length(dxd)), in: xd[dxd[it]])
                 depend(out: vnew[b], delv[b], arealg[b], dxx[b])
                 map(present: deltatime, nodelist, x, y, z, xd, yd, zd, volo, v, vnew, delv, arealg, dxx, dyy, dzz)
                 num_teams(elem_teams) thread_limit(THREADS)" for k in b:eb
            @inbounds begin
                nd = load8(nodelist, 8 * (k - 1))

                # get nodal coordinates from global arrays and copy into local arrays
                x_local = gather8(x, nd)
                y_local = gather8(y, nd)
                z_local = gather8(z, nd)

                # volume calculations
                volume = CalcElemVolume(x_local, y_local, z_local)
                relativeVolume = volume / volo[k]
                vnew[k] = relativeVolume
                delv[k] = relativeVolume - v[k]

                # set characteristic length
                arealg[k] = CalcElemCharacteristicLength(x_local, y_local, z_local, volume)

                # get nodal velocities from global array and copy into local arrays
                xd_local = gather8(xd, nd)
                yd_local = gather8(yd, nd)
                zd_local = gather8(zd, nd)

                dt2 = Real_t(0.5) * deltatime[1]
                x_local = sub8(x_local, dt2, xd_local)
                y_local = sub8(y_local, dt2, yd_local)
                z_local = sub8(z_local, dt2, zd_local)

                B, detJ = CalcElemShapeFunctionDerivatives(x_local, y_local, z_local)

                D = CalcElemVelocityGradient(xd_local, yd_local, zd_local, B, detJ)

                # put velocity gradient quantities into their global arrays
                dxx[k] = D[1]
                dyy[k] = D[2]
                dzz[k] = D[3]
            end
        end
    end

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target update replayable(USE_TASKGRAPH) from(arealg[b:eb]) nowait depend(inout: arealg[b])"
    end

    @pragma "omp target replayable(USE_TASKGRAPH) nowait map(present: vol_error)" begin
        @inbounds vol_error[1] = Cint(-1)
    end

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: dxx[b]) depend(out: dxx[b], vdov[b])
                 map(present: vol_error, dxx, dyy, dzz, vdov, vnew) num_teams(elem_teams) thread_limit(THREADS)" for k in b:eb
            @inbounds begin
                vvdov = dxx[k] + dyy[k] + dzz[k]
                vdovthird = vvdov / Real_t(3.0)

                vdov[k] = vvdov
                dxx[k] -= vdovthird
                dyy[k] -= vdovthird
                dzz[k] -= vdovthird

                if vnew[k] <= Real_t(0.0)
                    vol_error[1] = (k - 1) % Cint
                end
            end
        end
    end

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target update replayable(USE_TASKGRAPH) from(vdov[b:eb]) nowait depend(inout: vdov[b])"
    end

    @pragma "omp target update replayable(USE_TASKGRAPH) from(vol_error) nowait depend(inout: vol_error[1])"

    @pragma "omp task replayable(USE_TASKGRAPH) depend(in: vol_error[1])" begin
        if vol_error[1] >= 0
            @printf("VolumeError: negative volumn\n")
        end
    end

    #==== CalcQForElems / CalcMonotonicQGradientsForElems ====#

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        dxyz = dep_x_y_z[(b-1)÷EBS+1]
        dxd = dep_xd_yd_zd[(b-1)÷EBS+1]
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: vnew[b]) depend(iterator(it = 1:length(dxyz)), in: x[dxyz[it]])
                 depend(iterator(it = 1:length(dxd)), in: xd[dxd[it]])
                 depend(out: delv_xi[b], delv_eta[b], delv_zeta[b], delx_xi[b], delx_eta[b], delx_zeta[b])
                 map(present: nodelist, x, y, z, xd, yd, zd, volo, vnew, delv_xi[1:numElem], delv_eta[1:numElem],
                              delv_zeta[1:numElem], delx_xi, delx_eta, delx_zeta)
                 num_teams(elem_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds begin
                n0, n1, n2, n3, n4, n5, n6, n7 = load8(nodelist, 8 * (i - 1))

                x0, x1, x2, x3, x4, x5, x6, x7 = x[n0], x[n1], x[n2], x[n3], x[n4], x[n5], x[n6], x[n7]
                y0, y1, y2, y3, y4, y5, y6, y7 = y[n0], y[n1], y[n2], y[n3], y[n4], y[n5], y[n6], y[n7]
                z0, z1, z2, z3, z4, z5, z6, z7 = z[n0], z[n1], z[n2], z[n3], z[n4], z[n5], z[n6], z[n7]

                xv0, xv1, xv2, xv3, xv4, xv5, xv6, xv7 = xd[n0], xd[n1], xd[n2], xd[n3], xd[n4], xd[n5], xd[n6], xd[n7]
                yv0, yv1, yv2, yv3, yv4, yv5, yv6, yv7 = yd[n0], yd[n1], yd[n2], yd[n3], yd[n4], yd[n5], yd[n6], yd[n7]
                zv0, zv1, zv2, zv3, zv4, zv5, zv6, zv7 = zd[n0], zd[n1], zd[n2], zd[n3], zd[n4], zd[n5], zd[n6], zd[n7]

                vol = volo[i] * vnew[i]
                norm = Real_t(1.0) / (vol + PTINY)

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

                delx_zeta[i] = vol / sqrt(ax * ax + ay * ay + az * az + PTINY)

                ax *= norm
                ay *= norm
                az *= norm

                dxv = Real_t(0.25) * ((xv4 + xv5 + xv6 + xv7) - (xv0 + xv1 + xv2 + xv3))
                dyv = Real_t(0.25) * ((yv4 + yv5 + yv6 + yv7) - (yv0 + yv1 + yv2 + yv3))
                dzv = Real_t(0.25) * ((zv4 + zv5 + zv6 + zv7) - (zv0 + zv1 + zv2 + zv3))

                delv_zeta[i] = ax * dxv + ay * dyv + az * dzv

                # find delxi and delvi ( j cross k )
                ax = dyj * dzk - dzj * dyk
                ay = dzj * dxk - dxj * dzk
                az = dxj * dyk - dyj * dxk

                delx_xi[i] = vol / sqrt(ax * ax + ay * ay + az * az + PTINY)

                ax *= norm
                ay *= norm
                az *= norm

                dxv = Real_t(0.25) * ((xv1 + xv2 + xv6 + xv5) - (xv0 + xv3 + xv7 + xv4))
                dyv = Real_t(0.25) * ((yv1 + yv2 + yv6 + yv5) - (yv0 + yv3 + yv7 + yv4))
                dzv = Real_t(0.25) * ((zv1 + zv2 + zv6 + zv5) - (zv0 + zv3 + zv7 + zv4))

                delv_xi[i] = ax * dxv + ay * dyv + az * dzv

                # find delxj and delvj ( k cross i )
                ax = dyk * dzi - dzk * dyi
                ay = dzk * dxi - dxk * dzi
                az = dxk * dyi - dyk * dxi

                delx_eta[i] = vol / sqrt(ax * ax + ay * ay + az * az + PTINY)

                ax *= norm
                ay *= norm
                az *= norm

                dxv = Real_t(-0.25) * ((xv0 + xv1 + xv5 + xv4) - (xv3 + xv2 + xv6 + xv7))
                dyv = Real_t(-0.25) * ((yv0 + yv1 + yv5 + yv4) - (yv3 + yv2 + yv6 + yv7))
                dzv = Real_t(-0.25) * ((zv0 + zv1 + zv5 + zv4) - (zv3 + zv2 + zv6 + zv7))

                delv_eta[i] = ax * dxv + ay * dyv + az * dzv
            end
        end
    end

    #==== CalcMonotonicQForElems ====#

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        nb = (b - 1) ÷ EBS + 1
        ddxi = dep_delv_xi[nb]
        ddeta = dep_delv_eta[nb]
        ddzeta = dep_delv_zeta[nb]
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: delv_xi[b], delv_eta[b], delv_zeta[b], delx_xi[b], delx_eta[b], delx_zeta[b], vnew[b])
                 depend(iterator(it = 1:length(ddxi)), in: delv_xi[ddxi[it]])
                 depend(iterator(it = 1:length(ddeta)), in: delv_eta[ddeta[it]])
                 depend(iterator(it = 1:length(ddzeta)), in: delv_zeta[ddzeta[it]])
                 depend(out: qq[b], ql[b])
                 map(present: elemBC, lxim, lxip, letam, letap, lzetam, lzetap, delv_xi[1:numElem],
                              delv_eta[1:numElem], delv_zeta[1:numElem], delx_xi, delx_eta, delx_zeta,
                              vdov, elemMass, volo, vnew, qq, ql)
                 num_teams(elem_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds begin
                bcMask = elemBC[i]

                # phixi
                norm = Real_t(1.) / (delv_xi[i] + PTINY)

                m = bcMask & XI_M
                if m == XI_M_COMM || m == 0 # needs comm data
                    delvm = delv_xi[lxim[i]]
                elseif m == XI_M_SYMM
                    delvm = delv_xi[i]
                else # XI_M_FREE, or an invalid mask
                    delvm = Real_t(0.0)
                end
                m = bcMask & XI_P
                if m == XI_P_COMM || m == 0
                    delvp = delv_xi[lxip[i]]
                elseif m == XI_P_SYMM
                    delvp = delv_xi[i]
                else
                    delvp = Real_t(0.0)
                end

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
                norm = Real_t(1.) / (delv_eta[i] + PTINY)

                m = bcMask & ETA_M
                if m == ETA_M_COMM || m == 0
                    delvm = delv_eta[letam[i]]
                elseif m == ETA_M_SYMM
                    delvm = delv_eta[i]
                else
                    delvm = Real_t(0.0)
                end
                m = bcMask & ETA_P
                if m == ETA_P_COMM || m == 0
                    delvp = delv_eta[letap[i]]
                elseif m == ETA_P_SYMM
                    delvp = delv_eta[i]
                else
                    delvp = Real_t(0.0)
                end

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
                norm = Real_t(1.) / (delv_zeta[i] + PTINY)

                m = bcMask & ZETA_M
                if m == ZETA_M_COMM || m == 0
                    delvm = delv_zeta[lzetam[i]]
                elseif m == ZETA_M_SYMM
                    delvm = delv_zeta[i]
                else
                    delvm = Real_t(0.0)
                end
                m = bcMask & ZETA_P
                if m == ZETA_P_COMM || m == 0
                    delvp = delv_zeta[lzetap[i]]
                elseif m == ZETA_P_SYMM
                    delvp = delv_zeta[i]
                else
                    delvp = Real_t(0.0)
                end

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

                # remove length scale
                if vdov[i] > Real_t(0.)
                    qlin = Real_t(0.)
                    qquad = Real_t(0.)
                else
                    delvxxi = delv_xi[i] * delx_xi[i]
                    delvxeta = delv_eta[i] * delx_eta[i]
                    delvxzeta = delv_zeta[i] * delx_zeta[i]

                    if delvxxi > Real_t(0.)
                        delvxxi = Real_t(0.)
                    end
                    if delvxeta > Real_t(0.)
                        delvxeta = Real_t(0.)
                    end
                    if delvxzeta > Real_t(0.)
                        delvxzeta = Real_t(0.)
                    end

                    rho = elemMass[i] / (volo[i] * vnew[i])

                    qlin = -qlc_monoq * rho *
                           (delvxxi * (Real_t(1.) - phixi) +
                            delvxeta * (Real_t(1.) - phieta) +
                            delvxzeta * (Real_t(1.) - phizeta))

                    qquad = qqc_monoq * rho *
                            (delvxxi * delvxxi * (Real_t(1.) - phixi * phixi) +
                             delvxeta * delvxeta * (Real_t(1.) - phieta * phieta) +
                             delvxzeta * delvxzeta * (Real_t(1.) - phizeta * phizeta))
                end

                qq[i] = qquad
                ql[i] = qlin
            end
        end
    end

    # QStopError: the C prints from the kernel; here a device flag is read back and printed by a host task
    @pragma "omp target replayable(USE_TASKGRAPH) nowait depend(out: qstop_error[1]) map(present: qstop_error)" begin
        @inbounds qstop_error[1] = Cint(-1)
    end

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: q[b], qstop_error[1])
                 map(present: q, qstop_error) num_teams(elem_teams) thread_limit(THREADS)" for i in b:eb
            @inbounds if q[i] > qstop
                qstop_error[1] = (i - 1) % Cint
            end
        end
    end

    @pragma "omp target update replayable(USE_TASKGRAPH) from(qstop_error) nowait depend(inout: qstop_error[1])"

    @pragma "omp task replayable(USE_TASKGRAPH) depend(in: qstop_error[1])" begin
        if qstop_error[1] >= 0
            @printf("QStopError idx: %d\n", qstop_error[1])
        end
    end

    #==== ApplyMaterialPropertiesForElems ====#

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target teams distribute parallel for replayable(USE_TASKGRAPH) nowait
                 depend(in: vnew[b], v[b], e[b], delv[b], q[b], p[b], qq[b], ql[b])
                 depend(out: q[b], p[b], e[b], ss[b], v[b])
                 map(present: elemRep, vnew, v, e, delv, p, q, qq, ql, ss)
                 num_teams(elem_teams) thread_limit(THREADS)" for elem in b:eb
            @inbounds begin
                rep = elemRep[elem]

                if eosvmin != ZERO
                    if vnew[elem] < eosvmin
                        vnew[elem] = eosvmin
                    end
                end

                if eosvmax != ZERO
                    if vnew[elem] > eosvmax
                        vnew[elem] = eosvmax
                    end
                end

                # this check may not make perfect sense in LULESH, but it's representative of
                # something in the full code - just leave it in, please
                vc = v[elem]
                if eosvmin != ZERO
                    if vc < eosvmin
                        vc = eosvmin
                    end
                end
                if eosvmax != ZERO
                    if vc > eosvmax
                        vc = eosvmax
                    end
                end

                vnew_t = vnew[elem]

                e_temp = e[elem]
                delv_temp = delv[elem]
                p_temp = p[elem]
                q_temp = q[elem]
                qq_temp = qq[elem]
                ql_temp = ql[elem]

                p_new = q_new = e_new = bvc = pbvc = ZERO
                for _ in 1:rep
                    e_old = e_temp
                    delvc = delv_temp
                    p_old = p_temp
                    q_old = q_temp
                    qq_old = qq_temp
                    ql_old = ql_temp

                    compression = ONE / vnew_t - ONE
                    vchalf = vnew_t - delvc * HALF
                    compHalfStep = ONE / vchalf - ONE
                    if vnew_t <= eosvmin # impossible due to calling func?
                        compHalfStep = compression
                    end
                    if vnew_t >= eosvmax # impossible due to calling func?
                        p_old = ZERO
                        compression = ZERO
                        compHalfStep = ZERO
                    end
                    work = ZERO

                    e_new = e_old - HALF * delvc * (p_old + q_old) + HALF * work

                    if e_new < emin
                        e_new = emin
                    end

                    bvc = C1S * (compHalfStep + ONE)
                    pbvc = C1S

                    pHalfStep = bvc * e_new

                    if abs(pHalfStep) < p_cut
                        pHalfStep = ZERO
                    end

                    if vnew_t >= eosvmax # impossible condition here?
                        pHalfStep = ZERO
                    end

                    if pHalfStep < pmin
                        pHalfStep = pmin
                    end

                    vhalf = ONE / (ONE + compHalfStep)

                    if delvc > ZERO
                        q_new = ZERO
                    else
                        ssc = (pbvc * e_new + vhalf * vhalf * bvc * pHalfStep) / rho0

                        if ssc <= C1
                            ssc = C2
                        else
                            ssc = sqrt(ssc)
                        end

                        q_new = (ssc * ql_old + qq_old)
                    end

                    e_new = e_new + HALF * delvc *
                                    (THREE * (p_old + q_old) -
                                     FOUR * (pHalfStep + q_new))

                    e_new += HALF * work

                    if abs(e_new) < e_cut
                        e_new = ZERO
                    end
                    if e_new < emin
                        e_new = emin
                    end

                    bvc = C1S * (compression + ONE)
                    pbvc = C1S

                    p_new = bvc * e_new

                    if abs(p_new) < p_cut
                        p_new = ZERO
                    end

                    if vnew_t >= eosvmax # impossible condition here?
                        p_new = ZERO
                    end

                    if p_new < pmin
                        p_new = pmin
                    end

                    if delvc > ZERO
                        q_tilde = ZERO
                    else
                        ssc = (pbvc * e_new + vnew_t * vnew_t * bvc * p_new) / rho0

                        if ssc <= C1
                            ssc = C2
                        else
                            ssc = sqrt(ssc)
                        end

                        q_tilde = (ssc * ql_old + qq_old)
                    end

                    e_new = e_new - (SEVEN * (p_old + q_old) -
                                     EIGHT * (pHalfStep + q_new) +
                                     (p_new + q_tilde)) * delvc * SIXTH

                    if abs(e_new) < e_cut
                        e_new = ZERO
                    end
                    if e_new < emin
                        e_new = emin
                    end

                    bvc = C1S * (compression + ONE)
                    pbvc = C1S

                    p_new = bvc * e_new

                    if abs(p_new) < p_cut
                        p_new = ZERO
                    end

                    if vnew_t >= eosvmax # impossible condition here?
                        p_new = ZERO
                    end

                    if p_new < pmin
                        p_new = pmin
                    end
                    if delvc <= ZERO
                        ssc = (pbvc * e_new + vnew_t * vnew_t * bvc * p_new) / rho0

                        if ssc <= C1
                            ssc = C2
                        else
                            ssc = sqrt(ssc)
                        end

                        q_new = (ssc * ql_old + qq_old)

                        if abs(q_new) < q_cut
                            q_new = ZERO
                        end
                    end
                end

                p[elem] = p_new
                e[elem] = e_new
                q[elem] = q_new

                ssTmp = (pbvc * e_new + vnew_t * vnew_t * bvc * p_new) / rho0
                if ssTmp <= C1
                    ssTmp = C2
                else
                    ssTmp = sqrt(ssTmp)
                end
                ss[elem] = ssTmp

                if abs(vnew_t - ONE) < v_cut
                    vnew_t = ONE
                end

                v[elem] = vnew_t
            end
        end
    end

    for b in 1:EBS:numElem
        eb = min(b + EBS - 1, numElem)
        @pragma "omp target update replayable(USE_TASKGRAPH) from(ss[b:eb]) nowait depend(inout: ss[b])"
    end

    for r in 1:numReg
        dts = dep_dts[r]
        regElemlist_r = regElemlist[r]
        # evaluate time constraint
        @pragma "omp task replayable(USE_TASKGRAPH)
                 depend(iterator(it = 1:length(dts)), in: ss[dts[it]], vdov[dts[it]], arealg[dts[it]])
                 depend(out: dtcourant_reduc[r], dtcourant_elem_reduc[r])" begin
            qqc2 = Real_t(64.0) * qqc * qqc
            dtcourant_reduc[r] = 1.0e+20
            dtcourant_elem_reduc[r] = -1

            for indx in regElemlist_r
                dtf = ss[indx] * ss[indx]

                if vdov[indx] < Real_t(0.)
                    dtf = dtf +
                          qqc2 * arealg[indx] * arealg[indx] *
                          vdov[indx] * vdov[indx]
                end

                dtf = sqrt(dtf)
                dtf = arealg[indx] / dtf

                if vdov[indx] != Real_t(0.)
                    if dtf < dtcourant_reduc[r]
                        dtcourant_reduc[r] = dtf
                        dtcourant_elem_reduc[r] = indx
                    end
                end
            end
        end

        # check hydro constraint
        @pragma "omp task replayable(USE_TASKGRAPH)
                 depend(iterator(it = 1:length(dts)), in: vdov[dts[it]])
                 depend(out: dthydro_reduc[r], dthydro_elem_reduc[r])" begin
            dthydro_reduc[r] = 1.0e+20
            dthydro_elem_reduc[r] = -1

            for indx in regElemlist_r
                if vdov[indx] != Real_t(0.)
                    dtdvov = dvovmax / (abs(vdov[indx]) + Real_t(1.e-20))

                    if dthydro_reduc[r] > dtdvov
                        dthydro_reduc[r] = dtdvov
                        dthydro_elem_reduc[r] = indx
                    end
                end
            end
        end
    end

    @pragma "omp task replayable(USE_TASKGRAPH)
             depend(iterator(it = 1:numReg), in: dtcourant_reduc[it], dtcourant_elem_reduc[it], dthydro_reduc[it],
                                                 dthydro_elem_reduc[it])
             depend(out: dtcourant[1], dthydro[1])" begin
        dtcourant[1] = 1.0e+20
        dthydro[1] = 1.0e+20
        for r in 1:numReg
            if dtcourant_elem_reduc[r] != -1 && dtcourant_reduc[r] < dtcourant[1]
                dtcourant[1] = dtcourant_reduc[r]
            end
            if dtcourant_elem_reduc[r] != -1 && dthydro_reduc[r] < dthydro[1]
                dthydro[1] = dthydro_reduc[r]
            end
        end
    end

    @pragma "omp target update replayable(USE_TASKGRAPH) to(dtcourant, dthydro) nowait
             depend(inout: dtcourant[1], dthydro[1])"

    return nothing
end

function main(args::Vector{String})
    power_init()

    numRanks = 1
    myRank = 0

    # defaults that can be overridden by command line opts
    opts = CmdLineOpts(its = 9999999, nx = 30, numReg = 11, numFiles = (numRanks + 10) ÷ 9, showProg = 0,
                       quiet = 0, viz = 0, balance = 1, cost = 1, iteration_cap = 0, nb = 32, unroll = 1)

    ParseCommandLineOptions(args, myRank, opts)

    # the unrolled cycles form one taskgraph instance, so the cycle count must be a whole number of instances
    if opts.its % opts.unroll != 0
        its = (opts.its ÷ opts.unroll) * opts.unroll
        if its == 0
            @printf("-u %d exceeds -i %d: nothing to run\n", opts.unroll, opts.its)
            exit(-1)
        end
        @printf("-i %d is not a multiple of -u %d: running %d cycles\n", opts.its, opts.unroll, its)
        opts.its = its
    end

    if (myRank == 0) && (opts.quiet == 0)
        @printf("Running problem size %d^3 per domain until completion\n", opts.nx)
        @printf("Num processors: %d\n", numRanks)
        @printf("backend=%s taskgraph=%d\n", "GPU target tasks", Int(USE_TASKGRAPH))
        @printf("Num tasks per loop: %d\n", opts.nb)
        @printf("Total number of elements: %d\n\n", numRanks * opts.nx * opts.nx * opts.nx)
        @printf("To run other sizes, use -s <integer>.\n")
        @printf("To run a fixed number of iterations, use -i <integer>.\n")
        @printf("To run a more or less balanced region set, use -b <integer>.\n")
        @printf("To change the relative costs of regions, use -c <integer>.\n")
        @printf("To print out progress, use -p\n")
        @printf("To write an output file for VisIt, use -v\n")
        @printf("To only execute the first iteration, use -z (used when profiling: nvprof --metrics all)\n")
        @printf("See help (-h) for more options\n\n")
    end

    # Set up the mesh and decompose. Assumes regular cubes for now
    col, row, plane, side = InitMeshDecomp(numRanks, myRank)

    # Build the main data structure and initialize it
    locDom = Domain(numRanks, col, row, plane, opts.nx, side, opts.numReg, opts.balance, opts.cost)

    # BEGIN timestep to solution
    start = Libc.TimeVal()
    # Compute elem to reglist correspondence
    k = 1
    for r in 0:locDom.numReg-1
        numElemReg = locDom.regElemSize[r+1]
        regElemList = locDom.regElemlist[r+1]
        # determine load imbalance for this region: round down the number with lowest cost
        if r < locDom.numReg ÷ 2
            rep = 1
        # you don't get an expensive region unless you at least have 5 regions
        elseif r < (locDom.numReg - (locDom.numReg + 15) ÷ 20)
            rep = 1 + locDom.cost
        # very expensive regions
        else
            rep = 10 * (1 + locDom.cost)
        end
        for i in 1:numElemReg
            locDom.elemRep[regElemList[i]] = rep
            locDom.elemElem[k] = regElemList[i]
            k += 1
        end
    end

    # export persistent data to GPU
    numNode = locDom.numNode
    numElem = locDom.numElem
    numReg = locDom.numReg
    numElem8 = numElem * 8

    # compute block sizes
    EBS = numElem ÷ opts.nb + (numElem % opts.nb != 0)
    NBS = numNode ÷ opts.nb + (numNode % opts.nb != 0)

    @printf("numNode=%d numElem=%d\n", numNode, numElem)
    @printf("EBS=%d NBS=%d\n", EBS, NBS)

    (; x, y, z, fx, fy, fz, xd, yd, zd, xdd, ydd, zdd, nodelist, volo, v, elemBC,
       lxim, lxip, letam, letap, lzetam, lzetap) = locDom

    allElem = numElem +                            # local elem
              2 * locDom.sizeX * locDom.sizeY +    # plane ghosts
              2 * locDom.sizeX * locDom.sizeZ +    # row ghosts
              2 * locDom.sizeY * locDom.sizeZ      # col ghosts

    # resize position and velocity gradients
    AllocateGradients(locDom, numElem, allElem)
    (; delv_zeta, delx_zeta, delv_xi, delx_xi, delv_eta, delx_eta,
       elemMass, nodalMass, ql, qq, ss, vdov, e, delv, p, q, elemRep, elemElem) = locDom

    fx_elem = Vector{Real_t}(undef, numElem8)
    fy_elem = Vector{Real_t}(undef, numElem8)
    fz_elem = Vector{Real_t}(undef, numElem8)
    dvdx = Vector{Real_t}(undef, numElem8)
    dvdy = Vector{Real_t}(undef, numElem8)
    dvdz = Vector{Real_t}(undef, numElem8)
    x8n = Vector{Real_t}(undef, numElem8)
    y8n = Vector{Real_t}(undef, numElem8)
    z8n = Vector{Real_t}(undef, numElem8)
    determ = Vector{Real_t}(undef, numElem)
    vnew = Vector{Real_t}(undef, numElem)
    sigxx = Vector{Real_t}(undef, numElem)
    sigyy = Vector{Real_t}(undef, numElem)
    sigzz = Vector{Real_t}(undef, numElem)

    (; nodeElemStart, nodeElemCornerList) = locDom

    gamma = Real_t[ 1,  1, -1, -1, -1, -1,  1,  1,
                    1, -1, -1,  1, -1,  1,  1, -1,
                    1, -1,  1, -1,  1, -1,  1, -1,
                   -1,  1, -1,  1,  1, -1,  1, -1]

    size = locDom.sizeX
    numNodeBC = (size + 1) * (size + 1)

    (; symmX, symmY, symmZ) = locDom

    s1 = isempty(symmX)
    s2 = isempty(symmY)
    s3 = isempty(symmZ)

    AllocateStrains(locDom, numElem)

    (; dxx, dyy, dzz, arealg) = locDom

    time = Real_t[locDom.time]
    cycle = Index_t[locDom.cycle]
    deltatime = Real_t[locDom.deltatime]
    dtcourant = Real_t[locDom.dtcourant]
    dthydro = Real_t[locDom.dthydro]

    vol_error = Vector{Cint}(undef, 1)
    qstop_error = Vector{Cint}(undef, 1)

    dtcourant_reduc = Vector{Real_t}(undef, numReg)
    dtcourant_elem_reduc = Vector{Index_t}(undef, numReg)
    dthydro_reduc = Vector{Real_t}(undef, numReg)
    dthydro_elem_reduc = Vector{Index_t}(undef, numReg)

    elem_teams = (EBS + THREADS - 1) ÷ THREADS
    node_teams = (NBS + THREADS - 1) ÷ THREADS

    #==== Init deps: first index of every block a block of a loop reads ====#

    n_elem_blocks = (numElem - 1) ÷ EBS + 1
    n_node_blocks = (numNode - 1) ÷ NBS + 1
    n_node_bc_blocks = (numNodeBC - 1) ÷ NBS + 1

    # elem -> node
    dep_x_y_z = Vector{Vector{Int}}(undef, n_elem_blocks)
    dep_xd_yd_zd = Vector{Vector{Int}}(undef, n_elem_blocks)

    for b in 1:EBS:numElem
        blocks = BitSet()
        for i in b:min(b + EBS - 1, numElem), j in 1:8
            push!(blocks, blockof(nodelist[8*(i-1)+j], NBS))
        end
        dep_x_y_z[(b-1)÷EBS+1] = collect(blocks)
        dep_xd_yd_zd[(b-1)÷EBS+1] = collect(blocks)
    end

    # node -> elem
    dep_fx_fy_fz_elem = Vector{Vector{Int}}(undef, n_node_blocks)

    for b in 1:NBS:numNode
        blocks = BitSet()
        for gnode in b:min(b + NBS - 1, numNode), i in nodeElemStart[gnode]:nodeElemStart[gnode+1]-1
            push!(blocks, blockof(nodeElemCornerList[i], 8 * EBS))
        end
        dep_fx_fy_fz_elem[(b-1)÷NBS+1] = collect(blocks)
    end

    # node -> nodeBC
    dep_xdd = Vector{Vector{Int}}(undef, n_node_bc_blocks)
    dep_ydd = Vector{Vector{Int}}(undef, n_node_bc_blocks)
    dep_zdd = Vector{Vector{Int}}(undef, n_node_bc_blocks)

    for b in 1:NBS:numNodeBC
        blocks_x, blocks_y, blocks_z = BitSet(), BitSet(), BitSet()
        for i in b:min(b + NBS - 1, numNodeBC)
            s1 || push!(blocks_x, blockof(symmX[i], NBS))
            s2 || push!(blocks_y, blockof(symmY[i], NBS))
            s3 || push!(blocks_z, blockof(symmZ[i], NBS))
        end
        dep_xdd[(b-1)÷NBS+1] = collect(blocks_x)
        dep_ydd[(b-1)÷NBS+1] = collect(blocks_y)
        dep_zdd[(b-1)÷NBS+1] = collect(blocks_z)
    end

    dep_delv_xi = Vector{Vector{Int}}(undef, n_elem_blocks)
    dep_delv_eta = Vector{Vector{Int}}(undef, n_elem_blocks)
    dep_delv_zeta = Vector{Vector{Int}}(undef, n_elem_blocks)

    for b in 1:EBS:numElem
        blocks_delv_xi, blocks_delv_eta, blocks_delv_zeta = BitSet(), BitSet(), BitSet()
        for i in b:min(b + EBS - 1, numElem)
            bcMask = elemBC[i]
            m = bcMask & XI_M
            (m == XI_M_COMM || m == 0) && push!(blocks_delv_xi, blockof(lxim[i], EBS))
            m = bcMask & XI_P
            (m == XI_P_COMM || m == 0) && push!(blocks_delv_xi, blockof(lxip[i], EBS))

            m = bcMask & ETA_M
            (m == ETA_M_COMM || m == 0) && push!(blocks_delv_eta, blockof(letam[i], EBS))
            m = bcMask & ETA_P
            (m == ETA_P_COMM || m == 0) && push!(blocks_delv_eta, blockof(letap[i], EBS))

            m = bcMask & ZETA_M
            (m == ZETA_M_COMM || m == 0) && push!(blocks_delv_zeta, blockof(lzetam[i], EBS))
            m = bcMask & ZETA_P
            (m == ZETA_P_COMM || m == 0) && push!(blocks_delv_zeta, blockof(lzetap[i], EBS))
        end
        dep_delv_xi[(b-1)÷EBS+1] = collect(blocks_delv_xi)
        dep_delv_eta[(b-1)÷EBS+1] = collect(blocks_delv_eta)
        dep_delv_zeta[(b-1)÷EBS+1] = collect(blocks_delv_zeta)
    end

    # dtcourant, dthydro
    dep_dts = Vector{Vector{Int}}(undef, numReg)

    for r in 1:numReg
        dep_dts[r] = collect(BitSet(blockof(i, EBS) for i in locDom.regElemlist[r]))
    end

    warmup()

    power_start()

    @pragma "omp target enter data
             map(to: x, y, z, fx, fy, fz, xd, yd, zd, xdd, ydd, zdd, volo, v, ss, elemMass, nodalMass,
                     symmX, symmY, symmZ, lzetam, lzetap, letap, letam, lxip, lxim, elemBC, elemRep, elemElem,
                     e, p, q, time, cycle, deltatime, dtcourant, dthydro, nodelist, nodeElemStart,
                     nodeElemCornerList, gamma)
             map(alloc: determ, fx_elem, fy_elem, fz_elem, dvdx, dvdy, dvdz, x8n, y8n, z8n, sigxx, sigyy, sigzz,
                        delv_xi[1:numElem], delx_xi, delv_eta[1:numElem], delx_eta, delv_zeta[1:numElem],
                        delx_zeta, vol_error, qstop_error, vdov, delv, arealg, dxx, dyy, dzz, vnew, ql, qq,
                        dtcourant_reduc, dtcourant_elem_reduc, dthydro_reduc, dthydro_elem_reduc)"

    init_end = Libc.TimeVal()
    initialisation_time = (init_end.sec - start.sec) + (init_end.usec - start.usec) / 1000000
    @printf("Initialisation time (s) : %f\n", initialisation_time)

    # `unroll` cycles per taskgraph instance (-u), `ninst` instances
    unroll = opts.unroll
    ninst = (opts.its > 0) ? (opts.its ÷ unroll) : 0

    # Per-cycle wall-clock times (ms), one entry per instance, divided by `unroll`:
    # instance 0 is the taskgraph record, 1 the first replay, 2.. the steady state
    iter_times = Vector{Float64}(undef, ninst > 0 ? ninst : 1)
    local prev_ts::Float64 = 0.0

    local numThreads::Int = 0
    local t0::Float64, t1::Float64, tf::Float64

    w = (; fx_elem, fy_elem, fz_elem, dvdx, dvdy, dvdz, x8n, y8n, z8n, determ, vnew, sigxx, sigyy, sigzz,
         gamma, time, cycle, deltatime, dtcourant, dthydro, vol_error, qstop_error, dtcourant_reduc,
         dtcourant_elem_reduc, dthydro_reduc, dthydro_elem_reduc, EBS, NBS, numNodeBC, elem_teams,
         node_teams, s1, s2, s3, dep_x_y_z, dep_xd_yd_zd, dep_fx_fy_fz_elem, dep_xdd, dep_ydd, dep_zdd,
         dep_delv_xi, dep_delv_eta, dep_delv_zeta, dep_dts)

    @pragma "omp parallel" begin
        @pragma "omp single" begin
            numThreads = omp_get_num_threads()

            t0 = omp_get_wtime()
            prev_ts = t0
            # per-instance timing + progress print, outside the recorded region
            epilogue = (inst, done) -> begin
                if INSTANCE_DRAINED
                    now = omp_get_wtime()
                    iter_times[inst+1] = (now - prev_ts) * 1000.0 / unroll
                    prev_ts = now
                    @printf("cycle = %d, time = %e, dt=%e, exec = %.3f ms\n",
                            cycle[1], time[1], deltatime[1], iter_times[inst+1])
                else
                    @pragma "omp task firstprivate(inst, unroll, iter_times) shared(prev_ts)
                             depend(in: cycle[1], time[1], deltatime[1], dtcourant[1], dthydro[1])" begin
                        now = omp_get_wtime()
                        iter_times[inst+1] = (now - prev_ts) * 1000.0 / unroll
                        prev_ts = now
                        @printf("cycle = %d, time = %e, dt=%e, exec = %.3f ms\n",
                                cycle[1], time[1], deltatime[1], iter_times[inst+1])
                    end
                end
            end
            # the per-cycle state (time, cycle, deltatime) lives in 1-element device buffers chained
            # through `depend`, so the body does not depend on the cycle index
            taskgraph_loop(unroll, done -> done < opts.its, epilogue) do
                cycle_tasks(locDom, w)
            end

            t1 = omp_get_wtime()
            @pragma "omp taskwait"
            tf = omp_get_wtime()
        end
    end

    elapsed_time = tf - t0

    # retrieve for correctness tests
    @pragma "omp target update from(e)"
    locDom.cycle = cycle[1]

    fom = 0.0
    if (myRank == 0) && (opts.quiet == 0)
        fom = VerifyAndWriteFinalOutput(elapsed_time, locDom, opts.nx, numRanks, numThreads)
    end

    P = power_stop()
    fom_per_watt = fom / P
    @printf("FOM/watt             = %10.8g (z/s/J)\n", fom_per_watt)
    @printf("TDG creation time    = %10.8g (s)\n", t1 - t0)

    # Timing summary (record / 1st replay / steady mean+stddev), in ms per cycle
    if ninst > 0
        graphed = USE_TASKGRAPH
        lo = (ninst > 2) ? 2 : (ninst > 1 ? 1 : 0) # first steady instance
        cnt = ninst - lo
        mean = 0.0
        for r in lo:ninst-1
            mean += iter_times[r+1]
        end
        if cnt > 0
            mean /= cnt
        end
        var = 0.0
        for r in lo:ninst-1
            dev = iter_times[r+1] - mean
            var += dev * dev
        end
        sd = (cnt > 1) ? sqrt(var / (cnt - 1)) : 0.0
        if unroll > 1
            @printf("taskgraph unroll     : %10d cycles/instance (%d instances)\n", unroll, ninst)
        end
        @printf("instance 0%-11s: %10.3f ms\n", graphed ? " (record)" : "", iter_times[1])
        if ninst > 1
            @printf("instance 1%-11s: %10.3f ms\n", graphed ? " (1st replay)" : "", iter_times[2])
        end
        @printf("instances %d..%d (avg)    : %10.3f ms   (%d instances)\n", lo, ninst - 1, mean, cnt)
        @printf("instances %d..%d (stddev) : %10.3f ms\n", lo, ninst - 1, sd)
    end

    power_deinit()
end

if abspath(PROGRAM_FILE) == @__FILE__
    main(ARGS)
end
