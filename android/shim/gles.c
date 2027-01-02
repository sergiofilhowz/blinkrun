// The device's OpenGL ES driver, where the system's libEGL looks for one (/vendor/lib64/egl). There is no GPU: it says yes, keeps nothing and draws nothing.
// It is there for who wants OpenGL to be there and then doesn't need it, as the web view does, whose pages reach a picture drawn by the processor.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef intptr_t N;
#define ONE __attribute__((visibility("default")))
static int ids;

// ---- EGL
enum { SUCCESS = 0x3000, BAD_ALLOC = 0x3003, NONE = 0x3038 };
static __thread int wrong = SUCCESS; static __thread void *context, *surface; static __thread unsigned api = 0x30A0;
static int display, config; typedef struct { int width, height; } Area;

static N nothing(void) { return 0; }
static N yes(void) { return 1; }
static void *getDisplay(void *native) { return &display; }
static int initialize(void *d, int *major, int *minor) { if (major) *major = 1; if (minor) *minor = 5; return 1; }
static const char *queryString(void *d, int name) {
    switch (name) { case 0x3053: return "kova"; case 0x3054: return "1.5"; case 0x308D: return "OpenGL_ES"; }
    return "EGL_KHR_image_base EGL_KHR_gl_texture_2D_image EGL_KHR_fence_sync EGL_KHR_wait_sync EGL_KHR_surfaceless_context EGL_KHR_create_context EGL_ANDROID_image_native_buffer";
}
static int attribute(void *d, void *c, int name, int *value) {
    int v = 0;
    switch (name) {
        case 0x3020: v = 32; break; case 0x3021: case 0x3022: case 0x3023: case 0x3024: v = 8; break;      // the sizes of the buffer and of its four colours
        case 0x3025: v = 24; break; case 0x3026: v = 8; break;                                               // depth, stencil
        case 0x3027: case 0x3034: v = NONE; break; case 0x3028: v = 1; break; case 0x302E: v = 1; break;     // no caveat, not transparent; its number; a visual: RGBA_8888
        case 0x302A: case 0x302C: v = 4096; break; case 0x302B: v = 4096 * 4096; break;
        case 0x3033: v = 5; break; case 0x3040: case 0x3042: v = 0x45; break; case 0x303F: v = 0x308E; break; case 0x303C: v = 1; break;     // a window or a buffer; ES 1, 2 and 3; RGB
    }
    *value = v; return 1;
}
static int configs(void *d, void **out, int room, int *n) { if (out && room > 0) out[0] = &config; *n = 1; return 1; }
static int choose(void *d, const int *want, void **out, int room, int *n) {
    for (; want && *want != NONE; want += 2) if (want[0] == 0x3031 && want[1] > 0) { *n = 0; return 1; }     // no samples
    return configs(d, out, room, n);
}
static void *window(void *d, void *c, void *w, const int *a) {
    static int told; if (!told++) dprintf(2, "kova: OpenGL has no window to draw in: there is no GPU here\n");
    wrong = BAD_ALLOC; return 0;
}
static void *pbuffer(void *d, void *c, const int *a) { Area *s = calloc(1, sizeof *s); for (; a && *a != NONE; a += 2) { if (*a == 0x3057) s->width = a[1]; if (*a == 0x3056) s->height = a[1]; } return s; }
static int destroy(void *d, void *s) { free(s); return 1; }
static int querySurface(void *d, void *s, int name, int *value) { *value = name == 0x3057 ? ((Area *)s)->width : name == 0x3056 ? ((Area *)s)->height : name == 0x3028 ? 1 : 0; return 1; }
static void *create(void *d, void *c, void *share, const int *a) { return calloc(1, 8); }
static int queryContext(void *d, void *c, int name, int *value) { *value = name == 0x3098 ? 3 : name == 0x3097 ? 0x30A0 : 1; return 1; }
static int makeCurrent(void *d, void *draw, void *read, void *c) { context = c; surface = draw; return 1; }
static void *currentContext(void) { return context; }
static void *currentSurface(int which) { return surface; }
static void *currentDisplay(void) { return context ? &display : 0; }
static int error(void) { int e = wrong; wrong = SUCCESS; return e; }
static int bindApi(unsigned a) { api = a; return a == 0x30A0; }
static unsigned queryApi(void) { return api; }
static int signaled(void) { return 0x30F6; }
static int syncAttribute(void *d, void *s, int name, int *value) { *value = name == 0x30F1 ? 0x30F2 : name == 0x30F7 ? 0x30F9 : 0x30F0; return 1; }

// ---- OpenGL ES 3.0
static const char *extensions[] = {"GL_OES_EGL_image", "GL_OES_EGL_image_external", "GL_OES_EGL_sync", "GL_OES_rgb8_rgba8", "GL_OES_packed_depth_stencil", "GL_OES_texture_npot", "GL_OES_vertex_array_object", "GL_EXT_texture_format_BGRA8888"};
#define KNOWN (int)(sizeof extensions / sizeof *extensions)
static const char *glString(unsigned name) {
    static char all[512];
    switch (name) {
        case 0x1F00: return "kova"; case 0x1F01: return "no GPU"; case 0x1F02: return "OpenGL ES 3.0 kova"; case 0x8B8C: return "OpenGL ES GLSL ES 3.00";
        case 0x1F03: if (!all[0]) for (int i = 0; i < KNOWN; i++) { strcat(all, extensions[i]); strcat(all, " "); } return all;
    }
    return 0;
}
static const char *stringAt(unsigned name, unsigned i) { return i < KNOWN ? extensions[i] : 0; }
static int limit(unsigned name) {
    switch (name) {
        case 0x0D33: case 0x84E8: case 0x851C: return 8192; case 0x8073: return 2048; case 0x88FF: return 256;           // the sides of a texture, a render buffer, a cube; a 3D one; layers
        case 0x8869: case 0x8872: case 0x8B4C: case 0x8DFC: return 16; case 0x8B4D: return 32;                            // attributes, texture units, varyings; units of both shaders
        case 0x8DFB: case 0x8DFD: return 1024; case 0x8B4A: case 0x8B49: return 4096; case 0x8B4B: case 0x9122: case 0x9125: return 64;
        case 0x8824: case 0x8CDF: case 0x8D57: return 4; case 0x821B: return 3; case 0x821D: return KNOWN;                // draw buffers, attachments, samples; version 3.0
        case 0x8A2B: case 0x8A2D: return 12; case 0x8A2E: return 24; case 0x8A2F: return 24; case 0x8A30: return 16384; case 0x8A34: return 256; case 0x8A31: case 0x8A33: return 200000;
        case 0x8C8A: case 0x8C80: return 64; case 0x8C8B: return 4; case 0x80E8: case 0x80E9: return 65536; case 0x8D6B: return 65535; case 0x8904: return -8; case 0x8905: return 7; case 0x84FD: return 2;
        case 0x0CF5: case 0x0D05: return 4; case 0x0D50: return 4; case 0x0D52: case 0x0D53: case 0x0D54: case 0x0D55: case 0x0D57: return 8; case 0x0D56: return 24;
        case 0x8B9A: return 0x1401; case 0x8B9B: return 0x1908; case 0x84E0: return 0x84C0; case 0x8DFA: return 1;
    }
    return 0;
}
static int pair(unsigned name) { return name == 0x0D3A || name == 0x846D || name == 0x846E; }      // the largest viewport, points and lines
static void getInteger(unsigned name, int *v) { if (pair(name)) { v[0] = name == 0x0D3A ? 8192 : 1; v[1] = name == 0x0D3A ? 8192 : 64; } else v[0] = limit(name); }
static void getInteger64(unsigned name, int64_t *v) { v[0] = name == 0x9111 ? INT64_MAX : limit(name); }
static void getFloat(unsigned name, float *v) { int i[2]; getInteger(name, i); v[0] = i[0]; if (pair(name)) v[1] = i[1]; }
static void getBoolean(unsigned name, unsigned char *v) { *v = limit(name) != 0; }
static void gen(int n, unsigned *out) { while (n-- > 0) *out++ = __atomic_add_fetch(&ids, 1, __ATOMIC_RELAXED); }
static unsigned made(void) { return __atomic_add_fetch(&ids, 1, __ATOMIC_RELAXED); }
static void status(unsigned of, unsigned name, int *v) { *v = name == 0x8B81 || name == 0x8B82 || name == 0x8B83; }      // compiled, linked, valid; no log, nothing active
static void emptyText(unsigned of, int room, int *length, char *text) { if (length) *length = 0; if (text && room > 0) *text = 0; }
static void precision(unsigned shader, unsigned type, int *range, int *bits) { int whole = type >= 0x8DF3; range[0] = range[1] = whole ? 31 : 127; *bits = whole ? 0 : 23; if (whole) range[1] = 30; }
static unsigned complete(void) { return 0x8CD5; }
static unsigned already(void) { return 0x911A; }
static void syncStatus(void *s, unsigned name, int room, int *length, int *v) { if (length) *length = 1; *v = 0x9119; }
static void queryDone(unsigned q, unsigned name, unsigned *v) { *v = 1; }
static __thread void *mapped;
static void *map(unsigned target, N at, N length, unsigned how) { free(mapped); return mapped = calloc(1, length ? length : 1); }
static unsigned char unmap(unsigned target) { free(mapped); mapped = 0; return 1; }
static void internalFormat(unsigned target, unsigned format, unsigned name, int room, int *v) { if (room > 0) *v = name == 0x9380 ? 1 : 4; }

ONE void *eglGetPlatformDisplay(unsigned platform, void *native, const N *a);
static const struct { const char *name; void *f; } table[] = {
    {"eglGetDisplay", getDisplay}, {"eglGetPlatformDisplay", eglGetPlatformDisplay}, {"eglInitialize", initialize}, {"eglTerminate", yes}, {"eglQueryString", queryString}, {"eglGetConfigs", configs}, {"eglChooseConfig", choose}, {"eglGetConfigAttrib", attribute},
    {"eglCreateWindowSurface", window}, {"eglCreatePlatformWindowSurface", window}, {"eglCreatePixmapSurface", nothing}, {"eglCreatePbufferSurface", pbuffer}, {"eglDestroySurface", destroy}, {"eglQuerySurface", querySurface}, {"eglSurfaceAttrib", yes},
    {"eglCreateContext", create}, {"eglDestroyContext", destroy}, {"eglQueryContext", queryContext}, {"eglMakeCurrent", makeCurrent}, {"eglGetCurrentContext", currentContext}, {"eglGetCurrentSurface", currentSurface}, {"eglGetCurrentDisplay", currentDisplay},
    {"eglGetError", error}, {"eglBindAPI", bindApi}, {"eglQueryAPI", queryApi}, {"eglWaitClient", yes}, {"eglWaitGL", yes}, {"eglWaitNative", yes}, {"eglReleaseThread", yes}, {"eglSwapInterval", yes}, {"eglSwapBuffers", yes},
    {"eglCreateSyncKHR", made}, {"eglCreateSync", made}, {"eglDestroySyncKHR", yes}, {"eglDestroySync", yes}, {"eglClientWaitSyncKHR", signaled}, {"eglClientWaitSync", signaled}, {"eglWaitSyncKHR", yes}, {"eglWaitSync", yes}, {"eglGetSyncAttribKHR", syncAttribute},
    {"eglCreateImageKHR", made}, {"eglCreateImage", made}, {"eglDestroyImageKHR", yes}, {"eglDestroyImage", yes},
    {"glGetString", glString}, {"glGetStringi", stringAt}, {"glGetIntegerv", getInteger}, {"glGetInteger64v", getInteger64}, {"glGetFloatv", getFloat}, {"glGetBooleanv", getBoolean}, {"glCreateShader", made}, {"glCreateProgram", made},
    {"glGetShaderiv", status}, {"glGetProgramiv", status}, {"glGetShaderInfoLog", emptyText}, {"glGetProgramInfoLog", emptyText}, {"glGetShaderPrecisionFormat", precision}, {"glCheckFramebufferStatus", complete}, {"glFenceSync", made}, {"glClientWaitSync", already},
    {"glGetSynciv", syncStatus}, {"glGetQueryObjectuiv", queryDone}, {"glMapBufferRange", map}, {"glUnmapBuffer", unmap}, {"glGetInternalformativ", internalFormat}, {"glIsSync", yes},
};

ONE void *eglGetProcAddress(const char *name) {
    for (size_t i = 0; i < sizeof table / sizeof *table; i++) if (!strcmp(table[i].name, name)) return table[i].f;
    if (!strncmp(name, "glGen", 5) && strncmp(name, "glGenerate", 10)) return gen;
    if (!strncmp(name, "glIs", 4)) return yes;
    return strncmp(name, "gl", 2) ? 0 : nothing;       // the rest of OpenGL has nothing to say
}
// The system's libEGL asks for these by name
ONE void *eglGetDisplay(void *native) { return &display; }
ONE void *eglGetPlatformDisplay(unsigned platform, void *native, const N *a) { return &display; }
