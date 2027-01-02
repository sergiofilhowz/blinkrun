package kova;

import android.app.WindowConfiguration;
import android.content.res.Configuration;
import android.graphics.Rect;
import android.os.LocaleList;
import android.os.RemoteException;
import android.view.*;
import android.window.ClientWindowFrames;
import java.lang.ref.WeakReference;
import java.lang.reflect.Field;
import java.util.*;

/** One display and its windows. A window gets its frame at once and holds nothing: pictures are drawn when somebody asks. */
final class Screen {
    static final int WIDTH, HEIGHT, DPI;
    static { // KOVA_SCREEN=1080x2400@420, or 2076x2152@390 for an open foldable
        String s = System.getenv("KOVA_SCREEN"); String[] n = (s == null ? "1080x2400@420" : s).split("[x@]"); WIDTH = Integer.parseInt(n[0]); HEIGHT = Integer.parseInt(n[1]); DPI = Integer.parseInt(n[2]);
    }
    static int width = WIDTH, height = HEIGHT, dpi = DPI;
    private static final LocaleList LOCALES = LocaleList.forLanguageTags(System.getenv("KOVA_LOCALE") == null ? "en-US" : System.getenv("KOVA_LOCALE"));      // pt-BR, or a list: pt-BR,en-US

    static int seq = 1;

    static Rect bounds() { return new Rect(0, 0, width, height); }

    static Configuration configuration() {
        Configuration c = new Configuration(); c.setToDefaults(); c.fontScale = font; c.densityDpi = dpi; c.setLocales(LOCALES);
        c.screenWidthDp = width * 160 / dpi; c.screenHeightDp = height * 160 / dpi; c.smallestScreenWidthDp = Math.min(c.screenWidthDp, c.screenHeightDp);
        c.orientation = width > height ? Configuration.ORIENTATION_LANDSCAPE : Configuration.ORIENTATION_PORTRAIT;
        c.screenLayout = Configuration.SCREENLAYOUT_LONG_YES | Configuration.SCREENLAYOUT_LAYOUTDIR_LTR | Configuration.SCREENLAYOUT_ROUND_NO
            | (c.smallestScreenWidthDp >= 600 ? Configuration.SCREENLAYOUT_SIZE_LARGE : Configuration.SCREENLAYOUT_SIZE_NORMAL);
        c.setLayoutDirection(LOCALES.get(0));
        c.touchscreen = Configuration.TOUCHSCREEN_FINGER; c.keyboard = Configuration.KEYBOARD_QWERTY; c.keyboardHidden = Configuration.KEYBOARDHIDDEN_NO; c.hardKeyboardHidden = Configuration.HARDKEYBOARDHIDDEN_NO;      // an emulator's
        c.navigation = Configuration.NAVIGATION_DPAD; c.navigationHidden = Configuration.NAVIGATIONHIDDEN_NO; c.uiMode = Configuration.UI_MODE_TYPE_NORMAL | Configuration.UI_MODE_NIGHT_NO;
        c.colorMode = Configuration.COLOR_MODE_WIDE_COLOR_GAMUT_NO | Configuration.COLOR_MODE_HDR_NO; c.seq = seq; c.fontWeightAdjustment = 0; c.mcc = 310; c.mnc = 260;
        c.windowConfiguration.setBounds(bounds()); c.windowConfiguration.setAppBounds(bounds()); c.windowConfiguration.setMaxBounds(bounds());
        c.windowConfiguration.setWindowingMode(WindowConfiguration.WINDOWING_MODE_FULLSCREEN); c.windowConfiguration.setActivityType(WindowConfiguration.ACTIVITY_TYPE_STANDARD);
        c.windowConfiguration.setRotation(0); c.windowConfiguration.setDisplayRotation(0);
        return c;
    }

    static DisplayInfo info() {
        DisplayInfo d = new DisplayInfo(); d.displayId = 0; d.name = "Built-in Screen"; d.uniqueId = "local:0"; d.type = Display.TYPE_INTERNAL; d.state = d.committedState = Display.STATE_ON;
        d.logicalWidth = d.appWidth = width; d.logicalHeight = d.appHeight = height; d.logicalDensityDpi = dpi; d.physicalXDpi = d.physicalYDpi = dpi;
        d.smallestNominalAppWidth = d.smallestNominalAppHeight = Math.min(width, height); d.largestNominalAppWidth = d.largestNominalAppHeight = Math.max(width, height);
        d.modeId = d.defaultModeId = 1; d.supportedModes = d.appsSupportedModes = new Display.Mode[] {new Display.Mode(1, width, height, 60f)}; d.renderFrameRate = 60f; d.supportedRefreshRates = new float[] {60f};
        d.presentationDeadlineNanos = Natives.FRAME; d.appVsyncOffsetNanos = 1_000_000; d.flags = Display.FLAG_SECURE | Display.FLAG_SUPPORTS_PROTECTED_BUFFERS | Display.FLAG_ROUND & 0;
        d.brightnessMinimum = 0f; d.brightnessMaximum = 1f; d.brightnessDefault = 0.5f; d.supportedColorModes = new int[] {0};
        return d;
    }

    // Windows, by the binder of their IWindow
    static final class Window { IWindow client; WindowManager.LayoutParams at; boolean shown; int w = -1, h = -1, wants = WindowInsets.Type.defaultVisible(); InputChannel[] pair; InsetsSourceControl[] controls; Rect last; }
    static final Map<Object, Window> windows = new LinkedHashMap<>();

    private static final WindowLayout layout = new WindowLayout();
    /** Where a window goes: the framework's own sum, with the bars and the keyboard as they are now. */
    static synchronized void frames(Window w, ClientWindowFrames f) {
        Window parent = null; if (w.at.type >= WindowManager.LayoutParams.FIRST_SUB_WINDOW && w.at.type <= WindowManager.LayoutParams.LAST_SUB_WINDOW) synchronized (windows) { parent = windows.get(w.at.token); }
        f.attachedFrame = parent == null || parent.last == null ? null : new Rect(parent.last);
        layout.computeFrames(w.at, Edges.state(), Edges.clear(), bounds(), WindowConfiguration.WINDOWING_MODE_FULLSCREEN, w.w, w.h, w.wants, 1f, f);
        f.compatScale = 1f;
    }

    static ViewRootImpl root(IWindow client) {
        try { Field f = client.getClass().getDeclaredField("mViewAncestor"); f.setAccessible(true); return (ViewRootImpl) ((WeakReference<?>) f.get(client)).get(); }
        catch (ReflectiveOperationException e) { return null; }
    }

    private static final Field SCHEDULED; static { try { SCHEDULED = ViewRootImpl.class.getDeclaredField("mTraversalScheduled"); SCHEDULED.setAccessible(true); } catch (NoSuchFieldException e) { throw new Error(e); } }
    /** Whether a window waits for its turn to be drawn. */
    static boolean drawing() { for (Window w : shown()) { ViewRootImpl r = root(w.client); try { if (r != null && SCHEDULED.getBoolean(r)) return true; } catch (IllegalAccessException e) { throw new RuntimeException(e); } } return false; }
    static List<Window> shown() { List<Window> l = new ArrayList<>(); synchronized (windows) { for (Window w : windows.values()) if (w.shown) l.add(w); } return l; }
    static Rect frame(ViewRootImpl r) { try { Field f = ViewRootImpl.class.getDeclaredField("mWinFrame"); f.setAccessible(true); return new Rect((Rect) f.get(r)); } catch (ReflectiveOperationException e) { throw new Error(e); } }
    /** The window a finger at x, y touches: the top one there, or a modal one above it. */
    static ViewRootImpl under(float x, float y) {
        List<Window> l = shown();
        for (int i = l.size() - 1; i >= 0; i--) {
            Window w = l.get(i); ViewRootImpl r = root(w.client); if (r == null || (w.at.flags & WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE) != 0) continue;
            if (frame(r).contains((int) x, (int) y) || (w.at.flags & (WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL | WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE)) == 0) return r;
        }
        return null;
    }

    static float font = System.getenv("KOVA_FONT") == null ? 1 : Float.parseFloat(System.getenv("KOVA_FONT"));
    static void resize(int w, int h, int d) { change(() -> { width = w; height = h; dpi = d; }); }
    static void font(String scale) { change(() -> font = scale == null || scale.isEmpty() ? 1 : Float.parseFloat(scale)); }
    private static void change(Runnable how) {
        android.content.res.Configuration old = configuration(); how.run(); if (old.diff(configuration()) == 0) return; seq++;
        try { Activities.configure(old); } catch (RemoteException e) { throw new Error(e); }
        Automation.onMain(() -> { for (Window x : shown()) { ViewRootImpl r = root(x.client); if (r == null) continue; Field f = ViewRootImpl.class.getDeclaredField("mForceNextWindowRelayout"); f.setAccessible(true); f.set(r, true); r.requestLayout(); } });
    }

    static void focus() { // the last window that takes the focus has it
        ViewRootImpl best = null; List<ViewRootImpl> rest = new ArrayList<>();
        synchronized (windows) {
            for (Window w : windows.values()) {
                ViewRootImpl r = root(w.client); if (r == null) continue;
                rest.add(r);
                if (w.shown && (w.at.flags & WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE) == 0) best = r;
            }
        }
        if (Activities.away()) best = null;
        for (ViewRootImpl r : rest) if (r != best && r == focused) r.windowFocusChanged(false);
        if (best != null && best != focused) best.windowFocusChanged(true);
        focused = best; Window now = null; if (best != null) for (Window w : shown()) if (root(w.client) == best) now = w;
        Edges.focused(now); Automation.windowsChanged();
    }
    static ViewRootImpl focused;

    static Fake session() {
        Fake.Answer add = a -> {
            Window w = new Window(); w.client = (IWindow) a[0]; w.at = new WindowManager.LayoutParams(); w.at.copyFrom((WindowManager.LayoutParams) a[1]);
            for (Object x : a) if (x instanceof InputChannel) { w.pair = InputChannel.openInputChannelPair("kova"); w.pair[1].copyTo((InputChannel) x); }
            w.wants = (Integer) a[a.length == 11 ? 5 : 4];
            synchronized (windows) { windows.put(w.client.asBinder(), w); }
            for (Object x : a) if (x instanceof float[]) ((float[]) x)[0] = 1f; else if (x instanceof InsetsState) ((InsetsState) x).set(Edges.state(), true);
            if (w.at.type >= WindowManager.LayoutParams.FIRST_SUB_WINDOW && w.at.type <= WindowManager.LayoutParams.LAST_SUB_WINDOW) { Window p; synchronized (windows) { p = windows.get(w.at.token); } for (Object x : a) if (x instanceof Rect && p != null && p.last != null) ((Rect) x).set(p.last); }
            return WindowManagerGlobal.ADD_FLAG_APP_VISIBLE | (touch ? WindowManagerGlobal.ADD_FLAG_IN_TOUCH_MODE : 0);
        };
        Fake.Answer relayout = a -> {
            Window w; synchronized (windows) { w = windows.get(((IWindow) a[0]).asBinder()); }
            if (w == null) return 0;
            if (a[1] != null) w.at.copyFrom((WindowManager.LayoutParams) a[1]);
            w.w = (Integer) a[2]; w.h = (Integer) a[3]; boolean visible = (Integer) a[4] == 0, first = visible && !w.shown; w.shown = visible;
            for (Object x : a) if (x instanceof WindowRelayoutResult) {
                WindowRelayoutResult r = (WindowRelayoutResult) x; frames(w, r.frames); if (w.last == null || !w.last.equals(r.frames.frame)) Automation.windowsChanged(); w.last = new Rect(r.frames.frame); r.insetsState.set(Edges.state(), true); r.activeControls.setTo(Edges.controls(w), true);
                r.mergedConfiguration.setConfiguration(configuration(), new Configuration());
                if (visible) r.surfaceControl.copyFrom(surface(), "kova");
            }
            if (first || !visible) android.os.Handler.createAsync(android.os.Looper.getMainLooper()).post(Screen::focus);
            return first ? WindowManagerGlobal.RELAYOUT_RES_FIRST_TIME : 0;
        };
        return new Fake(IWindowSession.class).on("addToDisplay", add).on("addToDisplayAsUser", add).on("addToDisplayWithoutInputChannel", add)
            .on("relayout", relayout)
            .on("remove", a -> { synchronized (windows) { windows.remove(a[0]); } android.os.Handler.createAsync(android.os.Looper.getMainLooper()).post(Screen::focus); return null; })
            .on("updateRequestedVisibleTypes", a -> { Window w; synchronized (windows) { w = windows.get(((IWindow) a[0]).asBinder()); } if (w != null) Edges.wants(w, (Integer) a[1]); return null; })
            .on("cancelDraw", a -> false)
            .on("performDrag", Clips::start).on("reportDropResult", a -> { Clips.answered((Boolean) a[1]); return null; }).on("cancelDragAndDrop", a -> { Clips.cancel(a[0]); return null; });
    }

    static SurfaceControl surface() { return new SurfaceControl.Builder().setName("kova").setCallsite("kova").build(); }
    static final Fake session = session();

    static boolean touch = true;
    static void touch(boolean on) {
        touch = on; List<Window> l = shown();
        android.os.Handler.createAsync(android.os.Looper.getMainLooper()).post(() -> { try { for (Window w : l) { ViewRootImpl r = root(w.client); if (r != null) r.touchModeChanged(on); } } catch (Throwable e) { throw new RuntimeException(e); } });
    }

    static float scale() { return Float.parseFloat(Device.values.getOrDefault("animator_duration_scale", "1")); }

    static Fake manager() {
        return new Fake(IWindowManager.class).on("openSession", a -> session.proxy)
            .on("getAnimationScale", a -> scale()).on("getAnimationScales", a -> new float[] {scale(), scale(), scale()}).on("getCurrentAnimatorScale", a -> scale())
            .on("isInTouchMode", a -> touch).on("setInTouchMode", a -> { touch((Boolean) a[0]); return null; }).on("setInTouchModeOnAllDisplays", a -> { touch((Boolean) a[0]); return null; }).on("getInitialDisplayDensity", a -> dpi).on("getBaseDisplayDensity", a -> dpi)
            .on("getWindowingMode", a -> WindowConfiguration.WINDOWING_MODE_FULLSCREEN)
            .on("attachWindowContextToDisplayArea", a -> new android.window.WindowContextInfo(configuration(), 0))
            .on("attachWindowContextToDisplayContent", a -> new android.window.WindowContextInfo(configuration(), 0));
    }
}
