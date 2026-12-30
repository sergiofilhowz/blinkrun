package kova;

import android.graphics.Insets;
import android.graphics.Point;
import android.graphics.Rect;
import android.os.IBinder;
import android.util.MergedConfiguration;
import android.view.*;
import android.view.WindowInsets.Type;
import android.view.WindowManager.LayoutParams;
import android.window.ActivityWindowInfo;
import android.window.ClientWindowFrames;
import com.android.internal.inputmethod.*;
import java.util.*;

/**
 * What lies along the screen's edges: the bars and the keyboard. Windows hear of them as the system tells them, as a state and the
 * control of it; what each does with that (padding, the keyboard's slide, a dialog that moves up) is the framework's own code.
 */
final class Edges {
    // As the emulator of the same screen has them: the open Pixel 9 Pro Fold has its camera in the status bar's end, others are plain
    private static final boolean FOLD = Screen.WIDTH == 2076 && Screen.HEIGHT == 2152;
    private static int px(float dp) { return Math.round(dp * Screen.dpi / 160f); }
    private static boolean wide() { return Math.min(Screen.width, Screen.height) * 160 / Screen.dpi >= 600; }
    static int top() { return px(FOLD ? Screen.width == Screen.WIDTH ? 55.8f : 52 : 24); }
    static int foot() { return px(wide() ? 32 : 24); }
    /** The emulator's, measured: 320 dp on the open fold; on a telephone a share of its height. */
    static int keyboard() { return wide() ? px(320) : Math.round(Screen.height * (Screen.height > Screen.width ? 0.3642f : 0.613f)); }
    private static DisplayCutout camera() {
        if (!FOLD || Screen.width != Screen.WIDTH) return DisplayCutout.NO_CUTOUT;
        return new DisplayCutout(Insets.of(0, top(), 0, 0), null, new Rect(Screen.width - top(), 0, Screen.width, top()), null, null);
    }
    /** What no camera takes. */
    static Rect clear() { Rect r = new Rect(); state().getDisplayCutoutSafe(r); return r; }

    private static final int IME = InsetsSource.ID_IME, STATUS = InsetsSource.createId(null, 0, Type.statusBars()), NAV = InsetsSource.createId(null, 0, Type.navigationBars());
    private static final int BARS = Type.statusBars() | Type.navigationBars();
    private static final boolean METHODS = System.getenv("KOVA_METHODS") != null;     // every call from the first focus on, into /data/trace
    private static void trace() {
        try { java.io.FileOutputStream f = new java.io.FileOutputStream("/data/trace/keys.trace"); dalvik.system.VMDebug.startMethodTracing("keys", f.getFD(), 64 << 20, 0, false, 0, true); }
        catch (java.io.IOException e) { throw new RuntimeException(e); }
    }
    static boolean typing;      // the keyboard is up
    static Screen.Window target; private static int seq;

    static Rect keys() { return new Rect(0, Screen.height - keyboard(), Screen.width, Screen.height); }

    static InsetsState state() {
        InsetsState s = new InsetsState(); int w = Screen.width, h = Screen.height, wanted = target == null ? ~0 : target.wants; Rect all = Screen.bounds();
        s.setDisplayFrame(all); s.setSeq(seq); DisplayCutout camera = camera(); s.setDisplayCutout(camera);
        boolean bar = (wanted & Type.statusBars()) != 0, nav = (wanted & Type.navigationBars()) != 0;
        put(s, STATUS, Type.statusBars(), new Rect(0, 0, w, top()), bar, 0);
        put(s, NAV, Type.navigationBars(), new Rect(0, h - foot(), w, h), nav, 0);
        if (!camera.isEmpty()) put(s, 6, Type.displayCutout(), new Rect(0, 0, w, top()), true, 1);
        put(s, 1, Type.mandatorySystemGestures(), new Rect(0, 0, w, top() + px(12)), true, 1);
        put(s, 2, Type.mandatorySystemGestures(), new Rect(0, h - Math.max(foot(), px(32)), w, h), true, 1);
        put(s, 3, Type.systemGestures(), new Rect(0, 0, px(30), h), true, 1);
        put(s, 4, Type.systemGestures(), new Rect(w - px(30), 0, w, h), true, 1);
        put(s, 5, Type.tappableElement(), new Rect(0, 0, w, top()), bar, 1);
        put(s, IME, Type.ime(), keys(), typing, 0);
        return s;
    }
    private static void put(InsetsState s, int id, int type, Rect at, boolean visible, int index) {
        s.addSource(new InsetsSource(index == 0 ? id : InsetsSource.createId(null, id, type), type).setFrame(at).setVisible(visible).updateSideHint(Screen.bounds()));
    }

    /** The window with the focus says which bars are there, and moves the keyboard. */
    static InsetsSourceControl.Array controls(Screen.Window w) {
        InsetsSourceControl.Array a = new InsetsSourceControl.Array(); a.setSeq(seq);
        if (w == target && w != null) {
            if (w.controls == null) w.controls = new InsetsSourceControl[] {control(STATUS, Type.statusBars(), Screen.surface(), 0, Insets.of(0, top(), 0, 0)),
                control(NAV, Type.navigationBars(), Screen.surface(), Screen.height - foot(), Insets.of(0, 0, 0, foot())), null};
            // The keyboard's surface comes once it is up: that is what the window waits for to slide it in.
            if (w.controls[2] == null || (w.controls[2].getLeash() != null) != typing) w.controls[2] = control(IME, Type.ime(), typing ? Screen.surface() : null, Screen.height - keyboard(), Insets.of(0, 0, 0, keyboard()));
            a.set(w.controls, true);
        }
        return a;
    }
    private static InsetsSourceControl control(int id, int type, SurfaceControl surface, int y, Insets hint) { return new InsetsSourceControl(id, type, surface, type != Type.ime() && (target.wants & type) != 0, new Point(0, y), hint); }

    /** Something changed: each window hears it, and gets a new frame where that depends on it. */
    static void tell() {
        seq++;
        for (Screen.Window w : Screen.shown()) {
            w.client.insetsControlChanged(state(), controls(w));
            ClientWindowFrames f = new ClientWindowFrames(); Screen.frames(w, f);
            if (w.last != null && !f.frame.equals(w.last)) { w.last = new Rect(f.frame); ActivityWindowInfo i = new ActivityWindowInfo(); i.set(false, Screen.bounds(), Screen.bounds()); w.client.resized(f, false, new MergedConfiguration(Screen.configuration(), new android.content.res.Configuration()), state(), false, false, 0, -1, false, i); }
        }
    }

    /** The focus went to another window, or to none. */
    static void focused(Screen.Window w) { if (w == target) return; say("focus to " + (w == null ? "nobody" : w.at.getTitle())); if (METHODS && target == null) trace(); if (target != null) target.controls = null; target = w; if (w == null || (w.wants & Type.ime()) == 0) typing = false; tell(); }

    /** What a window wants to see: bars it hides, the keyboard it asked for. */
    static void wants(Screen.Window w, int types) {
        say("wants " + Integer.toBinaryString(types) + (w == target ? "" : ", not the one with the focus")); int changed = w.wants ^ types; w.wants = types; if (w != target) return;
        boolean up = (types & Type.ime()) != 0;     // whatever show_ime_with_hard_keyboard says: the emulator's keyboard comes all the same
        if (up == typing && (changed & BARS) == 0) return;
        typing = up; tell(); Automation.windowsChanged();
    }

    // The keyboard, asked for by the framework's InputMethodManager
    private static int bound;
    private static Screen.Window window(Object token) { synchronized (Screen.windows) { return Screen.windows.get(token); } }
    private static void say(String what) { if (Fake.TRACE) System.err.println("keys: " + android.os.SystemClock.uptimeMillis() + " " + what + (target == null ? ", nobody has the focus" : ", " + target.at.getTitle()) + (typing ? ", up" : ", down")); }
    static boolean show(Object token) { say("show"); Screen.Window w = window(token); if (w == null || w != target) return false; Automation.later(() -> w.client.showInsets(Type.ime(), true, null)); return true; }
    static boolean hide(Object token) { say("hide"); Screen.Window w = window(token); if (w == null) w = target; if (w == null || !typing) return false; Screen.Window x = w; Automation.later(() -> x.client.hideInsets(Type.ime(), true, null)); return true; }

    /** Whether the keyboard comes or goes by itself with the focus: InputMethodManagerService's table. */
    private static void arrived(Screen.Window w, int flags, int mode, int windowFlags) {
        say("input flags " + Integer.toBinaryString(flags) + " mode " + Integer.toHexString(mode));
        if ((flags & StartInputFlags.WINDOW_GAINED_FOCUS) == 0 || w == null) return;
        boolean text = (flags & StartInputFlags.IS_TEXT_EDITOR) != 0, forward = (mode & LayoutParams.SOFT_INPUT_IS_FORWARD_NAVIGATION) != 0;
        boolean room = (mode & LayoutParams.SOFT_INPUT_MASK_ADJUST) == LayoutParams.SOFT_INPUT_ADJUST_RESIZE || (Screen.configuration().screenLayout & 15) >= 3;
        switch (mode & LayoutParams.SOFT_INPUT_MASK_STATE) {
            case 0 /* UNSPECIFIED */: if (text && room && forward) show(w.client.asBinder()); else if ((!text || !room) && LayoutParams.mayUseInputMethod(windowFlags)) hide(w.client.asBinder()); break;
            case 2 /* HIDDEN */: if (forward) hide(w.client.asBinder()); break;
            case 3 /* ALWAYS_HIDDEN */: hide(w.client.asBinder()); break;
            case 4 /* VISIBLE */: if (forward && text) show(w.client.asBinder()); break;
            case 5 /* ALWAYS_VISIBLE */: if (text) show(w.client.asBinder()); break;
            default:
        }
    }

    static Fake manager() {
        Fake session = new Fake(IInputMethodSession.class);
        Fake.Answer start = a -> {
            Screen.Window w = window(a[2]);
            arrived(w == null ? target : w, (Integer) a[3], (Integer) a[4], (Integer) a[5]);
            boolean none = a[7] == null;
            InputBindResult r = none ? InputBindResult.NO_EDITOR : new InputBindResult(InputBindResult.ResultCode.SUCCESS_WITH_IME_SESSION, (IInputMethodSession) session.proxy, null, null, "kova/.Keyboard", ++bound, false);
            if (a.length > 13) { IInputMethodClient c = (IInputMethodClient) a[1]; int n = (Integer) a[13]; c.onStartInputResult(r, n); return null; }
            return r;
        };
        return new Fake(com.android.internal.view.IInputMethodManager.class).on("getImeTrackerService", a -> { return null; })
            .on("startInputOrWindowGainedFocus", start).on("startInputOrWindowGainedFocusAsync", start)
            .on("showSoftInput", a -> show(a[1])).on("hideSoftInput", a -> hide(a[1])).on("getInputMethodWindowVisibleHeight", a -> typing ? keyboard() : 0)
            .on("getInputMethodList", a -> InputMethodInfoSafeList.create(new ArrayList<>())).on("getEnabledInputMethodList", a -> InputMethodInfoSafeList.create(new ArrayList<>()));
    }
}
