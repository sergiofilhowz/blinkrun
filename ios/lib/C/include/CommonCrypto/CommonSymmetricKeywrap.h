#pragma once
#include <stddef.h>
#include <stdint.h>
enum { kCCWRAPAES = 1 };
typedef uint32_t CCWrappingAlgorithm;
static const uint8_t *const CCrfc3394_iv = (const uint8_t *)"\xA6\xA6\xA6\xA6\xA6\xA6\xA6\xA6";
static const size_t CCrfc3394_ivLen = 8;
int CCSymmetricKeyWrap(CCWrappingAlgorithm algorithm, const uint8_t *iv, size_t ivLen, const uint8_t *kek, size_t kekLen, const uint8_t *rawKey,
    size_t rawKeyLen, uint8_t *wrappedKey, size_t *wrappedKeyLen);
int CCSymmetricKeyUnwrap(CCWrappingAlgorithm algorithm, const uint8_t *iv, size_t ivLen, const uint8_t *kek, size_t kekLen, const uint8_t *wrappedKey,
    size_t wrappedKeyLen, uint8_t *rawKey, size_t *rawKeyLen);
size_t CCSymmetricWrappedSize(CCWrappingAlgorithm algorithm, size_t rawKeyLen);
size_t CCSymmetricUnwrappedSize(CCWrappingAlgorithm algorithm, size_t wrappedKeyLen);
