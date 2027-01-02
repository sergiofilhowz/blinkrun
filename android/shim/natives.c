// Native methods of the framework that talk to processes this device doesn't have (SurfaceFlinger, the GPU).
// Java chooses which method gets which stand-in: see Natives.java.
#include <jni.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

long zero(void);
__asm__(".text\n.globl zero\nzero:\n xorl %eax,%eax\n xorps %xmm0,%xmm0\n ret\n");
static long one(void) { return 1; }
static void release(void *p) { (void)p; }
static long finalizer(void) { return (long)&release; }
static _Atomic long next_handle = 0x10000;
static long handle(void) { return atomic_fetch_add(&next_handle, 16); }

static jclass natives;
static jmethodID display_init, schedule_vsync, latest_vsync, root_node, new_surface, new_listener, last_picture, frame_work, frame_draw, copy_window, new_transaction;

static jlong display(JNIEnv *env, jclass c, jobject receiver, jobject data, jobject queue, jint source, jint events, jlong layer) {
    return (*env)->CallStaticLongMethod(env, natives, display_init, receiver, data);
}
static void vsync(JNIEnv *env, jclass c, jlong id) { (*env)->CallStaticVoidMethod(env, natives, schedule_vsync, id); }
static jlong root(JNIEnv *env, jclass c) { return (*env)->CallStaticLongMethod(env, natives, root_node); }
static jobject surface(JNIEnv *env, jclass c, jlong queue, jboolean control) { return (*env)->CallStaticObjectMethod(env, natives, new_surface); }
static jlong listener(JNIEnv *env, jclass c, jobject consumer) { return (*env)->CallStaticLongMethod(env, natives, new_listener, consumer); }
static jobject picture(JNIEnv *env, jclass c, jobject buffer, jlong space) { return (*env)->CallStaticObjectMethod(env, natives, last_picture); }
static void work(JNIEnv *env, jclass c, jlong renderer, jobject callback) { (*env)->CallStaticVoidMethod(env, natives, frame_work, renderer, callback); }
static jint draw(JNIEnv *env, jclass c, jlong renderer, jlongArray info, jint size) { (*env)->CallStaticVoidMethod(env, natives, frame_draw, renderer); return 0; }
static void copy(JNIEnv *env, jclass c, jobject from, jint l, jint t, jint r, jint b, jobject request) { (*env)->CallStaticVoidMethod(env, natives, copy_window, from, l, t, r, b, request); }
static jobject transaction(JNIEnv *env, jclass c, jlong queue, jlong frame) { return (*env)->CallStaticObjectMethod(env, natives, new_transaction); }
static long usage(void) { return 0x103; } // read by the CPU, drawn by the GPU
static jobject latest(JNIEnv *env, jclass c, jlong id) { return (*env)->CallStaticObjectMethod(env, natives, latest_vsync, id); }

// A web view puts itself into a frame, and the frame is drawn (pages.c)
extern void kova_page(int) __attribute__((weak)), kova_pages(int, int) __attribute__((weak));
static void page(JNIEnv *env, jclass c, jlong canvas, jint functor) { if (kova_page) kova_page(functor); }
JNIEXPORT void JNICALL Java_kova_Natives_drawPages(JNIEnv *env, jclass c, jint w, jint h) { if (kova_pages) kova_pages(w, h); }

// What a TextureView shows lies in one of these: the framework counts who holds it, so it is an object of libutils like the real one, and holds no picture
extern void *kova_symbol(const char *library, const char *name);
static jlong layer(JNIEnv *env, jclass c, jlong renderer) {
    void *o = ((void *(*)(size_t))kova_symbol("libc++.so", "_Znwm"))(64); memset(o, 0, 64); ((void (*)(void *))kova_symbol("libutils.so", "_ZN7android7RefBaseC2Ev"))(o); return (jlong)o;
}

// A stream of native code starts, stops or goes (aaudio.c), on any thread
extern int (*kova_sound)(int, int, int, int) __attribute__((weak));
static JavaVM *vm; static jclass sound; static jmethodID stream;
static int sounds(int player, int event, int usage, int content) {
    JNIEnv *env; int ours = (*vm)->GetEnv(vm, (void **)&env, JNI_VERSION_1_6) != JNI_OK; if (ours && (*vm)->AttachCurrentThread(vm, &env, 0) != JNI_OK) return 0;
    int is = (*env)->CallStaticIntMethod(env, sound, stream, player, event, usage, content); if (ours) (*vm)->DetachCurrentThread(vm); return is;
}
JNIEXPORT void JNICALL Java_kova_Natives_streams(JNIEnv *env, jclass c, jclass to) {
    (*env)->GetJavaVM(env, &vm); sound = (*env)->NewGlobalRef(env, to); stream = (*env)->GetStaticMethodID(env, to, "stream", "(IIII)I"); if (&kova_sound) kova_sound = sounds;
}

JNIEXPORT void JNICALL Java_kova_Natives_bind(JNIEnv *env, jclass c, jclass target, jstring name, jstring signature, jint kind) {
    static void *const kinds[] = {(void *)zero, (void *)one, (void *)handle, (void *)finalizer, (void *)display, (void *)vsync, (void *)latest, (void *)root, (void *)surface, (void *)listener, (void *)picture, (void *)usage, (void *)work, (void *)draw, (void *)copy, (void *)transaction, (void *)page, (void *)layer};
    if (!natives) {
        natives = (*env)->NewGlobalRef(env, c);
        display_init = (*env)->GetStaticMethodID(env, c, "displayInit", "(Ljava/lang/ref/WeakReference;Ljava/lang/ref/WeakReference;)J");
        schedule_vsync = (*env)->GetStaticMethodID(env, c, "scheduleVsync", "(J)V");
        root_node = (*env)->GetStaticMethodID(env, c, "rootNode", "()J");
        new_surface = (*env)->GetStaticMethodID(env, c, "surface", "()Ljava/lang/Object;");
        new_listener = (*env)->GetStaticMethodID(env, c, "listener", "(Ljava/lang/Object;)J");
        last_picture = (*env)->GetStaticMethodID(env, c, "picture", "()Ljava/lang/Object;");
        frame_work = (*env)->GetStaticMethodID(env, c, "frameWork", "(JLjava/lang/Object;)V");
        frame_draw = (*env)->GetStaticMethodID(env, c, "drawFrame", "(J)V");
        copy_window = (*env)->GetStaticMethodID(env, c, "copyWindow", "(Ljava/lang/Object;IIIILjava/lang/Object;)V");
        new_transaction = (*env)->GetStaticMethodID(env, c, "transaction", "()Ljava/lang/Object;");
        latest_vsync = (*env)->GetStaticMethodID(env, c, "latestVsync", "(J)Ljava/lang/Object;");
    }
    JNINativeMethod m = {(*env)->GetStringUTFChars(env, name, 0), (*env)->GetStringUTFChars(env, signature, 0), kinds[kind]};
    (*env)->RegisterNatives(env, target, &m, 1);
    (*env)->ReleaseStringUTFChars(env, name, m.name);
    (*env)->ReleaseStringUTFChars(env, signature, m.signature);
}

// A method of ours in Java in the place of a native one: static, it gets the object (or the class) first and then what the other
// gets. Whole numbers and objects come in the integer registers and then on the stack, one word each; floats, eight at most, apart.
#define HOOKS 128
static struct { jclass c; jmethodID m; char ret, args[24]; } hooks[HOOKS]; static int hooked;
static long hook(int i, JNIEnv *e, jobject self, const long *a, const double *f) {
    jvalue v[25]; int n = 1; v[0].l = self;
    for (const char *p = hooks[i].args; *p; p++, n++) if (*p == 'F') { v[n].j = 0; memcpy(&v[n].f, f++, 4); } else if (*p == 'D') v[n].d = *f++; else v[n].j = *a++;
    jclass c = hooks[i].c; jmethodID m = hooks[i].m;
    switch (hooks[i].ret) {
        case 'V': (*e)->CallStaticVoidMethodA(e, c, m, v); return 0;
        case 'Z': return (*e)->CallStaticBooleanMethodA(e, c, m, v);
        case 'J': return (*e)->CallStaticLongMethodA(e, c, m, v);
        case 'L': return (long)(*e)->CallStaticObjectMethodA(e, c, m, v);
        default: return (*e)->CallStaticIntMethodA(e, c, m, v);
    }
}
#define H(i) static long hook##i(JNIEnv *e, jobject s, long a, long b, long c, long d, long f, long g, long h, long j, long k, long l, long m, long n, long o, long p, long q, long r, double x, double y) { long w[] = {a, b, c, d, f, g, h, j, k, l, m, n, o, p, q, r}; double z[] = {x, y}; return hook(i, e, s, w, z); }
#define H8(i) H(i##0) H(i##1) H(i##2) H(i##3) H(i##4) H(i##5) H(i##6) H(i##7)
#define P8(i) hook##i##0, hook##i##1, hook##i##2, hook##i##3, hook##i##4, hook##i##5, hook##i##6, hook##i##7
H8(1) H8(2) H8(3) H8(4) H8(5) H8(6) H8(7) H8(8) H8(9)
static void *const entries[] = {P8(1), P8(2), P8(3), P8(4), P8(5), P8(6), P8(7), P8(8), P8(9)};     // hook10 to hook97, eight in each ten
JNIEXPORT void JNICALL Java_kova_Natives_replace(JNIEnv *env, jclass c, jclass target, jstring name, jstring signature, jclass with, jstring theirs) {
    int k = hooked++; if (k >= (int)(sizeof entries / sizeof *entries)) { dprintf(2, "kova: no room for one more method\n"); return; }
    int i = (k / 8 + 1) * 10 + k % 8; const char *n = (*env)->GetStringUTFChars(env, name, 0), *s = (*env)->GetStringUTFChars(env, signature, 0), *t = (*env)->GetStringUTFChars(env, theirs, 0);
    hooks[i].c = (*env)->NewGlobalRef(env, with); hooks[i].m = (*env)->GetStaticMethodID(env, with, n, t); if (!hooks[i].m) return;
    int a = 0; const char *p = s + 1; for (; *p != ')'; p++) { char x = *p; while (*p == '[') p++; if (*p == 'L') while (*p != ';') p++; hooks[i].args[a++] = x == '[' ? 'L' : x; }
    hooks[i].ret = p[1] == '[' ? 'L' : p[1];
    JNINativeMethod m = {n, s, entries[k]}; (*env)->RegisterNatives(env, target, &m, 1);
}

// ART's method ends with its code and the way into it. Both methods are of the system, whose code nobody moves
JNIEXPORT void JNICALL Java_kova_Natives_as(JNIEnv *env, jclass c, jobject target, jobject with) {
    void **to = (void **)(*env)->FromReflectedMethod(env, target), **from = (void **)(*env)->FromReflectedMethod(env, with); to[2] = from[2]; to[3] = from[3];
}

extern void kova_clock_report(void) __attribute__((weak));
extern long kova_clock_offset(void) __attribute__((weak));
JNIEXPORT jlong JNICALL Java_kova_Natives_ahead(JNIEnv *env, jclass c) { if (kova_clock_report) kova_clock_report(); return kova_clock_offset ? kova_clock_offset() / 1000000 : 0; }
extern void kova_real_sleep(long) __attribute__((weak));
extern int kova_clock_stopped(void) __attribute__((weak));
JNIEXPORT jboolean JNICALL Java_kova_Natives_stopped(JNIEnv *env, jclass c) { return kova_clock_stopped && kova_clock_stopped(); }
extern void kova_clock_yield(long) __attribute__((weak));
JNIEXPORT void JNICALL Java_kova_Natives_othersFirst(JNIEnv *env, jclass c, jlong ms) { if (kova_clock_yield) kova_clock_yield(ms); }
JNIEXPORT void JNICALL Java_kova_Natives_realSleep(JNIEnv *env, jclass c, jlong ms) { kova_real_sleep(ms); }

extern void *kova_symbol(const char *library, const char *name);
// The keyboard every Android has (device -1). The framework's own code reads the file and wraps it; both are C++, called here by
// what they are underneath: a string is {capacity | 1, size, data}, a result comes back in place, a unique_ptr is a pointer to one.
JNIEXPORT jobject JNICALL Java_kova_Natives_keys(JNIEnv *env, jclass c, jstring path, jint id) {
    void *(*load)(void *, const void *, int) = kova_symbol("libinput.so", "_ZN7android15KeyCharacterMap4loadERKNSt3__112basic_stringIcNS1_11char_traitsIcEENS1_9allocatorIcEEEENS0_6FormatE");
    jobject (*create)(JNIEnv *, jint, void *) = kova_symbol("libandroid_runtime.so", "_ZN7android35android_view_KeyCharacterMap_createEP7_JNIEnviNSt3__110unique_ptrINS_15KeyCharacterMapENS2_14default_deleteIS4_EEEE");
    if (!load || !create) return 0;
    const char *p = (*env)->GetStringUTFChars(env, path, 0); struct { size_t capacity, size; const char *data; } name = {((strlen(p) + 16) & ~15ul) | 1, strlen(p), p};
    void *result[16] = {0}; load(result, &name, 0 /* BASE */); (*env)->ReleaseStringUTFChars(env, path, p);
    if (!result[0]) dprintf(2, "kova: the keyboard's file is not read\n");
    return result[0] ? create(env, id, result) : 0;
}

// ImageDecoder asks for its pictures in graphics memory: they come in the ordinary kind. The method's own code is kept: ART has it
// right after the 16 bytes that say what a method is.
static jobject (*decode)(JNIEnv *, jclass, jlong, jobject, jboolean, jint, jint, jobject, jboolean, jint, jboolean, jboolean, jboolean, jlong, jboolean);
static jobject decode_plain(JNIEnv *e, jclass c, jlong p, jobject d, jboolean post, jint w, jint h, jobject crop, jboolean mutable, jint where, jboolean unpremul, jboolean less, jboolean mask, jlong space, jboolean extended) {
    return decode(e, c, p, d, post, w, h, crop, mutable, 1 /* ALLOCATOR_SOFTWARE */, unpremul, less, mask, space, extended);
}
JNIEXPORT void JNICALL Java_kova_Natives_decoder(JNIEnv *env, jclass c, jclass target, jstring signature) {
    const char *s = (*env)->GetStringUTFChars(env, signature, 0); jmethodID m = (*env)->GetStaticMethodID(env, target, "nDecodeBitmap", s);
    decode = *(void **)((char *)m + 16); JNINativeMethod n = {"nDecodeBitmap", s, (void *)decode_plain}; (*env)->RegisterNatives(env, target, &n, 1);
}
