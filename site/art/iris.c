// Draws the iris of the landing page, without a GPU: iris <palette> <size> > iris.ppm. See make.sh.
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
typedef struct { float x, y, z; } V;
static V v(float x, float y, float z) { return (V){x, y, z}; }
static V add(V a, V b) { return v(a.x + b.x, a.y + b.y, a.z + b.z); }
static V mul(V a, float k) { return v(a.x * k, a.y * k, a.z * k); }
static V mix3(V a, V b, float t) { return add(mul(a, 1 - t), mul(b, t)); }
static float mixf(float a, float b, float t) { return a + (b - a) * t; }
static float clampf(float a, float lo, float hi) { return a < lo ? lo : a > hi ? hi : a; }
static float smooth(float a, float b, float x) { float t = clampf((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static float hash(int x, int y, int z) {
    unsigned h = (unsigned)x * 374761393u + (unsigned)y * 668265263u + (unsigned)z * 2147483647u;
    h = (h ^ (h >> 13)) * 1274126177u;
    h ^= h >> 16;
    return (h & 0xffffff) / (float)0xffffff;
}
static float noise(float x, float y, float z) {
    float fx = floorf(x), fy = floorf(y), fz = floorf(z), a = x - fx, b = y - fy, c = z - fz;
    int i = (int)fx, j = (int)fy, k = (int)fz;
    a = a * a * a * (a * (a * 6 - 15) + 10), b = b * b * b * (b * (b * 6 - 15) + 10), c = c * c * c * (c * (c * 6 - 15) + 10);
    float p = mixf(mixf(hash(i, j, k), hash(i + 1, j, k), a), mixf(hash(i, j + 1, k), hash(i + 1, j + 1, k), a), b);
    float q = mixf(mixf(hash(i, j, k + 1), hash(i + 1, j, k + 1), a), mixf(hash(i, j + 1, k + 1), hash(i + 1, j + 1, k + 1), a), b);
    return mixf(p, q, c);
}
static float cloud(float x, float y, float z) {
    float s = 0, a = .5f;
    for (int i = 0; i < 4; i++, a *= .5f) s += a * noise(x, y, z), x = x * 2.03f + 7.1f, y = y * 2.03f + 3.7f, z = z * 2.03f + 5.3f;
    return s / .9375f;
}
// Noise that goes around the circle without a seam, stretched along the radius: a ridge of it is a strand.
static float strand(float a, float r, float around, float along, float z, float k) {
    return powf(1 - fabsf(2 * noise(cosf(a) * around, sinf(a) * around, r * along + z) - 1), k);
}
// The height of the tissue: strands over strands, the bright edge around the pupil's zone, dark gaps between them.
static float height(float x, float y) {
    float r = hypotf(x, y), a = atan2f(y, x), c = cosf(a), s = sinf(a);
    float w = (cloud(c * 3, s * 3, r * 3.2f) - .5f) * .30f + (cloud(c * 9, s * 9, r * 3.4f + 4) - .5f) * .085f;
    float edge = .405f + .06f * (cloud(c * 3.5f, s * 3.5f, 2) - .5f) + .03f * (noise(c * 16, s * 16, 7) - .5f);
    float b = a + w * smooth(.2f, .95f, r);
    float h = .34f * strand(b, r, 13, 1.7f, 1, 2.2f) + .40f * strand(b, r, 27, 2.1f, 9, 3) + .34f * strand(b, r, 55, 2.6f, 21, 3) + .24f * strand(b, r, 110, 3, 33, 2.4f);
    float gap = smooth(.54f, .72f, cloud(cosf(b) * 5.5f, sinf(b) * 5.5f, r * 4.2f + 17)) * smooth(edge, edge + .08f, r) * smooth(.92f, .66f, r);
    h *= 1 - .74f * gap;
    float in = a + w * .22f, fine = .55f * strand(in, r, 40, 1.1f, 50, 2) + .45f * strand(in, r, 95, 1.3f, 61, 2.2f);
    h = mixf(h, fine * .86f, smooth(edge + .025f, edge - .04f, r));
    h += .38f * expf(-powf((r - edge) / .02f, 2)) * (.35f + .9f * noise(c * 13, s * 13, 3));
    float furrow = sinf(r * 58 + 7 * cloud(c * 2.2f, s * 2.2f, 8));
    return h - .10f * smooth(.6f, 1, furrow) * smooth(.58f, .74f, r) * smooth(.97f, .86f, r);
}
typedef struct { const char *name; V deep, mid, light, core, corelight; } Eye;
static const Eye EYES[] = {
    {"glacier", {.004f, .035f, .075f}, {.03f, .30f, .47f}, {.62f, .93f, 1}, {.86f, .36f, .10f}, {1, .80f, .50f}},
    {"moss", {.008f, .05f, .03f}, {.08f, .36f, .17f}, {.80f, 1, .58f}, {.88f, .46f, .10f}, {1, .90f, .55f}},
    {"copper", {.07f, .018f, .004f}, {.52f, .18f, .03f}, {1, .80f, .42f}, {.92f, .26f, .05f}, {1, .84f, .50f}},
    {"violet", {.03f, .012f, .09f}, {.24f, .17f, .62f}, {.84f, .80f, 1}, {.90f, .30f, .30f}, {1, .82f, .74f}},
};
static V shade(const Eye *e, float x, float y) {
    float r = hypotf(x, y), a = atan2f(y, x);
    if (r > 1.0f) return v(0, 0, 0);
    float d = .0014f, h = height(x, y), dx = (height(x + d, y) - h) / d, dy = (height(x, y + d) - h) / d;
    float nx = -dx * .05f, ny = -dy * .05f, n = 1 / sqrtf(nx * nx + ny * ny + 1);
    float light = fmaxf(0, (nx * -.52f + ny * .60f + .61f) * n);
    // Half way between the light and the eye.
    float gloss = powf(fmaxf(0, (nx * -.29f + ny * .335f + .897f) * n), 60);
    float t = clampf(h * 1.12f, 0, 1.35f), c = cosf(a), s = sinf(a);
    V col = mix3(e->deep, e->mid, smooth(.16f, .74f, t));
    col = mix3(col, e->light, .92f * smooth(.62f, 1.34f, t));
    V core = mix3(mul(e->core, .07f), e->core, smooth(.10f, .66f, t));
    core = mix3(core, e->corelight, .85f * smooth(.70f, 1.3f, t));
    col = mix3(col, core, .94f * smooth(.60f, .34f, r + .30f * (cloud(c * 4, s * 4, 12) - .5f)));
    col = mix3(col, mul(e->core, .5f), .6f * smooth(.70f, .78f, cloud(x * 8 + 3, y * 8, 3)) * smooth(.9f, .6f, r));
    col = mul(col, .30f + 1.35f * light);
    col = add(col, mul(mix3(e->light, v(1, 1, 1), .5f), .16f * gloss * smooth(.25f, .8f, t)));
    // Light comes from above on the left and gathers on the other side, as it does behind a cornea.
    col = mul(col, .62f + .95f * smooth(-.9f, 1, x * .60f - y * .80f));
    float rim = r + .05f * (cloud(c * 6, s * 6, 5) - .5f);
    col = mix3(mul(e->mid, .10f), col, smooth(.985f, .80f, rim));
    return mul(col, smooth(1, .975f, r) * smooth(.15f, .27f, r));
}
static unsigned char tone(float c) {
    c = clampf(c * (2.51f * c + .03f) / (c * (2.43f * c + .59f) + .14f), 0, 1);
    return (unsigned char)(powf(c, 1 / 2.1f) * 255 + .5f);
}
int main(int argc, char **argv) {
    const Eye *e = &EYES[0];
    for (int i = 0; i < 4; i++) if (argc > 1 && !strcmp(argv[1], EYES[i].name)) e = &EYES[i];
    int size = argc > 2 ? atoi(argv[2]) : 700;
    unsigned char *out = malloc((size_t)size * size * 3);
#pragma omp parallel for schedule(dynamic, 8)
    for (int j = 0; j < size; j++)
        for (int i = 0; i < size; i++) {
            V sum = v(0, 0, 0);
            for (int k = 0; k < 9; k++) sum = add(sum, shade(e, ((i + (k % 3 + .5f) / 3) / size * 2 - 1) * 1.004f, (1 - (j + (k / 3 + .5f) / 3) / size * 2) * 1.004f));
            unsigned char *p = out + ((size_t)j * size + i) * 3;
            p[0] = tone(sum.x / 9 * 1.22f), p[1] = tone(sum.y / 9 * 1.22f), p[2] = tone(sum.z / 9 * 1.22f);
        }
    printf("P6 %d %d 255\n", size, size);
    fwrite(out, 3, (size_t)size * size, stdout);
}
