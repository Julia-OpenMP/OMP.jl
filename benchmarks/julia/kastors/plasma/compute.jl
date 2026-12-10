# KASTORS plasma: port of kastors/plasma/src/{pdpotrf,pdplgsy,pdpltmg,pdtile,pdgetrf_rectil,pdlaswp,pdtrsm,
# pdgeqrf,pdormqr,dpotrs,dgetrs,dgeqrs}.c (BSD-3-Clause)
# Each task depends on the tile addresses the C uses (`dA[1:len]` with `dA` the view at the tile start).

function plasma_pdpotrf_quark(uplo, A::PLASMA_desc)
    zone = 1.0
    mzone = -1.0

    if uplo == PlasmaLower
        error("plasma_pdpotrf_quark: PlasmaLower not implemented") # abort()
    else
        for k in 0:A.nt-1
            tempkm = k == A.nt - 1 ? A.n - k * A.nb : A.nb
            ldak = BLKLDD(A, k)
            dA = BLKADDR(A, k, k)
            @pragma "omp task depend(inout: dA[1:A.mb*A.mb]) affinity(dA[1])" begin
                LAPACKE_dpotrf_work(lapack_const(PlasmaUpper), tempkm, dA, ldak)
            end

            for m in k+1:A.nt-1
                tempmm = m == A.nt - 1 ? A.n - m * A.nb : A.nb
                local dA = BLKADDR(A, k, k)
                dB = BLKADDR(A, k, m)
                @pragma "omp task depend(in: dA[1:A.mb*A.mb]) depend(inout: dB[1:A.mb*A.mb]) affinity(dB[1])" cblas_dtrsm(
                    PlasmaLeft, PlasmaUpper, PlasmaTrans, PlasmaNonUnit, A.mb, tempmm, zone, dA, ldak, dB, ldak)
            end
            for m in k+1:A.nt-1
                tempmm = m == A.nt - 1 ? A.n - m * A.nb : A.nb
                ldam = BLKLDD(A, m)
                local dA = BLKADDR(A, k, m)
                dB = BLKADDR(A, m, m)
                @pragma "omp task depend(in: dA[1:A.mb*A.mb]) depend(inout: dB[1:A.mb*A.mb]) affinity(dB[1])" begin
                    cblas_dsyrk(PlasmaUpper, PlasmaTrans, tempmm, A.mb, -1.0, dA, ldak, 1.0, dB, ldam)
                end
                for n in k+1:m-1
                    local dA = BLKADDR(A, k, n)
                    local dB = BLKADDR(A, k, m)
                    dC = BLKADDR(A, n, m)
                    @pragma "omp task depend(in: dA[1:A.mb*A.mb], dB[1:A.mb*A.mb]) depend(inout: dC[1:A.mb*A.mb]) affinity(dC[1])" cblas_dgemm(
                        PlasmaTrans, PlasmaNoTrans, A.mb, tempmm, A.mb, mzone, dA, ldak, dB, ldak, zone, dC, A.mb)
                end
            end
        end
    end
end

function plasma_pdplgsy_quark(bump::Float64, A::PLASMA_desc, seed::UInt64)
    for m in 0:A.mt-1
        tempmm = m == A.mt - 1 ? A.m - m * A.mb : A.mb
        ldam = BLKLDD(A, m)

        for n in 0:A.nt-1
            tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
            dA = BLKADDR(A, m, n)
            @pragma "omp task depend(out: dA[1:ldam*tempnn])" CORE_dplgsy(
                bump, tempmm, tempnn, dA, ldam, A.m, m * A.mb, n * A.nb, seed)
        end
    end
end

function plasma_pdpltmg_quark(A::PLASMA_desc, seed::UInt64)
    for m in 0:A.mt-1
        tempmm = m == A.mt - 1 ? A.m - m * A.mb : A.mb
        ldam = BLKLDD(A, m)

        for n in 0:A.nt-1
            tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
            dA = BLKADDR(A, m, n)
            @pragma "omp task depend(out: dA[1:tempnn*ldam])" CORE_dplrnt(
                tempmm, tempnn, dA, ldam, A.m, m * A.mb, n * A.nb, seed)
        end
    end
end

function plasma_pdpltmg_seq(A::PLASMA_desc, seed::UInt64)
    for m in 0:A.mt-1
        tempmm = m == A.mt - 1 ? A.m - m * A.mb : A.mb
        ldam = BLKLDD(A, m)

        for n in 0:A.nt-1
            tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
            dA = BLKADDR(A, m, n)
            CORE_dplrnt(tempmm, tempnn, dA, ldam, A.m, m * A.mb, n * A.nb, seed)
        end
    end
end

"Conversion from tile layout to LAPACK F77 layout."
function plasma_pdtile_to_lapack_quark(A::PLASMA_desc, Af77, lda)
    for m in 0:A.mt-1
        ldt = BLKLDD(A, m)
        for n in 0:A.nt-1
            X1 = n == 0 ? A.j % A.nb : 0
            Y1 = m == 0 ? A.i % A.mb : 0
            X2 = n == A.nt - 1 ? (A.j + A.n - 1) % A.nb + 1 : A.nb
            Y2 = m == A.mt - 1 ? (A.i + A.m - 1) % A.mb + 1 : A.mb

            f77 = ptr(Af77, A.nb * lda * n + A.mb * m)
            bdl = BLKADDR(A, m, n)
            LAPACKE_dlacpy_work(lapack_const(PlasmaUpperLower), Y2 - Y1, X2 - X1,
                                ptr(bdl, X1 * lda + Y1), ldt, ptr(f77, X1 * lda + Y1), lda)
        end
    end
end

"Parallel tile LU factorization - right looking."
function plasma_pdgetrf_rectil_quark(A::PLASMA_desc, IPIV::Vector{Cint})
    zone = 1.0
    mzone = -1.0

    # C `void *fakedep`: its values k+1 are fake dependence addresses (`fakeaddrs`), its storage one more
    fakedep = zeros(UInt8, 1)
    fakeaddrs = zeros(UInt8, min(A.mt, A.nt) + 1)

    CORE_dgetrf_rectil_init()

    for k in 0:min(A.mt, A.nt)-1
        tempk = k * A.mb
        tempm = A.m - tempk
        tempkm = k == A.mt - 1 ? tempm : A.mb
        tempkn = k == A.nt - 1 ? A.n - k * A.nb : A.nb
        ldak = BLKLDD(A, k)

        dA = BLKADDR(A, k, k)
        dB = ptr(IPIV, A.mb * k)
        pDesc = plasma_desc_submatrix(A, tempk, k * A.nb, tempm, tempkn)
        @pragma "omp task depend(inout: dA[1:A.mb*A.nb]) depend(out: dB[1:pDesc.n])" begin
            info = Cint[0, 0, 1] # info[1] = 0, info[2] = 1

            CORE_dgetrf_rectil(pDesc, dB, info)
        end

        # Update the trailing submatrix
        fake2 = ptr(fakeaddrs, k + 1)
        for n in k+1:A.nt-1
            # Apply row interchange after the panel (work on the panel)
            tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
            descA = plasma_desc_submatrix(A, tempk, n * A.nb, tempm, tempnn)
            local dA = BLKADDR(A, k, n)
            local dB = BLKADDR(A, k, k)
            dipiv = ptr(IPIV, A.mb * k)
            @pragma "omp task depend(inout: dA[1:1]) depend(in: dB[1:ldak], dipiv[1:tempkm])" CORE_dswptr_ontile(
                descA, 1, tempkm, dipiv, 1, dB, ldak)

            m = k + 1
            if m < A.mt
                let tempmm = m == A.mt - 1 ? A.m - m * A.mb : A.mb, ldam = BLKLDD(A, m),
                    dA = BLKADDR(A, m, k), dB = BLKADDR(A, k, n), dC = BLKADDR(A, m, n)
                    @pragma "omp task depend(in: dA[1:A.mb*A.mb], dB[1:A.mb*A.mb]) depend(inout: dC[1:A.mb*A.mb])" cblas_dgemm(
                        PlasmaNoTrans, PlasmaNoTrans, tempmm, tempnn, A.nb, mzone, dA, ldam, dB, ldak, zone, dC, ldam)
                end

                for m in k+2:A.mt-1
                    tempmm = m == A.mt - 1 ? A.m - m * A.mb : A.mb
                    ldam = BLKLDD(A, m)

                    local dA = BLKADDR(A, m, k)
                    local dB = BLKADDR(A, k, n)
                    dC = BLKADDR(A, m, n)
                    fake1 = BLKADDR(A, k + 1, n)
                    @pragma "omp task depend(in: dA[1:A.mb*A.mb], dB[1:A.mb*A.mb], fake2[1:1]) depend(inout: dC[1:A.mb*A.mb], fake1[1:A.mb*A.nb])" cblas_dgemm(
                        PlasmaNoTrans, PlasmaNoTrans, tempmm, tempnn, A.nb, mzone, dA, ldam, dB, ldak, zone, dC, ldam)
                end
            end
        end
    end

    for k in 0:min(A.mt, A.nt)-1
        tempk = k * A.mb
        tempm = A.m - tempk
        tempkm = k == A.mt - 1 ? tempm : A.mb
        tempkn = k == A.nt - 1 ? A.n - k * A.nb : A.nb
        mintmp = min(tempkm, tempkn)

        # Apply row interchange behind the panel (work on the panel)
        for n in 0:k-1
            tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
            Aij = BLKADDR(A, k, n)
            prevSwap = BLKADDR(A, k - 1, n)
            dipiv = ptr(IPIV, A.mb * k)
            descA = plasma_desc_submatrix(A, tempk, n * A.nb, tempm, tempnn)
            @pragma "omp task depend(inout: Aij[1:1], fakedep) depend(in: dipiv[1:mintmp], prevSwap[1:A.lm*A.nb])" CORE_dlaswp_ontile(
                descA, 1, mintmp, dipiv, 1)
        end
    end
end

function plasma_pdlaswp_quark(B::PLASMA_desc, IPIV, inc)
    if inc > 0
        for m in 0:B.mt-1
            tempi = m * B.mb
            tempm = B.m - tempi
            tempmm = m == B.mt - 1 ? tempm : B.mb

            for n in 0:B.nt-1
                tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                dipiv = ptr(IPIV, B.mb * m)
                descA = plasma_desc_submatrix(B, tempi, n * B.nb, tempm, tempnn)
                CORE_dlaswp_ontile(descA, 1, tempmm, dipiv, inc)
            end
        end
    else
        error("plasma_pdlaswp_quark: inc <= 0 not implemented") # abort()
    end
end

"Sequential tile triangular solve."
function plasma_pdtrsm_quark(side, uplo, trans, diag, alpha::Float64, A::PLASMA_desc, B::PLASMA_desc)
    zone = 1.0
    mzone = -1.0

    if side == PlasmaLeft
        if uplo == PlasmaUpper
            # PlasmaLeft / PlasmaUpper / PlasmaNoTrans
            if trans == PlasmaNoTrans
                for k in 0:B.mt-1
                    tempkm = k == 0 ? B.m - (B.mt - 1) * B.mb : B.mb
                    lda = BLKLDD(A, B.mt - 1 - k)
                    ldb = BLKLDD(B, B.mt - 1 - k)
                    lalpha = k == 0 ? alpha : zone
                    for n in 0:B.nt-1
                        tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                        dA = BLKADDR(A, B.mt - 1 - k, B.mt - 1 - k)
                        dB = BLKADDR(B, B.mt - 1 - k, n)
                        cblas_dtrsm(side, uplo, trans, diag, tempkm, tempnn, lalpha, dA, lda, dB, ldb)
                    end
                    for m in k+1:B.mt-1
                        for n in 0:B.nt-1
                            tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                            dA = BLKADDR(A, B.mt - 1 - m, B.mt - 1 - k)
                            dB = BLKADDR(B, B.mt - 1 - k, n)
                            dC = BLKADDR(B, B.mt - 1 - m, n)
                            cblas_dgemm(PlasmaNoTrans, PlasmaNoTrans, B.mb, tempnn, tempkm,
                                        mzone, dA, A.mb, dB, ldb, lalpha, dC, B.mb)
                        end
                    end
                end
            # PlasmaLeft / PlasmaUpper / Plasma[Conj]Trans
            else
                for k in 0:B.mt-1
                    tempkm = k == B.mt - 1 ? B.m - k * B.mb : B.mb
                    lda = BLKLDD(A, k)
                    ldb = BLKLDD(B, k)
                    lalpha = k == 0 ? alpha : zone
                    for n in 0:B.nt-1
                        tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                        dA = BLKADDR(A, k, k)
                        dB = BLKADDR(B, k, n)
                        cblas_dtrsm(side, uplo, trans, diag, tempkm, tempnn, lalpha, dA, lda, dB, ldb)
                    end
                    for m in k+1:B.mt-1
                        tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                        ldb = BLKLDD(B, m)
                        for n in 0:B.nt-1
                            tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                            dA = BLKADDR(A, k, m)
                            dB = BLKADDR(B, k, n)
                            dC = BLKADDR(B, m, n)
                            cblas_dgemm(trans, PlasmaNoTrans, tempmm, tempnn, B.mb,
                                        mzone, dA, A.mb, dB, B.mb, lalpha, dC, ldb)
                        end
                    end
                end
            end
        else
            # PlasmaLeft / PlasmaLower / PlasmaNoTrans
            if trans == PlasmaNoTrans
                for k in 0:B.mt-1
                    tempkm = k == B.mt - 1 ? B.m - k * B.mb : B.mb
                    lda = BLKLDD(A, k)
                    ldb = BLKLDD(B, k)
                    lalpha = k == 0 ? alpha : zone
                    for n in 0:B.nt-1
                        tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                        dA = BLKADDR(A, k, k)
                        dB = BLKADDR(B, k, n)
                        cblas_dtrsm(side, uplo, trans, diag, tempkm, tempnn, lalpha, dA, lda, dB, ldb)
                    end
                    for m in k+1:B.mt-1
                        tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                        lda = BLKLDD(A, m)
                        ldb = BLKLDD(B, m)
                        for n in 0:B.nt-1
                            tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                            dA = BLKADDR(A, m, k)
                            dB = BLKADDR(B, k, n)
                            dC = BLKADDR(B, m, n)
                            cblas_dgemm(PlasmaNoTrans, PlasmaNoTrans, tempmm, tempnn, B.mb,
                                        mzone, dA, lda, dB, B.mb, lalpha, dC, ldb)
                        end
                    end
                end
            # PlasmaLeft / PlasmaLower / Plasma[Conj]Trans
            else
                for k in 0:B.mt-1
                    tempkm = k == 0 ? B.m - (B.mt - 1) * B.mb : B.mb
                    lda = BLKLDD(A, B.mt - 1 - k)
                    ldb = BLKLDD(B, B.mt - 1 - k)
                    lalpha = k == 0 ? alpha : zone
                    for n in 0:B.nt-1
                        tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                        dA = BLKADDR(A, B.mt - 1 - k, B.mt - 1 - k)
                        dB = BLKADDR(B, B.mt - 1 - k, n)
                        cblas_dtrsm(side, uplo, trans, diag, tempkm, tempnn, lalpha, dA, lda, dB, ldb)
                    end
                    for m in k+1:B.mt-1
                        tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                        for n in 0:B.nt-1
                            tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                            dA = BLKADDR(A, B.mt - 1 - k, B.mt - 1 - m)
                            dB = BLKADDR(B, B.mt - 1 - k, n)
                            dC = BLKADDR(B, B.mt - 1 - m, n)
                            cblas_dgemm(trans, PlasmaNoTrans, B.mb, tempnn, tempkm,
                                        mzone, dA, lda, dB, ldb, lalpha, dC, B.mb)
                        end
                    end
                end
            end
        end
    # PlasmaRight / PlasmaUpper / PlasmaNoTrans
    else
        error("plasma_pdtrsm_quark: PlasmaRight not implemented") # abort()
    end
end

"Parallel tile QR factorization."
function plasma_pdgeqrf_quark(A::PLASMA_desc, T::PLASMA_desc, ib::Int)
    # tau[T.nb] and work[ib*T.nb] of the C tasks (stack arrays) -> one slice per thread
    lw = T.nb + ib * T.nb
    ws = Vector{Float64}(undef, omp_get_num_threads() * lw)

    for k in 0:min(A.mt, A.nt)-1
        tempkm = k == A.mt - 1 ? A.m - k * A.mb : A.mb
        tempkn = k == A.nt - 1 ? A.n - k * A.nb : A.nb
        ldak = BLKLDD(A, k)
        dA = BLKADDR(A, k, k)
        dT = BLKADDR(T, k, k)
        @pragma "omp task depend(inout: dA[1:T.nb*T.nb]) depend(out: dT[1:ib*T.nb]) affinity(dT[1])" begin
            tau = ptr(ws, omp_get_thread_num() * lw)
            work = ptr(tau, T.nb)
            CORE_dgeqrt(tempkm, tempkn, ib, dA, ldak, dT, T.mb, tau, work)
        end

        for n in k+1:A.nt-1
            tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
            local dA = BLKADDR(A, k, k)
            local dT = BLKADDR(T, k, k)
            dC = BLKADDR(A, k, n)
            @pragma "omp task depend(in: dA[1:T.nb*T.nb], dT[1:ib*T.nb]) depend(inout: dC[1:T.nb*T.nb]) affinity(dC[1])" begin
                work = ptr(ws, omp_get_thread_num() * lw + T.nb)
                CORE_dormqr(PlasmaLeft, PlasmaTrans, tempkm, tempnn, tempkm, ib, dA, ldak, dT, T.mb, dC, ldak, work, T.nb)
            end
        end
        for m in k+1:A.mt-1
            tempmm = m == A.mt - 1 ? A.m - m * A.mb : A.mb
            ldam = BLKLDD(A, m)
            local dA = BLKADDR(A, k, k)
            dB = BLKADDR(A, m, k)
            local dT = BLKADDR(T, m, k)
            @pragma "omp task depend(inout: dA[1:T.nb*T.nb], dB[1:T.nb*T.nb]) depend(out: dT[1:ib*T.nb]) affinity(dT[1])" begin
                tau = ptr(ws, omp_get_thread_num() * lw)
                work = ptr(tau, T.nb)
                CORE_dtsqrt(tempmm, tempkn, ib, dA, ldak, dB, ldam, dT, T.mb, tau, work)
            end

            for n in k+1:A.nt-1
                tempnn = n == A.nt - 1 ? A.n - n * A.nb : A.nb
                local dA = BLKADDR(A, k, n)
                local dB = BLKADDR(A, m, n)
                dV = BLKADDR(A, m, k)
                local dT = BLKADDR(T, m, k)
                @pragma "omp task depend(inout: dA[1:T.nb*T.nb], dB[1:T.nb*T.nb]) depend(in: dV[1:T.nb*T.nb], dT[1:ib*T.nb]) affinity(dA[1])" begin
                    work = ptr(ws, omp_get_thread_num() * lw + T.nb)
                    CORE_dtsmqr(PlasmaLeft, PlasmaTrans, A.mb, tempnn, tempmm, tempnn, A.nb, ib,
                                dA, ldak, dB, ldam, dV, ldam, dT, T.mb, work, ib)
                end
            end
        end
    end
end

"Application of Q using tile V - QR factorization."
function plasma_pdormqr_quark(side, trans, A::PLASMA_desc, B::PLASMA_desc, T::PLASMA_desc, ib)
    if A.m > A.n
        minM = A.n
        minMT = A.nt
    else
        minM = A.m
        minMT = A.mt
    end

    work = Vector{Float64}(undef, T.nb * ib)
    # PlasmaLeft / PlasmaTrans
    if side == PlasmaLeft
        if trans == PlasmaTrans
            for k in 0:minMT-1
                tempkm = k == B.mt - 1 ? B.m - k * B.mb : B.mb
                tempkmin = k == minMT - 1 ? minM - k * A.nb : A.nb
                ldak = BLKLDD(A, k)
                ldbk = BLKLDD(B, k)
                for n in 0:B.nt-1
                    tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                    dA = BLKADDR(A, k, k)
                    dT = BLKADDR(T, k, k)
                    dB = BLKADDR(B, k, n)
                    CORE_dormqr(side, trans, tempkm, tempnn, tempkmin, ib, dA, ldak, dT, T.mb, dB, ldbk, work, T.nb)
                end
                for m in k+1:B.mt-1
                    tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                    ldam = BLKLDD(A, m)
                    ldbm = BLKLDD(B, m)
                    for n in 0:B.nt-1
                        tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                        dA = BLKADDR(B, k, n)
                        dB = BLKADDR(B, m, n)
                        dV = BLKADDR(A, m, k)
                        dT = BLKADDR(T, m, k)
                        CORE_dtsmqr(side, trans, B.mb, tempnn, tempmm, tempnn, tempkmin, ib, dA, ldbk, dB, ldbm,
                                    dV, ldam, dT, T.mb, work, side == PlasmaLeft ? ib : T.nb)
                    end
                end
            end
        # PlasmaLeft / PlasmaNoTrans
        else
            for k in minMT-1:-1:0
                tempkm = k == B.mt - 1 ? B.m - k * B.mb : B.mb
                tempkmin = k == minMT - 1 ? minM - k * A.nb : A.nb
                ldak = BLKLDD(A, k)
                ldbk = BLKLDD(B, k)
                for m in B.mt-1:-1:k+1
                    tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                    ldam = BLKLDD(A, m)
                    ldbm = BLKLDD(B, m)
                    for n in 0:B.nt-1
                        tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                        dA = BLKADDR(B, k, n)
                        dB = BLKADDR(B, m, n)
                        dV = BLKADDR(A, m, k)
                        dT = BLKADDR(T, m, k)
                        CORE_dtsmqr(side, trans, B.mb, tempnn, tempmm, tempnn, tempkmin, ib, dA, ldbk, dB, ldbm,
                                    dV, ldam, dT, T.mb, work, side == PlasmaLeft ? ib : T.nb)
                    end
                end
                for n in 0:B.nt-1
                    tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                    dA = BLKADDR(A, k, k)
                    dT = BLKADDR(T, k, k)
                    dB = BLKADDR(B, k, n)
                    CORE_dormqr(side, trans, tempkm, tempnn, tempkmin, ib, dA, ldak, dT, T.mb, dB, ldbk, work, T.nb)
                end
            end
        end
    # PlasmaRight / PlasmaTrans
    else
        if trans == PlasmaTrans
            for k in minMT-1:-1:0
                tempkn = k == B.nt - 1 ? B.n - k * B.nb : B.nb
                tempkmin = k == minMT - 1 ? minM - k * A.nb : A.nb
                ldak = BLKLDD(A, k)
                ldbk = BLKLDD(B, k)
                for n in B.nt-1:-1:k+1
                    tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                    ldan = BLKLDD(A, n)
                    for m in 0:B.mt-1
                        tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                        ldbm = BLKLDD(B, m)
                        dA = BLKADDR(B, m, k)
                        dB = BLKADDR(B, m, n)
                        dV = BLKADDR(A, n, k)
                        dT = BLKADDR(T, n, k)
                        CORE_dtsmqr(side, trans, tempmm, B.nb, tempmm, tempnn, tempkmin, ib, dA, ldbm, dB, ldbm,
                                    dV, ldan, dT, T.mb, work, side == PlasmaLeft ? ib : T.nb)
                    end
                end
                for m in 0:B.mt-1
                    tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                    ldbm = BLKLDD(B, m)
                    dA = BLKADDR(A, k, k)
                    dT = BLKADDR(T, k, k)
                    dB = BLKADDR(B, m, k)
                    CORE_dormqr(side, trans, tempmm, tempkn, tempkmin, ib, dA, ldak, dT, T.mb, dB, ldbm, work, T.nb)
                end
            end
        # PlasmaRight / PlasmaNoTrans
        else
            for k in 0:minMT-1
                tempkn = k == B.nt - 1 ? B.n - k * B.nb : B.nb
                tempkmin = k == minMT - 1 ? minM - k * A.nb : A.nb
                ldak = BLKLDD(A, k)
                for m in 0:B.mt-1
                    tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                    ldbm = BLKLDD(B, m)
                    dA = BLKADDR(A, k, k)
                    dT = BLKADDR(T, k, k)
                    dB = BLKADDR(B, m, k)
                    CORE_dormqr(side, trans, tempmm, tempkn, tempkmin, ib, dA, ldak, dT, T.mb, dB, ldbm, work, T.nb)
                end
                for n in k+1:B.nt-1
                    tempnn = n == B.nt - 1 ? B.n - n * B.nb : B.nb
                    ldan = BLKLDD(A, n)
                    for m in 0:B.mt-1
                        tempmm = m == B.mt - 1 ? B.m - m * B.mb : B.mb
                        ldbm = BLKLDD(B, m)
                        dA = BLKADDR(B, m, k)
                        dB = BLKADDR(B, m, n)
                        dV = BLKADDR(A, n, k)
                        dT = BLKADDR(T, n, k)
                        CORE_dtsmqr(side, trans, tempmm, B.nb, tempmm, tempnn, tempkmin, ib, dA, ldbm, dB, ldbm,
                                    dV, ldan, dT, T.mb, work, side == PlasmaLeft ? ib : T.nb)
                    end
                end
            end
        end
    end
end

function PLASMA_dpotrs_Tile(uplo, A::PLASMA_desc, B::PLASMA_desc)
    plasma_pdtrsm_quark(PlasmaLeft, uplo, uplo == PlasmaUpper ? PlasmaTrans : PlasmaNoTrans, PlasmaNonUnit, 1.0, A, B)
    plasma_pdtrsm_quark(PlasmaLeft, uplo, uplo == PlasmaUpper ? PlasmaNoTrans : PlasmaTrans, PlasmaNonUnit, 1.0, A, B)
    return PLASMA_SUCCESS
end

function PLASMA_dgetrs_Tile(trans, A::PLASMA_desc, IPIV, B::PLASMA_desc)
    if trans == PlasmaNoTrans
        # swap
        plasma_pdlaswp_quark(B, IPIV, 1)
        plasma_pdtrsm_quark(PlasmaLeft, PlasmaLower, PlasmaNoTrans, PlasmaUnit, 1.0, A, B)
        plasma_pdtrsm_quark(PlasmaLeft, PlasmaUpper, PlasmaNoTrans, PlasmaNonUnit, 1.0, A, B)
    else
        error("PLASMA_dgetrs_Tile: trans not implemented") # abort()
    end
    return PLASMA_SUCCESS
end

function PLASMA_dgeqrs_Tile(A::PLASMA_desc, T::PLASMA_desc, B::PLASMA_desc, ib)
    plasma_pdormqr_quark(PlasmaLeft, PlasmaTrans, A, B, T, ib)
    plasma_pdtrsm_quark(PlasmaLeft, PlasmaUpper, PlasmaNoTrans, PlasmaNonUnit, 1.0,
                        plasma_desc_submatrix(A, 0, 0, A.n, A.n), plasma_desc_submatrix(B, 0, 0, A.n, B.n))
    return PLASMA_SUCCESS
end
