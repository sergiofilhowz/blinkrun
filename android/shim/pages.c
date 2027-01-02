// The system's render thread, as far as a web view knows it. A page is drawn in two steps: the app's thread puts a frame of it into the window's ("the functor"), and the render
// thread draws that with OpenGL, which gives the page back what it drew with and tells it that it was seen. Without the second step a page soon stands still: it has nothing left
// to draw its next frame with. Here it draws into nothing (gles.c). What these get and call is hwui's private/hwui/WebViewFunctor.h and DrawGlInfo.h of Android 16.
#include <EGL/egl.h>
#include <dlfcn.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define ONE __attribute__((visibility("default")))
struct overlays { int mode; void *control, *merge; };
struct info { int clip[4], width, height; _Bool layer; float transform[16]; void *colors; float ratio; _Bool dither; };
struct calls {
    void (*sync)(int, void *, const _Bool *dark); void (*context_gone)(int, void *), (*gone)(int, void *), (*no_overlays)(int, void *, void *); void (*draw)(int, void *, const struct info *, const struct overlays *); void *vulkan[2];
};

enum { DRAW = 1, RELEASE = 2 };
#define PAGES 256
static struct { int id, asked, drawn; void *data; struct calls calls; } pages[PAGES];        // id: 0 is a free one
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER; static pthread_cond_t changed = PTHREAD_COND_INITIALIZER;
static int ids, work, started, wide = 1, high = 1;

/** A context of OpenGL, without a window. */
static int context(void) {
    void *l = dlopen("libEGL.so", RTLD_NOW); if (!l) return 0;
#define GET(name) __typeof__(name) *p_##name = (__typeof__(name) *)dlsym(l, #name); if (!p_##name) return 0
    GET(eglGetDisplay); GET(eglInitialize); GET(eglChooseConfig); GET(eglCreateContext); GET(eglCreatePbufferSurface); GET(eglMakeCurrent);
    EGLDisplay d = p_eglGetDisplay(EGL_DEFAULT_DISPLAY); EGLConfig c; EGLint n = 0, wants[] = {EGL_SURFACE_TYPE, EGL_PBUFFER_BIT, EGL_RENDERABLE_TYPE, EGL_OPENGL_ES2_BIT, EGL_RED_SIZE, 8, EGL_ALPHA_SIZE, 8, EGL_NONE}, version[] = {EGL_CONTEXT_CLIENT_VERSION, 2, EGL_NONE}, size[] = {EGL_WIDTH, 1, EGL_HEIGHT, 1, EGL_NONE};
    if (!p_eglInitialize(d, 0, 0) || !p_eglChooseConfig(d, wants, &c, 1, &n) || n < 1) return 0;
    EGLContext x = p_eglCreateContext(d, c, EGL_NO_CONTEXT, version); EGLSurface s = p_eglCreatePbufferSurface(d, c, size); return x != EGL_NO_CONTEXT && s != EGL_NO_SURFACE && p_eglMakeCurrent(d, s, s, x);
}

static void *render(void *nothing) {
    (void)nothing; pthread_setname_np(pthread_self(), "RenderThread"); int can = context(); if (!can) fprintf(stderr, "kova: no context of OpenGL: a page in a web view stands still\n");
    pthread_mutex_lock(&lock);
    for (;;) {
        int i = 0; while (i < PAGES && !(pages[i].id && pages[i].asked)) i++;
        if (i == PAGES) { work = 0; pthread_cond_broadcast(&changed); while (!work) pthread_cond_wait(&changed, &lock); continue; }
        int id = pages[i].id, asked = pages[i].asked, drawn = pages[i].drawn, w = wide, h = high; void *data = pages[i].data; struct calls c = pages[i].calls;
        if (asked & RELEASE) pages[i].id = 0; else { pages[i].asked = 0; pages[i].drawn = 1; }
        pthread_mutex_unlock(&lock);
        if (asked & RELEASE) { if (drawn && c.context_gone) c.context_gone(id, data); if (c.gone) c.gone(id, data); }
        else if (can) {
            _Bool dark = 0; struct info to = {{0, 0, w, h}, w, h, 0, {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1}, 0, 1, 0}; struct overlays none = {0, 0, 0};
            if (c.sync) c.sync(id, data, &dark); if (c.draw) c.draw(id, data, &to, &none);
        }
        pthread_mutex_lock(&lock);
    }
    return 0;
}
static void wake(void) { if (!started) { pthread_t t; started = 1; pthread_create(&t, 0, render, 0); pthread_detach(t); } work = 1; pthread_cond_broadcast(&changed); }
static int place(int id) { for (int i = 0; i < PAGES; i++) if (id > 0 && pages[i].id == id) return i; return -1; }

ONE int _ZN7android10uirenderer38WebViewFunctor_queryPlatformRenderModeEv(void) { return 0; }        // OpenGL
ONE int _ZN7android10uirenderer21WebViewFunctor_createEPvRKNS0_23WebViewFunctorCallbacksENS0_10RenderModeE(void *data, const struct calls *calls, int mode) {
    pthread_mutex_lock(&lock); int i = 0, id = -1; while (i < PAGES && pages[i].id) i++;
    if (i < PAGES && mode == 0) { memset(&pages[i], 0, sizeof pages[i]); pages[i].data = data; pages[i].calls = *calls; pages[i].id = id = ++ids; }
    pthread_mutex_unlock(&lock); return id;
}
ONE void _ZN7android10uirenderer22WebViewFunctor_releaseEi(int id) { pthread_mutex_lock(&lock); int i = place(id); if (i >= 0) { pages[i].asked |= RELEASE; wake(); } pthread_mutex_unlock(&lock); }
ONE void _ZN7android10uirenderer37WebViewFunctor_reportRenderingThreadsEiPKim(int id, const int32_t *threads, size_t n) { (void)id; (void)threads; (void)n; }

/** Page [id] is in the frame that the app's thread puts together. */
ONE void kova_page(int id) { pthread_mutex_lock(&lock); int i = place(id); if (i >= 0) pages[i].asked |= DRAW; pthread_mutex_unlock(&lock); }
/** The frame is whole, [w] by [h]: back once its pages are drawn. */
ONE void kova_pages(int w, int h) {
    pthread_mutex_lock(&lock); int any = 0; for (int i = 0; i < PAGES; i++) any |= pages[i].id && pages[i].asked & DRAW;
    if (any) { wide = w > 0 ? w : 1; high = h > 0 ? h : 1; wake(); while (work) pthread_cond_wait(&changed, &lock); }
    pthread_mutex_unlock(&lock);
}

/** How native code says that it plays (aaudio.c): natives.c knows the way to Java. */
ONE int (*kova_sound)(int, int, int, int);
