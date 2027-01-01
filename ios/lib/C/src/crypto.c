// CommonCrypto for C. What is counted is the runtime's: what each number asks for is said in `digest.kova` and `cryptor.kova`.
#include "native.h"
#include <CommonCrypto/CommonCrypto.h>
#include <CommonCrypto/CommonRandom.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

static void unready(const char *what, unsigned a, unsigned b) {
    char text[120];
    snprintf(text, sizeof text, "not ready: %s %u in the mode %u", what, a, b);
    __native_fail(text, 86);
}

static unsigned char *whole(int kind, const void *data, CC_LONG len, unsigned char *md) {
    unsigned long long state[26];
    if (!md) return 0;
    __native_digest(kind, 0, state, 0, 0, 0);
    if (len) __native_digest(kind, 1, state, data, len, 0);
    __native_digest(kind, 2, state, 0, 0, md);
    return md;
}
#define HASH(NAME, CONTEXT, KIND)                                                                                                   \
    int CC_##NAME##_Init(CONTEXT *c) { return c ? __native_digest(KIND, 0, c, 0, 0, 0), 1 : 0; }                                     \
    int CC_##NAME##_Update(CONTEXT *c, const void *data, CC_LONG len) { return c && len ? __native_digest(KIND, 1, c, data, len, 0), 1 : 1; } \
    int CC_##NAME##_Final(unsigned char *md, CONTEXT *c) { return c && md ? __native_digest(KIND, 2, c, 0, 0, md), 1 : 0; }          \
    unsigned char *CC_##NAME(const void *data, CC_LONG len, unsigned char *md) { return whole(KIND, data, len, md); }
HASH(MD2, CC_MD2_CTX, 7)
HASH(MD4, CC_MD4_CTX, 6)
HASH(MD5, CC_MD5_CTX, 0)
HASH(SHA1, CC_SHA1_CTX, 1)
HASH(SHA224, CC_SHA256_CTX, 2)
HASH(SHA256, CC_SHA256_CTX, 3)
HASH(SHA384, CC_SHA512_CTX, 4)
HASH(SHA512, CC_SHA512_CTX, 5)

// Which hash it is is in the last word.
void CCHmacInit(CCHmacContext *ctx, CCHmacAlgorithm algorithm, const void *key, size_t keyLength) {
    static const unsigned char kinds[6] = {1, 0, 3, 4, 5, 2};
    if (algorithm > 5) unready("CCHmac with the algorithm", algorithm, 0);
    ctx->ctx[95] = kinds[algorithm];
    __native_mac(ctx->ctx[95], 0, ctx, key, keyLength, 0);
}
void CCHmacUpdate(CCHmacContext *ctx, const void *data, size_t dataLength) { __native_mac(ctx->ctx[95], 1, ctx, data, dataLength, 0); }
void CCHmacFinal(CCHmacContext *ctx, void *macOut) { __native_mac(ctx->ctx[95], 2, ctx, 0, 0, macOut); }
void CCHmac(CCHmacAlgorithm algorithm, const void *key, size_t keyLength, const void *data, size_t dataLength, void *macOut) {
    CCHmacContext c;
    CCHmacInit(&c, algorithm, key, keyLength);
    CCHmacUpdate(&c, data, dataLength);
    CCHmacFinal(&c, macOut);
}

int CCKeyDerivationPBKDF(CCPBKDFAlgorithm algorithm, const char *password, size_t passwordLen, const uint8_t *salt, size_t saltLen,
    CCPseudoRandomAlgorithm prf, unsigned rounds, uint8_t *derivedKey, size_t derivedKeyLen) {
    if (algorithm != kCCPBKDF2 || !password || (!salt && saltLen) || prf < 1 || prf > 5 || !rounds || !derivedKey || !derivedKeyLen) return kCCParamError;
    __native_derive(prf, password, passwordLen, salt, saltLen, rounds, derivedKey, derivedKeyLen);
    return 0;
}
// How many rounds take so many milliseconds here
unsigned CCCalibratePBKDF(CCPBKDFAlgorithm algorithm, size_t passwordLen, size_t saltLen, CCPseudoRandomAlgorithm prf, size_t derivedKeyLen, uint32_t msec) {
    if (algorithm != kCCPBKDF2 || prf < 1 || prf > 5 || !derivedKeyLen) return kCCParamError;
    uint8_t *room = calloc(1, passwordLen + saltLen + derivedKeyLen);
    unsigned long rounds = 10000, begun = clock_gettime_nsec_np(CLOCK_UPTIME_RAW);
    __native_derive(prf, room, passwordLen, room + passwordLen, saltLen, rounds, room + passwordLen + saltLen, derivedKeyLen);
    unsigned long took = clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - begun + 1, out = rounds * msec * 1000000 / took;
    free(room);
    return out > UINT32_MAX ? UINT32_MAX : out;
}

CCRNGStatus CCRandomGenerateBytes(void *bytes, size_t count) {
    if (!count) return 0;
    if (!bytes) return kCCParamError;
    arc4random_buf(bytes, count);
    return 0;
}

// ---- ciphers ----

struct _CCCryptor {
    unsigned long long words[50];
};

static CCCryptorStatus begin(struct _CCCryptor *c, CCOperation op, CCMode mode, CCAlgorithm alg, int padded, const void *key, size_t size, const void *iv) {
    if (op > 1) unready("a CCCryptor with the operation", op, mode);
    unsigned long ways = op | (padded ? 2 : 0) | (mode & 255) << 8 | (unsigned long)(alg & 0xFFFF) << 16;
    long s = __native_cryptor(0, c, ways, (unsigned long)key, size, (unsigned long)iv, 0, 0);
    if (s == 1) unready("a CCCryptor with the algorithm", alg, mode);
    return s;
}
static CCMode mode_of(CCOptions o) { return o & kCCOptionECBMode ? kCCModeECB : kCCModeCBC; }

CCCryptorStatus CCCryptorCreateWithMode(CCOperation op, CCMode mode, CCAlgorithm alg, CCPadding padding, const void *iv, const void *key,
    size_t keyLength, const void *tweak, size_t tweakLength, int numRounds, CCModeOptions options, CCCryptorRef *cryptorRef) {
    if (!cryptorRef) return kCCParamError;
    struct _CCCryptor *c = malloc(sizeof *c);
    CCCryptorStatus s = begin(c, op, mode, alg, padding == ccPKCS7Padding, key, keyLength, iv);
    if (s) free(c);
    else *cryptorRef = c;
    return s;
}
CCCryptorStatus CCCryptorCreate(CCOperation op, CCAlgorithm alg, CCOptions options, const void *key, size_t keyLength, const void *iv, CCCryptorRef *cryptorRef) {
    return CCCryptorCreateWithMode(op, mode_of(options), alg, options & kCCOptionPKCS7Padding, iv, key, keyLength, 0, 0, 0, 0, cryptorRef);
}
CCCryptorStatus CCCryptorRelease(CCCryptorRef c) {
    if (c) memset_s(c, sizeof *c, 0, sizeof *c);
    free(c);
    return 0;
}
CCCryptorStatus CCCryptorUpdate(CCCryptorRef c, const void *dataIn, size_t dataInLength, void *dataOut, size_t dataOutAvailable, size_t *dataOutMoved) {
    if (!c) return kCCParamError;
    return __native_cryptor(1, c, (unsigned long)dataIn, dataInLength, (unsigned long)dataOut, dataOutAvailable, (unsigned long)dataOutMoved, 0);
}
CCCryptorStatus CCCryptorFinal(CCCryptorRef c, void *dataOut, size_t dataOutAvailable, size_t *dataOutMoved) {
    return c ? __native_cryptor(2, c, (unsigned long)dataOut, dataOutAvailable, (unsigned long)dataOutMoved, 0, 0, 0) : kCCParamError;
}
size_t CCCryptorGetOutputLength(CCCryptorRef c, size_t inputLength, bool final) { return c ? __native_cryptor(3, c, inputLength, final, 0, 0, 0, 0) : 0; }
CCCryptorStatus CCCryptorReset(CCCryptorRef c, const void *iv) { return c ? __native_cryptor(4, c, (unsigned long)iv, 0, 0, 0, 0, 0) : kCCParamError; }
CCCryptorStatus CCCrypt(CCOperation op, CCAlgorithm alg, CCOptions options, const void *key, size_t keyLength, const void *iv, const void *dataIn,
    size_t dataInLength, void *dataOut, size_t dataOutAvailable, size_t *dataOutMoved) {
    struct _CCCryptor c;
    CCCryptorStatus s = begin(&c, op, mode_of(options), alg, options & kCCOptionPKCS7Padding, key, keyLength, iv);
    if (!s) s = __native_cryptor(5, &c, (unsigned long)dataIn, dataInLength, (unsigned long)dataOut, dataOutAvailable, (unsigned long)dataOutMoved, 0);
    memset_s(&c, sizeof c, 0, sizeof c);
    return s;
}

// ---- keys in keys (RFC 3394) ----

size_t CCSymmetricWrappedSize(CCWrappingAlgorithm algorithm, size_t rawKeyLen) { return rawKeyLen + 8; }
size_t CCSymmetricUnwrappedSize(CCWrappingAlgorithm algorithm, size_t wrappedKeyLen) { return wrappedKeyLen - 8; }

// `all` is the block before and `n` more, eight bytes each.
static int pass(uint8_t *all, size_t n, const uint8_t *kek, size_t kekLen, int back) {
    struct _CCCryptor c;
    uint8_t block[16];
    if (begin(&c, back, kCCModeECB, kCCAlgorithmAES, 0, kek, kekLen, 0)) return 0;
    for (size_t step = 0; step < 6 * n; step++) {
        size_t t = back ? 6 * n - step : step + 1;
        uint8_t *one = all + 8 * ((t - 1) % n + 1);
        memcpy(block, all, 8);
        for (int k = 0; back && k < 8; k++) block[7 - k] ^= t >> (8 * k);
        memcpy(block + 8, one, 8);
        CCCryptorUpdate(&c, block, 16, block, 16, 0);
        for (int k = 0; !back && k < 8; k++) block[7 - k] ^= t >> (8 * k);
        memcpy(all, block, 8);
        memcpy(one, block + 8, 8);
    }
    return 1;
}
int CCSymmetricKeyWrap(CCWrappingAlgorithm algorithm, const uint8_t *iv, size_t ivLen, const uint8_t *kek, size_t kekLen, const uint8_t *rawKey,
    size_t rawKeyLen, uint8_t *wrappedKey, size_t *wrappedKeyLen) {
    size_t room = *wrappedKeyLen;
    *wrappedKeyLen = 0;
    if (algorithm != kCCWRAPAES || ivLen != 8 || rawKeyLen < 16 || rawKeyLen % 8) return kCCParamError;
    if (room < rawKeyLen + 8) {
        *wrappedKeyLen = rawKeyLen + 8;
        return kCCBufferTooSmall;
    }
    memmove(wrappedKey + 8, rawKey, rawKeyLen);
    memcpy(wrappedKey, iv, 8);
    if (!pass(wrappedKey, rawKeyLen / 8, kek, kekLen, 0)) return kCCParamError;
    *wrappedKeyLen = rawKeyLen + 8;
    return 0;
}
int CCSymmetricKeyUnwrap(CCWrappingAlgorithm algorithm, const uint8_t *iv, size_t ivLen, const uint8_t *kek, size_t kekLen, const uint8_t *wrappedKey,
    size_t wrappedKeyLen, uint8_t *rawKey, size_t *rawKeyLen) {
    size_t room = *rawKeyLen;
    *rawKeyLen = 0;
    if (algorithm != kCCWRAPAES || ivLen != 8) return kCCParamError;
    if (wrappedKeyLen < 24 || wrappedKeyLen % 8) return kCCDecodeError;
    if (room < wrappedKeyLen - 8) {
        *rawKeyLen = wrappedKeyLen - 8;
        return kCCBufferTooSmall;
    }
    uint8_t *all = malloc(wrappedKeyLen);
    memcpy(all, wrappedKey, wrappedKeyLen);
    int out = pass(all, wrappedKeyLen / 8 - 1, kek, kekLen, 1) ? 0 : kCCParamError;
    if (!out && memcmp(all, iv, 8)) out = kCCDecodeError;
    if (!out) {
        memcpy(rawKey, all + 8, wrappedKeyLen - 8);
        *rawKeyLen = wrappedKeyLen - 8;
    }
    memset_s(all, wrappedKeyLen, 0, wrappedKeyLen);
    free(all);
    return out;
}
