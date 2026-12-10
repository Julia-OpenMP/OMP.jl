# KASTORS plasma: port of kastors/plasma/src/core_*.c, include/random.h (BSD-3-Clause)

const Rnd64_A = 6364136223846793005 % UInt64
const Rnd64_C = UInt64(1)
const RndF_Mul = 5.4210108624275222f-20
const NBELEM = UInt64(1)

function Rnd64_jump(n::UInt64, seed::UInt64)
    a_k = Rnd64_A
    c_k = Rnd64_C
    ran = seed
    while n != 0
        if n & 1 != 0
            ran = a_k * ran + c_k
        end
        c_k *= (a_k + 1)
        a_k *= a_k
        n >>= 1
    end
    return ran
end

function CORE_dplgsy(bump::Float64, m, n, A, lda, gM, m0, n0, seed::UInt64)
    tmp = 1
    jump = UInt64(m0) + UInt64(n0) * UInt64(gM)

    # Tile diagonal
    if m0 == n0
        @inbounds for j in 0:n-1
            ran = Rnd64_jump(NBELEM * jump, seed)
            for i in j:m-1
                A[tmp] = 0.5f0 - Float32(ran) * RndF_Mul
                ran = Rnd64_A * ran + Rnd64_C
                tmp += 1
            end
            tmp += lda - max(j, m) + j + 1
            jump += UInt64(gM + 1)
        end

        @inbounds for j in 0:n-1
            A[j+j*lda+1] += bump
            for i in 0:j-1
                A[lda*j+i+1] = A[lda*i+j+1]
            end
        end
    # Lower part
    elseif m0 > n0
        @inbounds for j in 0:n-1
            ran = Rnd64_jump(NBELEM * jump, seed)
            for i in 0:m-1
                A[tmp] = 0.5f0 - Float32(ran) * RndF_Mul
                ran = Rnd64_A * ran + Rnd64_C
                tmp += 1
            end
            tmp += lda - m
            jump += UInt64(gM)
        end
    # Upper part
    elseif m0 < n0
        jump = UInt64(n0 + m0 * gM)
        @inbounds for i in 0:m-1
            ran = Rnd64_jump(NBELEM * jump, seed)
            for j in 0:n-1
                A[j*lda+i+1] = 0.5f0 - Float32(ran) * RndF_Mul
                ran = Rnd64_A * ran + Rnd64_C
            end
            jump += UInt64(gM)
        end
    end
end

function CORE_dplrnt(m, n, A, lda, gM, m0, n0, seed::UInt64)
    tmp = 1
    jump = UInt64(m0) + UInt64(n0) * UInt64(gM)

    @inbounds for j in 0:n-1
        ran = Rnd64_jump(NBELEM * jump, seed)
        for i in 0:m-1
            A[tmp] = 0.5f0 - Float32(ran) * RndF_Mul
            ran = Rnd64_A * ran + Rnd64_C
            tmp += 1
        end
        tmp += lda - m
        jump += UInt64(gM)
    end
end

function CORE_dgeqrt(M, N, IB, A, LDA, T, LDT, TAU, WORK)
    M < 0 && return coreblas_error("CORE_dgeqrt", 1, "Illegal value of M", -1)
    N < 0 && return coreblas_error("CORE_dgeqrt", 2, "Illegal value of N", -2)
    (IB < 0 || (IB == 0 && M > 0 && N > 0)) && return coreblas_error("CORE_dgeqrt", 3, "Illegal value of IB", -3)
    (LDA < max(1, M) && M > 0) && return coreblas_error("CORE_dgeqrt", 5, "Illegal value of LDA", -5)
    (LDT < max(1, IB) && IB > 0) && return coreblas_error("CORE_dgeqrt", 7, "Illegal value of LDT", -7)

    # Quick return
    (M == 0 || N == 0 || IB == 0) && return PLASMA_SUCCESS

    k = min(M, N)

    for i in 0:IB:k-1
        sb = min(IB, k - i)

        LAPACKE_dgeqr2_work(M - i, sb, ptr(A, LDA * i + i), LDA, ptr(TAU, i), WORK)

        LAPACKE_dlarft_work(lapack_const(PlasmaForward), lapack_const(PlasmaColumnwise), M - i, sb,
                            ptr(A, LDA * i + i), LDA, ptr(TAU, i), ptr(T, LDT * i), LDT)

        if N > i + sb
            LAPACKE_dlarfb_work(lapack_const(PlasmaLeft), lapack_const(PlasmaTrans), lapack_const(PlasmaForward),
                                lapack_const(PlasmaColumnwise), M - i, N - i - sb, sb,
                                ptr(A, LDA * i + i), LDA, ptr(T, LDT * i), LDT, ptr(A, LDA * (i + sb) + i), LDA,
                                WORK, N - i - sb)
        end
    end
    return PLASMA_SUCCESS
end

function CORE_dtsqrt(M, N, IB, A1, LDA1, A2, LDA2, T, LDT, TAU, WORK)
    zone = 1.0
    zzero = 0.0

    M < 0 && return coreblas_error("CORE_dtsqrt", 1, "Illegal value of M", -1)
    N < 0 && return coreblas_error("CORE_dtsqrt", 2, "Illegal value of N", -2)
    IB < 0 && return coreblas_error("CORE_dtsqrt", 3, "Illegal value of IB", -3)
    (LDA2 < max(1, M) && M > 0) && return coreblas_error("CORE_dtsqrt", 8, "Illegal value of LDA2", -8)

    # Quick return
    (M == 0 || N == 0 || IB == 0) && return PLASMA_SUCCESS

    for ii in 0:IB:N-1
        sb = min(N - ii, IB)
        for i in 0:sb-1
            # Generate elementary reflector H( II*IB+I ) to annihilate A( II*IB+I:M, II*IB+I )
            LAPACKE_dlarfg_work(M + 1, ptr(A1, LDA1 * (ii + i) + ii + i), ptr(A2, LDA2 * (ii + i)), 1, ptr(TAU, ii + i))

            if ii + i + 1 < N
                # Apply H( II*IB+I ) to A( II*IB+I:M, II*IB+I+1:II*IB+IB ) from the left
                alpha = -TAU[ii+i+1]
                cblas_dcopy(sb - i - 1, ptr(A1, LDA1 * (ii + i + 1) + (ii + i)), LDA1, WORK, 1)
                cblas_dgemv(PlasmaTrans, M, sb - i - 1, zone, ptr(A2, LDA2 * (ii + i + 1)), LDA2,
                            ptr(A2, LDA2 * (ii + i)), 1, zone, WORK, 1)
                cblas_daxpy(sb - i - 1, alpha, WORK, 1, ptr(A1, LDA1 * (ii + i + 1) + ii + i), LDA1)
                cblas_dger(M, sb - i - 1, alpha, ptr(A2, LDA2 * (ii + i)), 1, WORK, 1,
                           ptr(A2, LDA2 * (ii + i + 1)), LDA2)
            end
            # Calculate T
            alpha = -TAU[ii+i+1]
            cblas_dgemv(PlasmaTrans, M, i, alpha, ptr(A2, LDA2 * ii), LDA2, ptr(A2, LDA2 * (ii + i)), 1,
                        zzero, ptr(T, LDT * (ii + i)), 1)

            cblas_dtrmv(PlasmaUpper, PlasmaNoTrans, PlasmaNonUnit, i, ptr(T, LDT * ii), LDT, ptr(T, LDT * (ii + i)), 1)

            T[LDT*(ii+i)+i+1] = TAU[ii+i+1]
        end
        if N > ii + sb
            CORE_dtsmqr(PlasmaLeft, PlasmaTrans, sb, N - (ii + sb), M, N - (ii + sb), IB, IB,
                        ptr(A1, LDA1 * (ii + sb) + ii), LDA1, ptr(A2, LDA2 * (ii + sb)), LDA2,
                        ptr(A2, LDA2 * ii), LDA2, ptr(T, LDT * ii), LDT, WORK, sb)
        end
    end
    return PLASMA_SUCCESS
end

function CORE_dormqr(side, trans, M, N, K, IB, A, LDA, T, LDT, C, LDC, WORK, LDWORK)
    ic = 0
    jc = 0
    ni = N
    mi = M

    (side != PlasmaLeft && side != PlasmaRight) && return coreblas_error("CORE_dormqr", 1, "Illegal value of side", -1)
    # NQ is the order of Q and NW is the minimum dimension of WORK
    if side == PlasmaLeft
        nq = M
        nw = N
    else
        nq = N
        nw = M
    end

    (trans != PlasmaNoTrans && trans != PlasmaTrans) && return coreblas_error("CORE_dormqr", 2, "Illegal value of trans", -2)
    M < 0 && return coreblas_error("CORE_dormqr", 3, "Illegal value of M", -3)
    N < 0 && return coreblas_error("CORE_dormqr", 4, "Illegal value of N", -4)
    (K < 0 || K > nq) && return coreblas_error("CORE_dormqr", 5, "Illegal value of K", -5)
    (IB < 0 || (IB == 0 && M > 0 && N > 0)) && return coreblas_error("CORE_dormqr", 6, "Illegal value of IB", -6)
    (LDA < max(1, nq) && nq > 0) && return coreblas_error("CORE_dormqr", 8, "Illegal value of LDA", -8)
    (LDC < max(1, M) && M > 0) && return coreblas_error("CORE_dormqr", 12, "Illegal value of LDC", -12)
    (LDWORK < max(1, nw) && nw > 0) && return coreblas_error("CORE_dormqr", 14, "Illegal value of LDWORK", -14)

    # Quick return
    (M == 0 || N == 0 || K == 0) && return PLASMA_SUCCESS

    if (side == PlasmaLeft && trans != PlasmaNoTrans) || (side == PlasmaRight && trans == PlasmaNoTrans)
        i1 = 0
        i3 = IB
    else
        i1 = ((K - 1) ÷ IB) * IB
        i3 = -IB
    end

    i = i1
    while i > -1 && i < K
        kb = min(IB, K - i)

        if side == PlasmaLeft
            # H or H' is applied to C(i:m,1:n)
            mi = M - i
            ic = i
        else
            # H or H' is applied to C(1:m,i:n)
            ni = N - i
            jc = i
        end
        # Apply H or H'
        LAPACKE_dlarfb_work(lapack_const(side), lapack_const(trans), lapack_const(PlasmaForward),
                            lapack_const(PlasmaColumnwise), mi, ni, kb, ptr(A, LDA * i + i), LDA,
                            ptr(T, LDT * i), LDT, ptr(C, LDC * jc + ic), LDC, WORK, LDWORK)
        i += i3
    end
    return PLASMA_SUCCESS
end

function CORE_dtsmqr(side, trans, M1, N1, M2, N2, K, IB, A1, LDA1, A2, LDA2, V, LDV, T, LDT, WORK, LDWORK)
    ic = 0
    jc = 0
    mi = M1
    ni = N1

    (side != PlasmaLeft && side != PlasmaRight) && return coreblas_error("CORE_dtsmqr", 1, "Illegal value of side", -1)

    # NQ is the order of Q
    if side == PlasmaLeft
        NQ = M2
        NW = IB
    else
        NQ = N2
        NW = M1
    end

    (trans != PlasmaNoTrans && trans != PlasmaTrans) && return coreblas_error("CORE_dtsmqr", 2, "Illegal value of trans", -2)
    M1 < 0 && return coreblas_error("CORE_dtsmqr", 3, "Illegal value of M1", -3)
    N1 < 0 && return coreblas_error("CORE_dtsmqr", 4, "Illegal value of N1", -4)
    (M2 < 0 || (M2 != M1 && side == PlasmaRight)) && return coreblas_error("CORE_dtsmqr", 5, "Illegal value of M2", -5)
    (N2 < 0 || (N2 != N1 && side == PlasmaLeft)) && return coreblas_error("CORE_dtsmqr", 6, "Illegal value of N2", -6)
    (K < 0 || (side == PlasmaLeft && K > M1) || (side == PlasmaRight && K > N1)) &&
        return coreblas_error("CORE_dtsmqr", 7, "Illegal value of K", -7)
    IB < 0 && return coreblas_error("CORE_dtsmqr", 8, "Illegal value of IB", -8)
    LDA1 < max(1, M1) && return coreblas_error("CORE_dtsmqr", 10, "Illegal value of LDA1", -10)
    LDA2 < max(1, M2) && return coreblas_error("CORE_dtsmqr", 12, "Illegal value of LDA2", -12)
    LDV < max(1, NQ) && return coreblas_error("CORE_dtsmqr", 14, "Illegal value of LDV", -14)
    LDT < max(1, IB) && return coreblas_error("CORE_dtsmqr", 16, "Illegal value of LDT", -16)
    LDWORK < max(1, NW) && return coreblas_error("CORE_dtsmqr", 18, "Illegal value of LDWORK", -18)

    # Quick return
    (M1 == 0 || N1 == 0 || M2 == 0 || N2 == 0 || K == 0 || IB == 0) && return PLASMA_SUCCESS

    if (side == PlasmaLeft && trans != PlasmaNoTrans) || (side == PlasmaRight && trans == PlasmaNoTrans)
        i1 = 0
        i3 = IB
    else
        i1 = ((K - 1) ÷ IB) * IB
        i3 = -IB
    end

    i = i1
    while i > -1 && i < K
        kb = min(IB, K - i)

        if side == PlasmaLeft
            # H or H' is applied to C(i:m,1:n)
            mi = M1 - i
            ic = i
        else
            # H or H' is applied to C(1:m,i:n)
            ni = N1 - i
            jc = i
        end
        # Apply H or H' (NOTE: CORE_dparfb used to be CORE_dtsrfb)
        CORE_dparfb(side, trans, PlasmaForward, PlasmaColumnwise, mi, ni, M2, N2, kb, 0,
                    ptr(A1, LDA1 * jc + ic), LDA1, A2, LDA2, ptr(V, LDV * i), LDV, ptr(T, LDT * i), LDT, WORK, LDWORK)
        i += i3
    end
    return PLASMA_SUCCESS
end

function CORE_dparfb(side, trans, direct, storev, M1, N1, M2, N2, K, L, A1, LDA1, A2, LDA2, V, LDV, T, LDT, WORK, LDWORK)
    zone = 1.0
    mzone = -1.0

    (side != PlasmaLeft && side != PlasmaRight) && return coreblas_error("CORE_dparfb", 1, "Illegal value of side", -1)
    (trans != PlasmaNoTrans && trans != PlasmaTrans) && return coreblas_error("CORE_dparfb", 2, "Illegal value of trans", -2)
    (direct != PlasmaForward && direct != PlasmaBackward) && return coreblas_error("CORE_dparfb", 3, "Illegal value of direct", -3)
    (storev != PlasmaColumnwise && storev != PlasmaRowwise) && return coreblas_error("CORE_dparfb", 4, "Illegal value of storev", -4)
    M1 < 0 && return coreblas_error("CORE_dparfb", 5, "Illegal value of M1", -5)
    N1 < 0 && return coreblas_error("CORE_dparfb", 6, "Illegal value of N1", -6)
    (M2 < 0 || (side == PlasmaRight && M1 != M2)) && return coreblas_error("CORE_dparfb", 7, "Illegal value of M2", -7)
    (N2 < 0 || (side == PlasmaLeft && N1 != N2)) && return coreblas_error("CORE_dparfb", 8, "Illegal value of N2", -8)
    K < 0 && return coreblas_error("CORE_dparfb", 9, "Illegal value of K", -9)

    # Quick return
    (M1 == 0 || N1 == 0 || M2 == 0 || N2 == 0 || K == 0) && return PLASMA_SUCCESS

    if direct == PlasmaForward
        if side == PlasmaLeft
            # Form  H * A  or  H' * A  where  A = ( A1 ; A2 )

            # W = A1 + op(V) * A2
            CORE_dpamm(PlasmaW, PlasmaLeft, storev, K, N1, M2, L, A1, LDA1, A2, LDA2, V, LDV, WORK, LDWORK)

            # W = op(T) * W
            cblas_dtrmm(CblasLeft, CblasUpper, trans, CblasNonUnit, K, N2, zone, T, LDT, WORK, LDWORK)

            # A1 = A1 - W
            for j in 0:N1-1
                cblas_daxpy(K, mzone, ptr(WORK, LDWORK * j), 1, ptr(A1, LDA1 * j), 1)
            end

            # A2 = A2 - op(V) * W
            # W also changes: W = V * W, A2 = A2 - W
            CORE_dpamm(PlasmaA2, PlasmaLeft, storev, M2, N2, K, L, A1, LDA1, A2, LDA2, V, LDV, WORK, LDWORK)
        else
            # Form  H * A  or  H' * A  where A  = ( A1 A2 )

            # W = A1 + A2 * op(V)
            CORE_dpamm(PlasmaW, PlasmaRight, storev, M1, K, N2, L, A1, LDA1, A2, LDA2, V, LDV, WORK, LDWORK)

            # W = W * op(T)
            cblas_dtrmm(CblasRight, CblasUpper, trans, CblasNonUnit, M2, K, zone, T, LDT, WORK, LDWORK)

            # A1 = A1 - W
            for j in 0:K-1
                cblas_daxpy(M1, mzone, ptr(WORK, LDWORK * j), 1, ptr(A1, LDA1 * j), 1)
            end

            # A2 = A2 - W * op(V)
            # W also changes: W = W * V', A2 = A2 - W
            CORE_dpamm(PlasmaA2, PlasmaRight, storev, M2, N2, K, L, A1, LDA1, A2, LDA2, V, LDV, WORK, LDWORK)
        end
    else
        coreblas_error("CORE_dparfb", 3, "Not implemented (Backward / Left or Right)")
        return PLASMA_ERR_NOT_SUPPORTED
    end

    return PLASMA_SUCCESS
end

function CORE_dpamm(op, side, storev, M, N, K, L, A1, LDA1, A2, LDA2, V, LDV, W, LDW)
    (op != PlasmaW && op != PlasmaA2) && return coreblas_error("CORE_dpamm", 1, "Illegal value of op", -1)
    (side != PlasmaLeft && side != PlasmaRight) && return coreblas_error("CORE_dpamm", 2, "Illegal value of side", -2)
    (storev != PlasmaColumnwise && storev != PlasmaRowwise) && return coreblas_error("CORE_dpamm", 3, "Illegal value of storev", -3)
    M < 0 && return coreblas_error("CORE_dpamm", 4, "Illegal value of M", -4)
    N < 0 && return coreblas_error("CORE_dpamm", 5, "Illegal value of N", -5)
    K < 0 && return coreblas_error("CORE_dpamm", 6, "Illegal value of K", -6)
    L < 0 && return coreblas_error("CORE_dpamm", 7, "Illegal value of L", -7)
    LDA1 < 0 && return coreblas_error("CORE_dpamm", 9, "Illegal value of LDA1", -9)
    LDA2 < 0 && return coreblas_error("CORE_dpamm", 11, "Illegal value of LDA2", -11)
    LDV < 0 && return coreblas_error("CORE_dpamm", 13, "Illegal value of LDV", -13)
    LDW < 0 && return coreblas_error("CORE_dpamm", 15, "Illegal value of LDW", -15)

    # Quick return
    (M == 0 || N == 0 || K == 0) && return PLASMA_SUCCESS

    # trans:  side   direct     PlasmaW  PlasmaA2
    #         left   colwise       T        N
    #                rowwise       N        T
    #         right  colwise       N        T
    #                rowwise       T        N
    if storev == PlasmaColumnwise
        uplo = CblasUpper
        if side == PlasmaLeft
            trans = op == PlasmaA2 ? PlasmaNoTrans : PlasmaTrans
            vi2 = trans == PlasmaNoTrans ? M - L : K - L
        else
            trans = op == PlasmaW ? PlasmaNoTrans : PlasmaTrans
            vi2 = trans == PlasmaNoTrans ? K - L : N - L
        end
        vi3 = LDV * L
    else
        uplo = CblasLower
        if side == PlasmaLeft
            trans = op == PlasmaW ? PlasmaNoTrans : PlasmaTrans
            vi2 = trans == PlasmaNoTrans ? K - L : M - L
        else
            trans = op == PlasmaA2 ? PlasmaNoTrans : PlasmaTrans
            vi2 = trans == PlasmaNoTrans ? N - L : K - L
        end
        vi2 *= LDV
        vi3 = L
    end

    if op == PlasmaW
        info = CORE_dpamm_w(side, trans, uplo, M, N, K, L, vi2, vi3, A1, LDA1, A2, LDA2, V, LDV, W, LDW)
        info != 0 && return info
    elseif op == PlasmaA2
        info = CORE_dpamm_a2(side, trans, uplo, M, N, K, L, vi2, vi3, A2, LDA2, V, LDV, W, LDW)
        info != 0 && return info
    end

    return PLASMA_SUCCESS
end

# W = A1 + op(V) * A2  or  W = A1 + A2 * op(V)
function CORE_dpamm_w(side, trans, uplo, M, N, K, L, vi2, vi3, A1, LDA1, A2, LDA2, V, LDV, W, LDW)
    zone = 1.0
    zzero = 0.0

    if side == PlasmaLeft
        if (trans == PlasmaTrans && uplo == CblasUpper) || (trans == PlasmaNoTrans && uplo == CblasLower)
            # W = A1 + V' * A2

            # W = A2_2
            LAPACKE_dlacpy_work(lapack_const(PlasmaUpperLower), L, N, ptr(A2, K - L), LDA2, W, LDW)

            # W = V_2' * W + V_1' * A2_1 (ge+tr, top L rows of V')
            if L > 0
                # W = V_2' * W
                cblas_dtrmm(CblasLeft, uplo, trans, CblasNonUnit, L, N, zone, ptr(V, vi2), LDV, W, LDW)

                # W = W + V_1' * A2_1
                if K > L
                    cblas_dgemm(trans, CblasNoTrans, L, N, K - L, zone, V, LDV, A2, LDA2, zone, W, LDW)
                end
            end

            # W_2 = V_3' * A2: (ge, bottom M-L rows of V')
            if M > L
                cblas_dgemm(trans, CblasNoTrans, M - L, N, K, zone, ptr(V, vi3), LDV, A2, LDA2, zzero, ptr(W, L), LDW)
            end

            # W = A1 + W
            for j in 0:N-1
                cblas_daxpy(M, zone, ptr(A1, LDA1 * j), 1, ptr(W, LDW * j), 1)
            end
        else
            println("Left Upper/NoTrans & Lower/ConjTrans not implemented yet")
            return PLASMA_ERR_NOT_SUPPORTED
        end
    else
        if (trans == PlasmaTrans && uplo == CblasUpper) || (trans == PlasmaNoTrans && uplo == CblasLower)
            println("Right Upper/ConjTrans & Lower/NoTrans not implemented yet")
            return PLASMA_ERR_NOT_SUPPORTED
        else
            # W = A1 + A2 * V
            if L > 0
                # W = A2_2
                LAPACKE_dlacpy_work(lapack_const(PlasmaUpperLower), M, L, ptr(A2, LDA2 * (K - L)), LDA2, W, LDW)

                # W = W * V_2 --> W = A2_2 * V_2
                cblas_dtrmm(CblasRight, uplo, trans, CblasNonUnit, M, L, zone, ptr(V, vi2), LDV, W, LDW)

                # W = W + A2_1 * V_1
                if K > L
                    cblas_dgemm(CblasNoTrans, trans, M, L, K - L, zone, A2, LDA2, V, LDV, zone, W, LDW)
                end
            end

            # W = W + A2 * V_3
            if N > L
                cblas_dgemm(CblasNoTrans, trans, M, N - L, K, zone, A2, LDA2, ptr(V, vi3), LDV, zzero, ptr(W, LDW * L), LDW)
            end

            # W = A1 + W
            for j in 0:N-1
                cblas_daxpy(M, zone, ptr(A1, LDA1 * j), 1, ptr(W, LDW * j), 1)
            end
        end
    end

    return PLASMA_SUCCESS
end

# A2 = A2 + op(V) * W  or  A2 = A2 + W * op(V)
function CORE_dpamm_a2(side, trans, uplo, M, N, K, L, vi2, vi3, A2, LDA2, V, LDV, W, LDW)
    zone = 1.0
    mzone = -1.0

    if side == PlasmaLeft
        if (trans == PlasmaTrans && uplo == CblasUpper) || (trans == PlasmaNoTrans && uplo == CblasLower)
            println("Left Upper/ConjTrans & Lower/NoTrans not implemented yet")
            return PLASMA_ERR_NOT_SUPPORTED
        else
            # A2 = A2 - V * W

            # A2_1 = A2_1 - V_1  * W_1
            if M > L
                cblas_dgemm(trans, CblasNoTrans, M - L, N, L, mzone, V, LDV, W, LDW, zone, A2, LDA2)
            end

            # W_1 = V_2 * W_1
            cblas_dtrmm(CblasLeft, uplo, trans, CblasNonUnit, L, N, zone, ptr(V, vi2), LDV, W, LDW)

            # A2_2 = A2_2 - W_1
            for j in 0:N-1
                cblas_daxpy(L, mzone, ptr(W, LDW * j), 1, ptr(A2, LDA2 * j + (M - L)), 1)
            end

            # A2 = A2 - V_3  * W_2
            if K > L
                cblas_dgemm(trans, CblasNoTrans, M, N, K - L, mzone, ptr(V, vi3), LDV, ptr(W, L), LDW, zone, A2, LDA2)
            end
        end
    else
        if (trans == PlasmaTrans && uplo == CblasUpper) || (trans == PlasmaNoTrans && uplo == CblasLower)
            # A2 = A2 - W * V'

            # A2 = A2 - W_2 * V_3'
            if K > L
                cblas_dgemm(CblasNoTrans, trans, M, N, K - L, mzone, ptr(W, LDW * L), LDW, ptr(V, vi3), LDV, zone, A2, LDA2)
            end

            # A2_1 = A2_1 - W_1 * V_1'
            if N > L
                cblas_dgemm(CblasNoTrans, trans, M, N - L, L, mzone, W, LDW, V, LDV, zone, A2, LDA2)
            end

            # A2_2 =  A2_2 -  W_1 * V_2'
            if L > 0
                cblas_dtrmm(CblasRight, uplo, trans, CblasNonUnit, M, L, mzone, ptr(V, vi2), LDV, W, LDW)

                for j in 0:L-1
                    cblas_daxpy(M, zone, ptr(W, LDW * j), 1, ptr(A2, LDA2 * (N - L + j)), 1)
                end
            end
        else
            println("Right Upper/NoTrans & Lower/ConjTrans not implemented yet")
            return PLASMA_ERR_NOT_SUPPORTED
        end
    end

    return PLASMA_SUCCESS
end

function CORE_dlaswp_ontile(descA::PLASMA_desc, i1, i2, ipiv, inc)
    # Change i1 to C notation
    i1 -= 1

    descA.nt > 1 && return coreblas_error("CORE_dlaswp_ontile", 1, "Illegal value of descA.nt", -1)
    i1 < 0 && return coreblas_error("CORE_dlaswp_ontile", 2, "Illegal value of i1", -2)
    (i2 <= i1 || i2 > descA.m) && return coreblas_error("CORE_dlaswp_ontile", 3, "Illegal value of i2", -3)
    !((i2 - i1 - i1 % descA.mb - 1) < descA.mb) &&
        return coreblas_error("CORE_dlaswp_ontile", 2, "Illegal value of i1,i2. They have to be part of the same block.", -3)

    if inc > 0
        it = i1 ÷ descA.mb
        A1 = BLKADDR(descA, it, 0)
        lda1 = BLKLDD(descA, 0)

        p = 1
        for j in i1:i2-1
            ip = ipiv[p] - descA.i - 1
            if ip != j
                it = ip ÷ descA.mb
                i = ip % descA.mb
                lda2 = BLKLDD(descA, it)
                cblas_dswap(descA.n, ptr(A1, j), lda1, ptr(BLKADDR(descA, it, 0), i), lda2)
            end
            p += inc
        end
    else
        it = (i2 - 1) ÷ descA.mb
        A1 = BLKADDR(descA, it, 0)
        lda1 = BLKLDD(descA, it)

        i1 -= 1
        p = (1 - i2) * inc + 1
        for j in i2-1:-1:i1+1
            ip = ipiv[p] - descA.i - 1
            if ip != j
                it = ip ÷ descA.mb
                i = ip % descA.mb
                lda2 = BLKLDD(descA, it)
                cblas_dswap(descA.n, ptr(A1, j), lda1, ptr(BLKADDR(descA, it, 0), i), lda2)
            end
            p += inc
        end
    end

    return PLASMA_SUCCESS
end

function CORE_dswptr_ontile(descA::PLASMA_desc, i1, i2, ipiv, inc, Akk, ldak)
    zone = 1.0
    m = descA.mt == 1 ? descA.m : descA.mb

    descA.nt > 1 && return coreblas_error("CORE_dswptr_ontile", 1, "Illegal value of descA.nt", -1)
    i1 < 1 && return coreblas_error("CORE_dswptr_ontile", 2, "Illegal value of i1", -2)
    (i2 < i1 || i2 > m) && return coreblas_error("CORE_dswptr_ontile", 3, "Illegal value of i2", -3)

    CORE_dlaswp_ontile(descA, i1, i2, ipiv, inc)

    lda = BLKLDD(descA, 0)
    cblas_dtrsm(CblasLeft, CblasLower, CblasNoTrans, CblasUnit, m, descA.n, zone, Akk, ldak, BLKADDR(descA, 0, 0), lda)

    return PLASMA_SUCCESS
end

# core_dgetrf_rectil.c: recursive LU of a tile column, shared by the info[3] threads calling it

const MAX_THREAD = 256
const AMAX1BUF_SIZE = MAX_THREAD << 1

# MAX_THREAD threads should be enough for everybody
const CORE_damax1buf = fill(-1.0, AMAX1BUF_SIZE)
global sfmin::Float64 = 0.0
const CORE_dbarrier_idum = zeros(Cint, MAX_THREAD)

# volatile accesses to CORE_damax1buf
damax1buf(i) = unsafe_load(pointer(CORE_damax1buf, i + 1), :acquire)
damax1buf!(i, v) = unsafe_store!(pointer(CORE_damax1buf, i + 1), v, :release)

function CORE_dgetrf_rectil_init()
    for i in 0:AMAX1BUF_SIZE-1
        damax1buf!(i, -1.0)
    end
    global sfmin = LAPACKE_dlamch_work('S')
end

"CORE_damax1_thread with its pointer outputs returned: `(thwinner, diagvalue, globalamx)`."
function CORE_damax1_thread(localamx::Float64, thidx, thcnt, diagvalue::Float64, pividx, ipiv)
    if thidx == 0
        j = 0
        curval = localamx
        curamx = abs(localamx)

        # make sure everybody filled in their value
        for i in 1:thcnt-1
            while damax1buf(i << 1) == -1.0 # wait for thread i to store its value
            end
        end

        # better not fuse the loop above and below to make sure data is sync'd

        for i in 1:thcnt-1
            tmp = damax1buf((i << 1) + 1)
            if abs(tmp) > curamx
                curamx = abs(tmp)
                curval = tmp
                j = i
            end
        end

        if 0 == j
            ipiv[1] = pividx
        end

        # make sure everybody knows the amax value
        for i in 1:thcnt-1
            damax1buf!((i << 1) + 1, curval)
        end

        damax1buf!(0, -j - 2.0) # set the index of the winning thread
        damax1buf!(1, diagvalue) # set the index of the winning thread

        thwinner = j
        globalamx = curval

        for i in 1:thcnt-1
            damax1buf!(i << 1, -3.0)
        end

        # make sure everybody read the max value
        for i in 1:thcnt-1
            while damax1buf(i << 1) != -1.0
            end
        end

        damax1buf!(0, -1.0)
    else
        damax1buf!((thidx << 1) + 1, localamx)
        damax1buf!(thidx << 1, -2.0) # announce to thread 0 that local amax was stored
        while damax1buf(0) == -1.0 # wait for thread 0 to finish calculating the global amax
        end
        while damax1buf(thidx << 1) != -3.0 # wait for thread 0 to store amax
        end
        thwinner = trunc(Int, -damax1buf(0) - 2.0)
        diagvalue = damax1buf(1)
        globalamx = damax1buf((thidx << 1) + 1) # read the amax from the location adjacent to the one in the above loop
        damax1buf!(thidx << 1, -1.0) # signal thread 0 that this thread is done reading

        if thidx == thwinner
            ipiv[1] = pividx
        end

        while damax1buf(0) != -1.0 # wait for thread 0 to finish
        end
    end
    return thwinner, diagvalue, globalamx
end

# it's probably faster to implement a dedicated barrier
CORE_dbarrier_thread(thidx, thcnt) =
    (CORE_damax1_thread(1.0, thidx, thcnt, 0.0, 0, ptr(CORE_dbarrier_idum, thidx)); nothing)

function CORE_dgetrf_rectil_update(A::PLASMA_desc, IPIV, column, n1, n2, thidx, thcnt, ft, lt)
    zone = 1.0
    mzone = -1.0
    offset = A.i

    ldft = BLKLDD(A, 0)
    Atop = ptr(BLKADDR(A, 0, 0), column * ldft)
    Atop2 = ptr(Atop, n1 * ldft)

    if thidx == 0
        # Swap to the right
        for j in column:column+n1-1
            ip = IPIV[j+1] - offset - 1
            if ip != j
                it = ip ÷ A.mb
                i = ip % A.mb
                ld = BLKLDD(A, it)
                cblas_dswap(n2, ptr(Atop2, j), ldft, ptr(BLKADDR(A, it, 0), (column + n1) * ld + i), ld)
            end
        end

        # Trsm on the upper part
        U = ptr(Atop2, column)
        cblas_dtrsm(CblasLeft, CblasLower, CblasNoTrans, CblasUnit, n1, n2, zone, ptr(Atop, column), ldft, U, ldft)

        # Signal to other threads that they can start update
        CORE_dbarrier_thread(thidx, thcnt)

        # First tile
        L = ptr(Atop, column + n1)
        tmpM = min(ldft, A.m) - column - n1

        # Apply the GEMM
        cblas_dgemm(CblasNoTrans, CblasNoTrans, tmpM, n2, n1, mzone, L, ldft, U, ldft, zone, ptr(U, n1), ldft)
    else
        ld = BLKLDD(A, ft)
        L = ptr(BLKADDR(A, ft, 0), column * ld)
        lm = ft == A.mt - 1 ? A.m - ft * A.mb : A.mb

        U = ptr(Atop2, column)

        # Wait for pivoting and triangular solve to be finished before to really start the update
        CORE_dbarrier_thread(thidx, thcnt)

        # First tile
        # Apply the GEMM
        cblas_dgemm(CblasNoTrans, CblasNoTrans, lm, n2, n1, mzone, L, ld, U, ldft, zone, ptr(L, n1 * ld), ld)
    end

    # Update the other blocks
    for it in ft+1:lt-1
        ld = BLKLDD(A, it)
        L = ptr(BLKADDR(A, it, 0), column * ld)
        lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb

        # Apply the GEMM
        cblas_dgemm(CblasNoTrans, CblasNoTrans, lm, n2, n1, mzone, L, ld, U, ldft, zone, ptr(L, n1 * ld), ld)
    end
end

function CORE_dgetrf_rectil_rec(A::PLASMA_desc, IPIV, info::Vector{Cint}, pivot::Base.RefValue{Float64},
                                thidx, thcnt, column, width, ft, lt)
    zone = 1.0
    mzone = -1.0
    tmp2 = 0.0
    offset = A.i

    ldft = BLKLDD(A, 0)
    Atop = ptr(BLKADDR(A, 0, 0), column * ldft)

    if width > 1
        # Assumption: N = min( M, N );
        n1 = width ÷ 2
        n2 = width - n1

        Atop2 = ptr(Atop, n1 * ldft)

        CORE_dgetrf_rectil_rec(A, IPIV, info, pivot, thidx, thcnt, column, n1, ft, lt)

        info[1] != 0 && return

        if thidx == 0
            # Swap to the right
            for j in column:column+n1-1
                ip = IPIV[j+1] - offset - 1
                if ip != j
                    it = ip ÷ A.mb
                    i = ip % A.mb
                    ld = BLKLDD(A, it)
                    cblas_dswap(n2, ptr(Atop2, j), ldft, ptr(BLKADDR(A, it, 0), (column + n1) * ld + i), ld)
                end
            end
            # Trsm on the upper part
            U = ptr(Atop2, column)
            cblas_dtrsm(CblasLeft, CblasLower, CblasNoTrans, CblasUnit, n1, n2, zone, ptr(Atop, column), ldft, U, ldft)

            # SIgnal to other threads that they can start update
            CORE_dbarrier_thread(thidx, thcnt)
            pivval = pivot[]
            if pivval == 0.0
                info[1] = column + n1
                return
            elseif abs(pivval) >= sfmin
                piv_sf = true
                pivval = 1.0 / pivval
            else
                piv_sf = false
            end

            # First tile
            L = ptr(Atop, column + n1)
            tmpM = min(ldft, A.m) - column - n1

            # Scale last column of L
            if piv_sf
                cblas_dscal(tmpM, pivval, ptr(L, (n1 - 1) * ldft), 1)
            else
                Atop2 = ptr(L, (n1 - 1) * ldft)
                @inbounds for i in 1:tmpM
                    Atop2[i] = Atop2[i] / pivval
                end
            end

            # Apply the GEMM
            cblas_dgemm(CblasNoTrans, CblasNoTrans, tmpM, n2, n1, mzone, L, ldft, U, ldft, zone, ptr(U, n1), ldft)

            # Search Max in first column of U+n1
            tmp2 = U[n1+1]
            max_it = ft
            max_i = cblas_idamax(tmpM, ptr(U, n1), 1) + n1
            tmp1 = U[max_i+1]
            abstmp1 = abs(tmp1)
            max_i += column
        else
            pivval = pivot[]
            if pivval == 0.0
                info[1] = column + n1
                return
            elseif abs(pivval) >= sfmin
                piv_sf = true
                pivval = 1.0 / pivval
            else
                piv_sf = false
            end

            ld = BLKLDD(A, ft)
            L = ptr(BLKADDR(A, ft, 0), column * ld)
            lm = ft == A.mt - 1 ? A.m - ft * A.mb : A.mb

            U = ptr(Atop2, column)

            # First tile
            # Scale last column of L
            if piv_sf
                cblas_dscal(lm, pivval, ptr(L, (n1 - 1) * ld), 1)
            else
                Atop2 = ptr(L, (n1 - 1) * ld)
                @inbounds for i in 1:lm
                    Atop2[i] = Atop2[i] / pivval
                end
            end

            # Wait for pivoting and triangular solve to be finished before to really start the update
            CORE_dbarrier_thread(thidx, thcnt)

            # Apply the GEMM
            cblas_dgemm(CblasNoTrans, CblasNoTrans, lm, n2, n1, mzone, L, ld, U, ldft, zone, ptr(L, n1 * ld), ld)

            # Search Max in first column of L+n1*ld
            max_it = ft
            max_i = cblas_idamax(lm, ptr(L, n1 * ld), 1)
            tmp1 = L[n1*ld+max_i+1]
            abstmp1 = abs(tmp1)
        end

        # Update the other blocks
        for it in ft+1:lt-1
            ld = BLKLDD(A, it)
            L = ptr(BLKADDR(A, it, 0), column * ld)
            lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb

            # Scale last column of L
            if piv_sf
                cblas_dscal(lm, pivval, ptr(L, (n1 - 1) * ld), 1)
            else
                Atop2 = ptr(L, (n1 - 1) * ld)
                @inbounds for i in 1:lm
                    Atop2[i] = Atop2[i] / pivval
                end
            end

            # Apply the GEMM
            cblas_dgemm(CblasNoTrans, CblasNoTrans, lm, n2, n1, mzone, L, ld, U, ldft, zone, ptr(L, n1 * ld), ld)

            # Search the max on the first column of L+n1*ld
            jp = cblas_idamax(lm, ptr(L, n1 * ld), 1)
            if abs(L[n1*ld+jp+1]) > abstmp1
                tmp1 = L[n1*ld+jp+1]
                abstmp1 = abs(tmp1)
                max_i = jp
                max_it = it
            end
        end

        jp = offset + max_it * A.mb + max_i
        thwin, tmp2, pivot[] = CORE_damax1_thread(tmp1, thidx, thcnt, tmp2, jp + 1, ptr(IPIV, column + n1))

        if thidx == 0
            U[n1+1] = pivot[] # all threads have the pivot element: no need for synchronization
        end
        if thwin == thidx # the thread that owns the best pivot
            if jp - offset != column + n1 # if there is a need to exchange the pivot
                ld = BLKLDD(A, max_it)
                Atop2 = ptr(BLKADDR(A, max_it, 0), (column + n1) * ld + max_i)
                Atop2[1] = tmp2
            end
        end

        CORE_dgetrf_rectil_rec(A, IPIV, info, pivot, thidx, thcnt, column + n1, n2, ft, lt)
        info[1] != 0 && return

        if thidx == 0
            # Swap to the left
            for j in column+n1:column+width-1
                ip = IPIV[j+1] - offset - 1
                if ip != j
                    it = ip ÷ A.mb
                    i = ip % A.mb
                    ld = BLKLDD(A, it)
                    cblas_dswap(n1, ptr(Atop, j), ldft, ptr(BLKADDR(A, it, 0), column * ld + i), ld)
                end
            end
        end

    elseif width == 1

        # Search maximum for column 0
        if column == 0
            if thidx == 0
                tmp2 = Atop[column+1]
            end

            # First tmp1
            Atop2 = BLKADDR(A, ft, 0)
            lm = ft == A.mt - 1 ? A.m - ft * A.mb : A.mb
            max_it = ft
            max_i = cblas_idamax(lm, Atop2, 1)
            tmp1 = Atop2[max_i+1]
            abstmp1 = abs(tmp1)

            # Update
            for it in ft+1:lt-1
                Atop2 = BLKADDR(A, it, 0)
                lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb
                jp = cblas_idamax(lm, Atop2, 1)
                if abs(Atop2[jp+1]) > abstmp1
                    tmp1 = Atop2[jp+1]
                    abstmp1 = abs(tmp1)
                    max_i = jp
                    max_it = it
                end
            end

            jp = offset + max_it * A.mb + max_i
            thwin, tmp2, pivot[] = CORE_damax1_thread(tmp1, thidx, thcnt, tmp2, jp + 1, ptr(IPIV, column))

            if thidx == 0
                Atop[1] = pivot[] # all threads have the pivot element: no need for synchronization
            end
            if thwin == thidx # the thread that owns the best pivot
                if jp - offset != 0 # if there is a need to exchange the pivot
                    Atop2 = ptr(BLKADDR(A, max_it, 0), max_i)
                    Atop2[1] = tmp2
                end
            end
        end

        CORE_dbarrier_thread(thidx, thcnt)

        # If it is the last column, we just scale
        if column == min(A.m, A.n) - 1
            pivval = pivot[]
            if pivval != 0.0
                if thidx == 0
                    if abs(pivval) >= sfmin
                        pivval = 1.0 / pivval

                        # We guess than we never enter the function with m == A.mt-1
                        # because it means that there is only one thread
                        lm = ft == A.mt - 1 ? A.m - ft * A.mb : A.mb
                        cblas_dscal(lm - column - 1, pivval, ptr(Atop, column + 1), 1)

                        for it in ft+1:lt-1
                            ld = BLKLDD(A, it)
                            Atop2 = ptr(BLKADDR(A, it, 0), column * ld)
                            lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb
                            cblas_dscal(lm, pivval, Atop2, 1)
                        end
                    else
                        # We guess than we never enter the function with m == A.mt-1
                        # because it means that there is only one thread
                        Atop2 = ptr(Atop, column + 1)
                        lm = ft == A.mt - 1 ? A.m - ft * A.mb : A.mb

                        @inbounds for i in 1:lm-column-1
                            Atop2[i] = Atop2[i] / pivval
                        end

                        for it in ft+1:lt-1
                            ld = BLKLDD(A, it)
                            Atop2 = ptr(BLKADDR(A, it, 0), column * ld)
                            lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb

                            @inbounds for i in 1:lm
                                Atop2[i] = Atop2[i] / pivval
                            end
                        end
                    end
                else
                    if abs(pivval) >= sfmin
                        pivval = 1.0 / pivval

                        for it in ft:lt-1
                            ld = BLKLDD(A, it)
                            Atop2 = ptr(BLKADDR(A, it, 0), column * ld)
                            lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb
                            cblas_dscal(lm, pivval, Atop2, 1)
                        end
                    else
                        # We guess than we never enter the function with m == A.mt-1
                        # because it means that there is only one thread
                        for it in ft:lt-1
                            ld = BLKLDD(A, it)
                            Atop2 = ptr(BLKADDR(A, it, 0), column * ld)
                            lm = it == A.mt - 1 ? A.m - it * A.mb : A.mb

                            @inbounds for i in 1:lm
                                Atop2[i] = Atop2[i] / pivval
                            end
                        end
                    end
                end
            else
                info[1] = column + 1
                return
            end
        end
    end
    return
end

function CORE_dgetrf_rectil(A::PLASMA_desc, IPIV, info::Vector{Cint})
    thidx = Int(info[2])
    thcnt = min(Int(info[3]), A.mt)
    minMN = min(A.m, A.n)
    pivot = Ref(0.0)

    info[1] = 0
    info[3] = thcnt

    if A.nt > 1
        coreblas_error("CORE_dgetrf_rectil", 1, "Illegal value of A.nt")
        info[1] = -1
        return -1
    end

    thidx >= thcnt && return 0

    q = A.mt ÷ thcnt
    r = A.mt % thcnt

    if thidx < r
        q += 1
        ft = thidx * q
        lt = ft + q
    else
        ft = r * (q + 1) + (thidx - r) * q
        lt = ft + q
        lt = min(lt, A.mt)
    end

    CORE_dgetrf_rectil_rec(A, IPIV, info, pivot, thidx, thcnt, 0, minMN, ft, lt)

    if A.n > minMN
        CORE_dgetrf_rectil_update(A, IPIV, 0, minMN, A.n - minMN, thidx, thcnt, ft, lt)
    end

    return Int(info[1])
end
