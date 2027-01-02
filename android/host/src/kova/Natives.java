package kova;

import android.graphics.HardwareRenderer;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.view.DisplayEventReceiver;
import java.lang.ref.WeakReference;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.lang.reflect.Modifier;
import java.util.ArrayList;

/** Stands in for the screen: surfaces that hold nothing, a renderer that is asked for no picture, and a vsync of our own. */
final class Natives {
    static final int ZERO = 0, ONE = 1, HANDLE = 2, FINALIZER = 3, DISPLAY = 4, VSYNC = 5, LATEST = 6, ROOT = 7, SURFACE = 8, LISTENER = 9, PICTURE = 10, USAGE = 11, WORK = 12, DRAW = 13, COPY = 14, TRANSACTION = 15, PAGE = 16, LAYER = 17;
    static native void bind(Class<?> target, String name, String signature, int kind);

    static final long FRAME = 16_666_667L;

    private static final Method DISPATCH;
    static {
        try { DISPATCH = DisplayEventReceiver.class.getDeclaredMethod("dispatchVsync", long.class, long.class, int.class); DISPATCH.setAccessible(true); }
        catch (NoSuchMethodException e) { throw new Error(e); }
    }

    static void install() throws Exception {
        System.load("/data/kova/libkovanatives.so");
        // These load a library of their own as they start, which would put its methods in the place of ours: first that, then ours
        Class.forName("android.media.audiofx.AudioEffect"); Class.forName("android.media.audiofx.Visualizer"); Class.forName("android.media.MediaCodecList"); Class.forName("android.media.MediaCodec");
        for (String c : new String[] {"android.view.SurfaceControl", "android.view.SurfaceSession", "android.graphics.BLASTBufferQueue",
                "android.view.Surface", "android.graphics.HardwareRenderer", "android.graphics.TextureLayer", "android.view.DisplayEventReceiver",
                "android.window.ScreenCapture", "android.hardware.HardwareBuffer", "android.media.MediaCodecList", "android.media.AudioSystem", "android.media.AudioPortEventHandler", "android.media.AudioRecord", "android.media.AudioTrack", "android.media.audiofx.AudioEffect", "android.media.audiofx.Visualizer", "android.hardware.SystemSensorManager", "android.hardware.SystemSensorManager$BaseEventQueue"}) all(Class.forName(c, false, Natives.class.getClassLoader()));
        ours(android.media.AudioRecord.class, Sound.Record.class); ours(android.media.AudioTrack.class, Sound.Track.class); ours(android.media.AudioSystem.class, Sound.System_.class); ours(android.media.audiofx.AudioEffect.class, Sound.Effect.class); ours(android.media.audiofx.Visualizer.class, Sound.Look.class);
        streams(Sound.class);
        ours(android.media.MediaCodecList.class, Codecs.All.class); ours(android.media.MediaCodec.class, Codecs.One.class);
        ours(android.graphics.animation.RenderNodeAnimator.class, Render.Animator.class);
        bind(android.graphics.Bitmap.class, "nativeWrapHardwareBufferBitmap", "(Landroid/hardware/HardwareBuffer;J)Landroid/graphics/Bitmap;", PICTURE);
        for (Method m : android.graphics.ImageDecoder.class.getDeclaredMethods()) if (m.getName().equals("nDecodeBitmap")) decoder(android.graphics.ImageDecoder.class, signature(m));
        // A bitmap "in the GPU" is an ordinary one here
        Field kind = android.graphics.Bitmap.Config.class.getDeclaredField("nativeInt"); kind.setAccessible(true); kind.setInt(android.graphics.Bitmap.Config.HARDWARE, 5);
        bind(android.graphics.RecordingCanvas.class, "nDrawWebViewFunctor", "(JI)V", PAGE); bind(android.graphics.RecordingCanvas.class, "nDrawTextureLayer", "(JJ)V", ZERO);
        bind(Natives.class, "nothing", "()J", FINALIZER);
        for (String c : new String[] {"android.view.SurfaceControl", "android.view.SurfaceControl$Transaction", "android.view.DisplayEventReceiver", "android.graphics.HardwareRenderer", "android.window.ScreenCapture$ScreenCaptureListener"}) disarm(Class.forName(c));
    }

    private static native long nothing();
    /** How many milliseconds the device's clock has jumped. */
    static native long ahead();
    private static native void decoder(Class<?> target, String signature);
    static native Object keys(String file, int id);
    /** By the machine's clock, not the device's. */
    static native void realSleep(long ms);
    /** Back once every other thread sleeps, or after [ms] of the machine's. */
    static native void othersFirst(long ms);
    /** A test hands the app's thread some work and waits for it: once done, the test goes on first, up to where it waits again. Which of the two was faster
        no longer decides what a test sees that sets something up right after it. */
    static void testsFirst() throws ClassNotFoundException {
        Class<?> handed = Class.forName("android.app.Instrumentation$SyncRunnable");
        Looper.setObserver(new Looper.Observer() {
            @Override public Object messageDispatchStarting() { return null; }
            @Override public void messageDispatched(Object token, android.os.Message m) { if (handed.isInstance(m.getCallback())) othersFirst(20); }
            @Override public void dispatchingThrewException(Object token, android.os.Message m, Exception e) { }
        });
    }
    static native boolean stopped();
    /** [to] hears of the sound of native code. */
    static native void streams(Class<?> to);
    /** The pages of web views that are in the frame, [w] by [h]. */
    private static native void drawPages(int w, int h);

    /** The system starts some of these classes before us: what they would free are numbers here, not objects. */
    private static void disarm(Class<?> c) throws Exception {
        Field free = libcore.util.NativeAllocationRegistry.class.getDeclaredField("freeFunction"); free.setAccessible(true);
        for (Field f : c.getDeclaredFields())
            if (f.getType() == libcore.util.NativeAllocationRegistry.class && Modifier.isStatic(f.getModifiers())) { f.setAccessible(true); free.setLong(f.get(null), nothing()); }
    }

    private static void all(Class<?> c) {
        for (Method m : c.getDeclaredMethods()) if (Modifier.isNative(m.getModifiers())) bind(c, m.getName(), signature(m), kind(c, m));
    }

    private static native void replace(Class<?> target, String name, String signature, Class<?> with, String theirs);
    /** Each static method of [with] is what the native one of its name does from now on. */
    private static void ours(Class<?> target, Class<?> with) {
        for (Method m : with.getDeclaredMethods()) {
            boolean found = false;
            for (Method n : target.getDeclaredMethods()) if (Modifier.isNative(n.getModifiers()) && n.getName().equals(m.getName()) && n.getParameterCount() == m.getParameterCount() - 1) { replace(target, n.getName(), signature(n), with, signature(m)); found = true; }
            if (!found && Modifier.isStatic(m.getModifiers()) && !Modifier.isPrivate(m.getModifiers()) && !m.isSynthetic()) System.err.println("kova: " + target.getSimpleName() + " has no native " + m.getName());
        }
    }

    /** From now on [target] does what [with] does, another method of the system's with the same arguments. */
    static native void as(Method target, Method with);

    private static int kind(Class<?> c, Method m) {
        String n = m.getName();
        if (c == DisplayEventReceiver.class) {
            if (n.equals("nativeInit")) return DISPLAY;
            if (n.equals("nativeScheduleVsync")) return VSYNC;
            if (n.equals("nativeGetLatestVsyncEventData")) return LATEST;
        }
        if (n.equals("nCreateRootRenderNode")) return ROOT;
        if (n.equals("nativeCreateScreenCaptureListener")) return LISTENER;
        if (n.equals("nSetFrameCallback") || n.equals("nSetFrameCommitCallback") || n.equals("nSetFrameCompleteCallback")) return WORK;
        if (n.equals("nCreateTextureLayer")) return LAYER;
        if (n.equals("nSyncAndDrawFrame")) return DRAW;
        if (n.equals("nCopySurfaceInto")) return COPY;
        if (m.getReturnType() == android.view.SurfaceControl.Transaction.class) return TRANSACTION;
        if (n.equals("nGetUsage")) return USAGE;
        if (n.equals("nGetNativeFinalizer")) return FINALIZER;
        if (n.equals("nativeGetSurface")) return SURFACE;
        if (n.endsWith("Finalizer")) return FINALIZER;
        if (n.equals("nativeIsValid")) return ONE;
        if (m.getReturnType() == long.class && (n.contains("reate") || n.contains("Copy") || n.contains("ReadFromParcel") || n.contains("GetFrom"))) return HANDLE;
        return ZERO;
    }

    static String signature(Method m) {
        StringBuilder s = new StringBuilder("(");
        for (Class<?> p : m.getParameterTypes()) s.append(p.descriptorString());
        return s.append(')').append(m.getReturnType().descriptorString()).toString();
    }

    // One entry for each receiver: who wants the next frame, on which thread.
    private static final class Screen {
        WeakReference<?> receiver, data; Handler handler; boolean asked; int frame; long here;
    }
    private static final ArrayList<Screen> screens = new ArrayList<>();
    static volatile long frames;

    static long displayInit(WeakReference<?> receiver, WeakReference<?> data) {
        Screen s = new Screen(); s.receiver = receiver; s.data = data; s.handler = Handler.createAsync(Looper.myLooper());
        fill(s, SystemClock.uptimeNanos());
        synchronized (screens) { screens.add(s); return screens.size(); }
    }

    private static void fill(Screen s, long now) {
        DisplayEventReceiver.VsyncEventData d = (DisplayEventReceiver.VsyncEventData) s.data.get();
        if (d == null) return;
        d.frameInterval = FRAME; d.preferredFrameTimelineIndex = 0; d.frameTimelinesLength = 1;
        d.frameTimelines[0].vsyncId = s.frame; d.frameTimelines[0].expectedPresentationTime = now + 2 * FRAME; d.frameTimelines[0].deadline = now + FRAME;
    }

    private static final java.lang.reflect.Field RUNNING;
    static { try { RUNNING = android.view.Choreographer.class.getDeclaredField("mCallbacksRunning"); RUNNING.setAccessible(true); } catch (NoSuchFieldException e) { throw new Error(e); } }
    private static boolean inFrame() { try { return RUNNING.getBoolean(android.view.Choreographer.getInstance()); } catch (IllegalAccessException e) { return false; } }

    /** The app's thread is always a beat late, as on the emulator, where a frame outlasts its own: a frame runs at the end of its beat, and the beat that comes
        then is for the next one, whoever asks for it meanwhile. So what the app posts within a frame comes after the next one, always, and not only when this
        machine is slow. Only what draws takes that long, which matters to a web view: it asks for frames without end, and one after a frame that drew nothing is there on its beat, the app
        being idle until then. Without a web view it stays as said: a test that turns in a circle until the next frame would do so for an eighth of the machine's pace. */
    static void scheduleVsync(long id) {
        Screen s; synchronized (screens) { s = screens.get((int) id - 1); if (s.asked) return; s.asked = true; }
        // The next beat, and its own time: a thread that was busy then finds the frame ahead of what it posted since, as Choreographer orders them
        long now = SystemClock.uptimeNanos(); boolean app = s.handler.getLooper() == Looper.getMainLooper();
        boolean next = app && s.here > 0 && (now - s.here < FRAME || inFrame()), light = next && Web.loaded && !drew && !kova.Screen.drawing(), here = next && !light;
        long at = here ? s.here : (now / FRAME + 1) * FRAME;
        s.handler.postAtTime(() -> {
            if (light) s.here = at;
            else if (app) {
                long start = SystemClock.uptimeNanos(), end = at + FRAME, left = (end + 999_999) / 1_000_000 * 1_000_000 - start;
                s.here = Math.max(end, start / FRAME * FRAME);
                if (left > 0) try { java.lang.Thread.sleep(left / 1_000_000, (int) (left % 1_000_000)); } catch (InterruptedException e) { java.lang.Thread.currentThread().interrupt(); }
            }
            synchronized (screens) { s.asked = false; } if (app) drew = false;
            DisplayEventReceiver r = (DisplayEventReceiver) s.receiver.get();
            if (r == null) return;
            s.frame++; frames++;
            fill(s, at);
            try { DISPATCH.invoke(r, at, 0L, s.frame); }
            catch (java.lang.reflect.InvocationTargetException e) { if (e.getCause() instanceof RuntimeException) throw (RuntimeException) e.getCause(); if (e.getCause() instanceof Error) throw (Error) e.getCause(); throw new RuntimeException(e.getCause()); }
            catch (IllegalAccessException e) { throw new RuntimeException(e); }
        }, here ? at / 1_000_000 : (at + 999_999) / 1_000_000);
    }

    static long rootNode() throws Exception {
        Method m = android.graphics.RenderNode.class.getDeclaredMethod("nCreate", String.class); m.setAccessible(true); return (Long) m.invoke(null, "root");
    }

    // Who waits for a renderer's next frame. No buffer goes anywhere, and they are told so.
    private static final java.util.Map<Long, ArrayList<Object>> waiting = new java.util.HashMap<>();
    static void frameWork(long renderer, Object callback) { if (callback != null) synchronized (waiting) { waiting.computeIfAbsent(renderer, k -> new ArrayList<>()).add(callback); } }
    private static volatile boolean drew;
    static void drawFrame(long renderer) {
        drew = true; android.graphics.Rect all = kova.Screen.bounds(); drawPages(all.width(), all.height());
        ArrayList<Object> now; synchronized (waiting) { now = waiting.remove(renderer); }
        if (now != null) for (Object o : now) tell(o);
    }
    private static void tell(Object o) {
        if (o instanceof HardwareRenderer.FrameDrawingCallback) { HardwareRenderer.FrameCommitCallback c = ((HardwareRenderer.FrameDrawingCallback) o).onFrameDraw(0, frames); if (c != null) c.onFrameCommit(false); }
        else if (o instanceof HardwareRenderer.FrameCommitCallback) ((HardwareRenderer.FrameCommitCallback) o).onFrameCommit(false);
        else ((HardwareRenderer.FrameCompleteCallback) o).onFrameComplete();
    }

    static void copyWindow(Object from, int l, int t, int r, int b, Object request) { Automation.copy((android.view.Surface) from, l, t, r, b, (HardwareRenderer.CopyRequest) request); }

    static Object transaction() { return new android.view.SurfaceControl.Transaction(); }
    static long listener(Object consumer) { return Automation.listen(consumer); }
    static Object picture() { return Automation.last; }

    private static long surfaces = 0x7000;
    static synchronized Object surface() throws Exception {
        java.lang.reflect.Constructor<?> c = android.view.Surface.class.getDeclaredConstructor(long.class); c.setAccessible(true); return c.newInstance(surfaces += 16);
    }

    static Object latestVsync(long id) {
        Screen s; synchronized (screens) { s = screens.get((int) id - 1); }
        return s.data.get();
    }
}
