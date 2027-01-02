package kova;

import android.animation.ValueAnimator;
import android.graphics.Bitmap;
import android.graphics.Canvas;
import android.graphics.RuntimeShader;
import android.graphics.animation.RenderNodeAnimator;
import android.graphics.drawable.Drawable;
import android.graphics.drawable.LayerDrawable;
import android.graphics.drawable.RippleDrawable;
import android.os.SystemClock;
import android.view.View;
import android.view.ViewGroup;
import android.view.animation.PathInterpolator;
import java.lang.reflect.Field;
import java.lang.reflect.Method;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** What the render thread does on a device: animations that go on without the app's thread, and what only its canvas draws. */
final class Render {
    private static Field field(Object o, String name) throws NoSuchFieldException { for (Class<?> c = o.getClass(); c != null; c = c.getSuperclass()) try { Field f = c.getDeclaredField(name); f.setAccessible(true); return f; } catch (NoSuchFieldException e) { } throw new NoSuchFieldException(name); }
    private static Object get(Object o, String name) { try { return field(o, name).get(o); } catch (ReflectiveOperationException e) { throw new RuntimeException(e); } }
    private static void set(Object o, String name, boolean v) { try { field(o, name).setBoolean(o, v); } catch (ReflectiveOperationException e) { throw new RuntimeException(e); } }
    private static Object call(Object o, String method) { try { Method m = o.getClass().getDeclaredMethod(method); m.setAccessible(true); return m.invoke(o); } catch (ReflectiveOperationException e) { throw new RuntimeException(e); } }
    private static void put(Object o, String method, float v) { try { Method m = o.getClass().getDeclaredMethod(method, float.class); m.setAccessible(true); m.invoke(o, v); } catch (ReflectiveOperationException e) { throw new RuntimeException(e); } }

    /** A reveal, a ripple: they end by the clock, and who waits for that is told. */
    static final class Animator {
        private static final class Run { RenderNodeAnimator of; long id, from, ms; }
        private static final Map<Long, Run> all = new HashMap<>(); private static long runs;
        static synchronized void nSetListener(Object self, long animator, RenderNodeAnimator of) { Run r = new Run(); r.of = of; all.put(animator, r); }
        static synchronized void nStart(Object self, long animator) {
            Run r = all.get(animator); if (r == null) return; long id = r.id = ++runs;
            r.from = SystemClock.uptimeMillis() + ((boolean) get(r.of, "mUiThreadHandlesDelay") ? 0 : (long) get(r.of, "mStartDelay"));
            r.ms = (long) (r.of.getDuration() * ValueAnimator.getDurationScale());
            Device.system(r.from + r.ms - SystemClock.uptimeMillis(), () -> end(animator, id));
        }
        static synchronized void nEnd(Object self, long animator) { Run r = all.get(animator); if (r != null) { long id = r.id = ++runs; Device.system(0, () -> end(animator, id)); } }
        /** How far it is, from 0 to 1, before its interpolator. */
        private static synchronized float at(RenderNodeAnimator a) { for (Run r : all.values()) if (r.of == a) return r.id == 0 ? 0 : r.ms == 0 ? 1 : Math.max(0, Math.min(1, (SystemClock.uptimeMillis() - r.from) / (float) r.ms)); return 1; }
        private static void end(long animator, long id) throws Exception {
            RenderNodeAnimator of; synchronized (Animator.class) { Run r = all.get(animator); if (r == null || r.id != id) return; all.remove(animator); of = r.of; }
            Method m = RenderNodeAnimator.class.getDeclaredMethod("callOnFinished", RenderNodeAnimator.class); m.setAccessible(true); m.invoke(null, of);
        }
    }

    /** The CPU's canvas where a device has the GPU's: it takes shaders, and a ripple draws itself on it. */
    private static final class Paper extends Canvas {
        Paper(Bitmap b) { super(b); }
        @Override protected boolean onHwFeatureInSwMode() { return false; }
        // Only the ripple is told so: a View would hand over a display list, which this canvas can't play
        @Override public boolean isHardwareAccelerated() { return dalvik.system.VMStack.getStackClass1() == RippleDrawable.class; }
    }
    static Canvas on(Bitmap b) { return new Paper(b); }

    static void draw(View v, Canvas c) {
        List<RippleDrawable> ripples = new ArrayList<>(); find(v, ripples);
        List<Boolean> were = new ArrayList<>(); for (RippleDrawable r : ripples) { were.add((Boolean) get(r, "mForceSoftware")); set(r, "mForceSoftware", true); for (Object s : (List<?>) get(r, "mRunningAnimations")) asOfNow(s); }
        try { v.draw(c); } finally { for (int i = 0; i < ripples.size(); i++) set(ripples.get(i), "mForceSoftware", were.get(i)); }
    }
    private static void find(View v, List<RippleDrawable> to) {
        find(v.getBackground(), to); find(v.getForeground(), to);
        if (v instanceof ViewGroup) for (int i = 0; i < ((ViewGroup) v).getChildCount(); i++) find(((ViewGroup) v).getChildAt(i), to);
    }
    private static void find(Drawable d, List<RippleDrawable> to) {
        if (d instanceof RippleDrawable) to.add((RippleDrawable) d); else if (d instanceof LayerDrawable) for (int i = 0; i < ((LayerDrawable) d).getNumberOfLayers(); i++) find(((LayerDrawable) d).getDrawable(i), to);
    }

    /** RippleAnimationSession.enterHardware and exitHardware: half way in, the rest once the finger is gone, and sparkles that move 32 steps in 7 s. */
    private static void asOfNow(Object session) {
        Object by = get(session, "mCurrentAnimation"); if (!(by instanceof RenderNodeAnimator)) return;     // on the app's thread: it is as of now
        long in = SystemClock.uptimeMillis() - (long) get(session, "mStartTime"); float on = Animator.at((RenderNodeAnimator) by);
        boolean out = (float) get(by, "mFinalValue") == 1f; float entered = .5f * IN.getInterpolation(out ? Math.min(1, in / 450f) : on);
        Object p = call(session, "getProperties"); RuntimeShader s = (RuntimeShader) call(p, "getShader");
        put(s, "setProgress", out ? entered + (1 - entered) * on : entered); put(s, "setNoisePhase", (float) call(p, "getNoisePhase") + 32 * Math.min(1, in / 7000f));
    }
    private static final PathInterpolator IN = new PathInterpolator(.4f, 0, .2f, 1);
}
