#include "Worker.cuh"

__device__ __constant__ uint64_t _stride[5];
__device__ __shared__ uint32_t _blockResults[4096];
__device__ __shared__ bool _blockResultFlag[1];

__global__ void kernelUncompressed(bool* buffResult, bool* buffCollectorWork, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks, const uint32_t checksum) {
    uint64_t _start[5];

    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (_checksumDoubleSha256CheckUncompressed(checksum, nullptr, _start)) {
            buffResult[resultIx] = true;
            buffCollectorWork[0] = true;
        }
        _add(_start, _stride);        
    }
}
__global__ void kernelCompressed(bool* buffResult, bool* buffCollectorWork, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks, const uint32_t checksum) {
    uint64_t _start[5];

    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (((_start[0] & 0xff00000000) >> 32) != 0x01) {
            _add(_start, _stride);
            continue;
        }
        if (_checksumDoubleSha256CheckCompressed(checksum, nullptr, _start)) {
            buffResult[resultIx] = true;
            buffCollectorWork[0] = true;
        }        
        _add(_start, _stride);
    }    
}
__global__ void kernelUncompressed(bool* buffResult, bool* buffCollectorWork, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks) {
	uint64_t _start[5];

    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
	for (uint64_t i = 0, resultIx = tIx ; i < threadNumberOfChecks; i++, resultIx++) {
        if (_checksumDoubleSha256CheckUncompressed(_start[0] & 0xffffffff, nullptr, _start)) {
            buffResult[resultIx] = true;
            buffCollectorWork[0] = true;
        }        
		_add(_start, _stride);
	}
}
__global__ void kernelCompressed(bool* buffResult, bool* buffCollectorWork, uint64_t* const __restrict__  buffRangeStart, const int threadNumberOfChecks) {
    uint64_t _start[5];

    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (((_start[0] & 0xff00000000) >> 32) != 0x01) {
            _add(_start, _stride);
            continue;
        }
        if (_checksumDoubleSha256CheckCompressed(_start[0] & 0xffffffff, nullptr, _start)) {
            buffResult[resultIx] = true;
            buffCollectorWork[0] = true;
        }        
        _add(_start, _stride);
    }
}
__global__ void resultCollector(bool* buffResult, uint64_t* buffCombinedResult, const uint64_t threadsInBlockNumberOfChecks) {
    if (buffCombinedResult[blockIdx.x] == 0xffffffffffff) {
        return;
    }
    uint64_t starterI = 0, starter = blockIdx.x * blockDim.x * threadsInBlockNumberOfChecks;
    if (buffCombinedResult[blockIdx.x] != 0) {
        starterI = buffCombinedResult[blockIdx.x] - starter + 1;
        starter = buffCombinedResult[blockIdx.x] + 1;
    }
    for (uint64_t i = starterI, resultIx = starter; i < threadsInBlockNumberOfChecks; i++, resultIx++) {
        if (buffResult[resultIx]) {
            buffCombinedResult[blockIdx.x] = resultIx;
            buffResult[resultIx] = false;
            return;
        }
    }
    buffCombinedResult[blockIdx.x] = 0xffffffffffff;
}

__global__ void kernelUncompressed(uint32_t* unifiedResult, bool* isResultFlag, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks, const uint32_t checksum) {
    uint64_t _start[5];

    int64_t resIx = threadIdx.x;
    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    bool wasResult = false;
    initShared();
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (_checksumDoubleSha256CheckUncompressed(checksum, nullptr, _start)) {
            _blockResults[resIx] = resultIx;
            if (!wasResult) {
                _blockResultFlag[0] = true;
            }
            wasResult = true;
            resIx += blockDim.x;
        }
        _add(_start, _stride);
    }
    summaryShared(unifiedResult, isResultFlag);
}
__global__ void kernelUncompressed(uint32_t* unifiedResult, bool* isResultFlag, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks) {
    uint64_t _start[5];

    int64_t resIx = threadIdx.x;
    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    bool wasResult = false;
    initShared();
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (_checksumDoubleSha256CheckUncompressed(_start[0] & 0xffffffff, nullptr, _start)) {
            _blockResults[resIx] = resultIx;
            if (!wasResult) {
                _blockResultFlag[0] = true;
            }
            wasResult = true;
            resIx += blockDim.x;
        }
        _add(_start, _stride);
    }
    summaryShared(unifiedResult, isResultFlag);
}
__global__ void kernelCompressed(uint32_t* unifiedResult, bool* isResultFlag, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks) {
    uint64_t _start[5];

    int64_t resIx = threadIdx.x;
    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    bool wasResult = false;
    initShared();
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (((_start[0] & 0xff00000000) >> 32) != 0x01) {
            _add(_start, _stride);
            continue;
        }
        if (_checksumDoubleSha256CheckCompressed(_start[0] & 0xffffffff, nullptr, _start)) {
            _blockResults[resIx] = resultIx;
            if (!wasResult) {
                _blockResultFlag[0] = true;
            }
            wasResult = true;
            resIx += blockDim.x;            
        }
        _add(_start, _stride);
    }
    summaryShared(unifiedResult, isResultFlag);
}
__global__ void kernelCompressed(uint32_t* unifiedResult, bool* isResultFlag, uint64_t* const __restrict__ buffRangeStart, const int threadNumberOfChecks, const uint32_t checksum) {
    uint64_t _start[5];

    int64_t resIx = threadIdx.x;
    int64_t tIx = (threadIdx.x + blockIdx.x * blockDim.x) * threadNumberOfChecks;
    IMult(_start, _stride, tIx);
    _add(_start, buffRangeStart);
    bool wasResult = false;
    initShared();
    for (uint64_t i = 0, resultIx = tIx; i < threadNumberOfChecks; i++, resultIx++) {
        if (((_start[0] & 0xff00000000) >> 32) != 0x01) {
            _add(_start, _stride);
            continue;
        }
        if (_checksumDoubleSha256CheckCompressed(checksum, nullptr, _start)) {
            _blockResults[resIx] = resultIx;
            if (!wasResult) {
                _blockResultFlag[0] = true;
            }
            wasResult = true;
            resIx += blockDim.x;
        }
        _add(_start, _stride);
    }
    summaryShared(unifiedResult, isResultFlag);
}

__device__ void initShared() {
    if (threadIdx.x == 0) {
        _blockResultFlag[0] = false;
        for (int i = 0; i < blockDim.x * 4; i++) {
            _blockResults[i] = UINT32_MAX;
        }
    }
    __syncthreads();
}
__device__ void summaryShared(uint32_t* unifiedResult, bool* isResultFlag) {
    __syncthreads();
    if (_blockResultFlag[0] && threadIdx.x == 0) {
        isResultFlag[0] = true;
        for (int i = 0, rIx = blockIdx.x; i < blockDim.x * 4; i++) {
            if (_blockResults[i] != UINT32_MAX) {
                unifiedResult[rIx] = _blockResults[i];
                rIx += gridDim.x;
            }
        }
    }
}

__device__ __forceinline__ beu32 _doubleSha256FirstWordFromWords(
    beu32 m0, beu32 m1, beu32 m2, beu32 m3,
    beu32 m4, beu32 m5, beu32 m6, beu32 m7,
    beu32 m8, beu32 m9, beu32 m10, beu32 m11,
    beu32 m12, beu32 m13, beu32 m14, beu32 m15)
{
    beu32 h0_0, h0_1, h0_2, h0_3, h0_4, h0_5, h0_6, h0_7;
    beu32 h1_0, h1_1, h1_2, h1_3, h1_4, h1_5, h1_6, h1_7;

    sha256_chunk(
        m0, m1, m2, m3,
        m4, m5, m6, m7,
        m8, m9, m10, m11,
        m12, m13, m14, m15,
        0x6a09e667, &h0_0,
        0xbb67ae85, &h0_1,
        0x3c6ef372, &h0_2,
        0xa54ff53a, &h0_3,
        0x510e527f, &h0_4,
        0x9b05688c, &h0_5,
        0x1f83d9ab, &h0_6,
        0x5be0cd19, &h0_7);

    sha256_chunk(
        h0_0, h0_1, h0_2, h0_3,
        h0_4, h0_5, h0_6, h0_7,
        0x80000000, 0x00000000, 0x00000000, 0x00000000,
        0x00000000, 0x00000000, 0x00000000, 0x00000100,
        0x6a09e667, &h1_0,
        0xbb67ae85, &h1_1,
        0x3c6ef372, &h1_2,
        0xa54ff53a, &h1_3,
        0x510e527f, &h1_4,
        0x9b05688c, &h1_5,
        0x1f83d9ab, &h1_6,
        0x5be0cd19, &h1_7);

    return h1_0;
}

__device__ bool _checksumDoubleSha256CheckCompressed(unsigned int checksum, beu32* d_hash, uint64_t* _start) {
    beu32 m0 = (beu32)(_start[4] >> 16);
    beu32 m1 = (beu32)((_start[4] & 0x0000ffffULL) << 16 | (_start[3] >> 48));
    beu32 m2 = (beu32)((_start[3] & 0xffffffffffffULL) >> 16);
    beu32 m3 = (beu32)((_start[3] & 0x0000ffffULL) << 16 | (_start[2] >> 48));
    beu32 m4 = (beu32)((_start[2] & 0xffffffffffffULL) >> 16);
    beu32 m5 = (beu32)((_start[2] & 0x0000ffffULL) << 16 | (_start[1] >> 48));
    beu32 m6 = (beu32)((_start[1] & 0xffffffffffffULL) >> 16);
    beu32 m7 = (beu32)((_start[1] & 0x0000ffffULL) << 16 | (_start[0] >> 48));
    beu32 m8 = (beu32)(((_start[0] & 0xffffffffffffULL) >> 16) & 0xffff0000ULL | 0x00008000ULL);
    beu32 m9 = 0x00000000U;
    beu32 m10 = 0x00000000U;
    beu32 m11 = 0x00000000U;
    beu32 m12 = 0x00000000U;
    beu32 m13 = 0x00000000U;
    beu32 m14 = 0x00000000U;
    beu32 m15 = 0x00000110U;

    beu32 firstWord = _doubleSha256FirstWordFromWords(
        m0, m1, m2, m3,
        m4, m5, m6, m7,
        m8, m9, m10, m11,
        m12, m13, m14, m15);

    return (checksum == firstWord);
}

__device__ bool _checksumDoubleSha256CheckUncompressed(unsigned int checksum, beu32* d_hash, uint64_t* _start) {
    beu32 m0 = (beu32)(_start[4] >> 8);
    beu32 m1 = (beu32)((_start[4] & 0x000000ffULL) << 24 | (_start[3] >> 40));
    beu32 m2 = (beu32)((_start[3] & 0xffffffffffULL) >> 8);
    beu32 m3 = (beu32)((_start[3] & 0x000000ffULL) << 24 | (_start[2] >> 40));
    beu32 m4 = (beu32)((_start[2] & 0xffffffffffULL) >> 8);
    beu32 m5 = (beu32)((_start[2] & 0x000000ffULL) << 24 | (_start[1] >> 40));
    beu32 m6 = (beu32)((_start[1] & 0xffffffffffULL) >> 8);
    beu32 m7 = (beu32)((_start[1] & 0x000000ffULL) << 24 | (_start[0] >> 40));
    beu32 m8 = (beu32)(((_start[0] & 0xffffffffffULL) >> 8) & 0xff000000ULL | 0x00800000ULL);
    beu32 m9 = 0x00000000U;
    beu32 m10 = 0x00000000U;
    beu32 m11 = 0x00000000U;
    beu32 m12 = 0x00000000U;
    beu32 m13 = 0x00000000U;
    beu32 m14 = 0x00000000U;
    beu32 m15 = 0x00000108U;

    beu32 firstWord = _doubleSha256FirstWordFromWords(
        m0, m1, m2, m3,
        m4, m5, m6, m7,
        m8, m9, m10, m11,
        m12, m13, m14, m15);

    return (checksum == firstWord);
}

__device__ void sha256Kernel(beu32* const hash, C16(COMMA, EMPTY)) {
#undef  H
#define H(i,alpha,magic)  beu32 hout##i;

    H8(EMPTY, EMPTY);

#undef  C
#define C(i)              c##i

#undef  H
#define H(i,alpha,magic)  &hout##i

    sha256_chunk0(C16(COMMA, EMPTY), H8(COMMA, EMPTY));

    //
    // SAVE H'S FOR NOW JUST SO NVCC DOESN'T OPTIMIZE EVERYTHING AWAY
    //
#undef  H
#define H(i,alpha,magic)  hash[i] = hout##i;

    H8(EMPTY, EMPTY);
}

__device__ void _add(uint64_t* C, uint64_t* A) {
    __Add1(C, A);
}

__device__ void _load(uint64_t* C, uint64_t* A) {
    __Load(C, A);
}


__device__ void IMult(uint64_t* r, uint64_t* a, int64_t b) {
    uint64_t t[NBBLOCK];
    // Make b positive
    int64_t msk = b >> 63;
    int64_t nmsk = ~msk;
    b = ((-b) & msk) | (b & ~msk);
    USUBO(t[0], a[0] & nmsk, a[0] & msk);
    USUBC(t[1], a[1] & nmsk, a[1] & msk);
    USUBC(t[2], a[2] & nmsk, a[2] & msk);
    USUBC(t[3], a[3] & nmsk, a[3] & msk);
    USUB(t[4], a[4] & nmsk, a[4] & msk);
    Mult2(r, t, b)
}

cudaError_t loadStride(uint64_t* stride){
    return cudaMemcpyToSymbol(_stride, stride, 5 * sizeof(uint64_t));
}