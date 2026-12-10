# jlesc llm.c: port of jlesc/openmp/llm.c/llmc/rand.h (MIT)
# The Mersenne Twister part used by the dataloader.

const MERSENNE_STATE_M = 397
const MERSENNE_STATE_N = 624
const LMASK = 0x7fffffff
const UMASK = 0x80000000

mutable struct mt19937_state
    seed_::UInt64
    left_::Int32
    next_::UInt32
    state_::Vector{UInt32}
    MATRIX_A::NTuple{2,UInt32}
end
mt19937_state() = mt19937_state(0, 0, 0, zeros(UInt32, MERSENNE_STATE_N), (0, 0))

function manual_seed(state::mt19937_state, seed::UInt32)
    state.MATRIX_A = (0x00000000, 0x9908b0df)
    s = state.state_
    s[1] = seed
    for j in 1:MERSENNE_STATE_N-1
        s[j+1] = UInt32(1812433253) * (s[j] ⊻ (s[j] >> 30)) + UInt32(j)
    end
    state.left_ = 1
    state.next_ = 0
    return nothing
end

function next_state(state::mt19937_state)
    state.left_ = MERSENNE_STATE_N
    state.next_ = 0
    s = state.state_
    A = state.MATRIX_A
    for j in 0:MERSENNE_STATE_N-MERSENNE_STATE_M-1
        y = (s[j+1] & UMASK) | (s[j+2] & LMASK)
        s[j+1] = s[j+MERSENNE_STATE_M+1] ⊻ (y >> 1) ⊻ A[(y & 0x1)+1]
    end
    for j in MERSENNE_STATE_N-MERSENNE_STATE_M:MERSENNE_STATE_N-2
        y = (s[j+1] & UMASK) | (s[j+2] & LMASK)
        s[j+1] = s[j+MERSENNE_STATE_M-MERSENNE_STATE_N+1] ⊻ (y >> 1) ⊻ A[(y & 0x1)+1]
    end
    y = (s[MERSENNE_STATE_N] & UMASK) | (s[1] & LMASK)
    s[MERSENNE_STATE_N] = s[MERSENNE_STATE_M] ⊻ (y >> 1) ⊻ A[(y & 0x1)+1]
    return nothing
end

function randint32(state::mt19937_state)::UInt32
    if state.MATRIX_A[1] != 0 || state.MATRIX_A[2] != 0x9908b0df
        manual_seed(state, UInt32(5489))
    end
    state.left_ -= Int32(1)
    state.left_ <= 0 && next_state(state)
    y = state.state_[state.next_+1]
    state.next_ += UInt32(1)
    y ⊻= y >> 11
    y ⊻= (y << 7) & 0x9d2c5680
    y ⊻= (y << 15) & 0xefc60000
    y ⊻= y >> 18
    return y
end

function init_identity_permutation(data::Vector{Int32}, numel::Int)
    for i in 0:numel-1
        data[i+1] = i
    end
end

function random_permutation(data::Vector{Int32}, numel::Int, state::mt19937_state)
    for i in numel-1:-1:1
        j = Int(randint32(state) % UInt32(i + 1))
        data[i+1], data[j+1] = data[j+1], data[i+1]
    end
end
