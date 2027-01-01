// CommonCrypto as C has it
#include <CommonCrypto/CommonCrypto.h>
#include <CommonCrypto/CommonRandom.h>
#include <stdio.h>
#include <string.h>
static void hex(const char *name, const unsigned char *b, size_t n) {
    printf("%s ", name);
    for (size_t i = 0; i < n; i++) printf("%02x", b[i]);
    printf("\n");
}
int program(void) {
    unsigned char text[300], key[32], iv[16], out[400], back[400];
    size_t moved = 0, got = 0;
    for (int i = 0; i < 300; i++) text[i] = i * 7;
    for (int i = 0; i < 32; i++) key[i] = i * 5 + 1;
    for (int i = 0; i < 16; i++) iv[i] = 200 - i;
    hex("md2", CC_MD2(text, 300, out), 16);
    hex("md4", CC_MD4(text, 300, out), 16);
    hex("md5", CC_MD5(text, 300, out), 16);
    hex("sha1", CC_SHA1(text, 300, out), 20);
    hex("sha224", CC_SHA224(text, 300, out), 28);
    hex("sha256", CC_SHA256(text, 300, out), 32);
    hex("sha384", CC_SHA384(text, 300, out), 48);
    hex("sha512", CC_SHA512(text, 300, out), 64);
    CC_SHA256_CTX c;
    printf("%d", CC_SHA256_Init(&c));
    for (int i = 0; i < 300; i += 30) printf("%d", CC_SHA256_Update(&c, text + i, 30));
    printf("%d\n", CC_SHA256_Final(out, &c));
    hex("sha256", out, 32);
    for (CCHmacAlgorithm a = 0; a < 6; a++) {
        memset(out, 0, sizeof out);
        CCHmac(a, key, 32, text, 300, out);
        hex("hmac", out, 64);
    }
    printf("%d\n", CCKeyDerivationPBKDF(kCCPBKDF2, "password", 8, text, 16, kCCPRFHmacAlgSHA512, 100, out, 100));
    hex("pbkdf2", out, 100);
    for (CCAlgorithm a = 0; a < 5; a++) {
        static const int sizes[] = {32, 8, 24, 0, 16};
        if (a == kCCAlgorithmCAST) continue;
        int s = CCCrypt(kCCEncrypt, a, kCCOptionPKCS7Padding, key, sizes[a], iv, text, 50, out, 400, &moved);
        printf("%d %d %zu ", a, s, moved);
        hex("sealed", out, moved);
        s = CCCrypt(kCCDecrypt, a, kCCOptionPKCS7Padding, key, sizes[a], iv, out, moved, back, 400, &got);
        printf("%d %zu %d\n", s, got, memcmp(back, text, 50));
    }
    CCCryptorRef one;
    printf("%d ", CCCryptorCreateWithMode(kCCEncrypt, kCCModeCTR, kCCAlgorithmAES, ccNoPadding, iv, key, 16, 0, 0, 0, kCCModeOptionCTR_BE, &one));
    printf("%d %zu ", CCCryptorUpdate(one, text, 77, out, 400, &moved), moved);
    printf("%d %zu ", CCCryptorUpdate(one, text + 77, 23, out + 77, 400, &moved), CCCryptorGetOutputLength(one, 9, true));
    printf("%d %zu %d\n", CCCryptorFinal(one, out + 100, 300, &moved), moved, CCCryptorRelease(one));
    hex("ctr", out, 100);
    size_t room = CCSymmetricWrappedSize(kCCWRAPAES, 24);
    int s = CCSymmetricKeyWrap(kCCWRAPAES, CCrfc3394_iv, CCrfc3394_ivLen, key, 16, text, 24, out, &room);
    printf("%d %zu ", s, room);
    hex("wrapped", out, room);
    got = 24;
    s = CCSymmetricKeyUnwrap(kCCWRAPAES, CCrfc3394_iv, CCrfc3394_ivLen, key, 16, out, room, back, &got);
    printf("%d %zu %d\n", s, got, memcmp(back, text, 24));
    printf("%d %d\n", CCRandomGenerateBytes(out, 32), CCRandomGenerateBytes(0, 1));
    printf("%zu %zu %zu %zu %zu %zu %zu\n", sizeof(CC_MD2_CTX), sizeof(CC_MD4_CTX), sizeof(CC_MD5_CTX), sizeof(CC_SHA1_CTX), sizeof(CC_SHA256_CTX), sizeof(CC_SHA512_CTX), sizeof(CCHmacContext));
    printf("%d %d %d %d %d\n", kCCContextSizeAES128, kCCContextSizeDES, kCCContextSize3DES, kCCContextSizeCAST, kCCContextSizeRC4);
    return 0;
}
