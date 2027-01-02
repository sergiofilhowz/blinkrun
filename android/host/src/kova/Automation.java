package kova;

import android.accessibilityservice.*;
import android.app.IUiAutomationConnection;
import android.graphics.*;
import android.hardware.HardwareBuffer;
import android.os.*;
import android.view.*;
import android.view.accessibility.*;
import android.window.ScreenCapture;
import java.io.*;
import java.lang.reflect.*;
import java.util.*;
import java.util.concurrent.CountDownLatch;

/** What a test does to the device from outside: touches, keys, shell commands, pictures, the tree of what is on the screen. */
final class Automation {
    private static final class Main { static final Handler handler = Handler.createAsync(Looper.getMainLooper()); }

    interface Work { void run() throws Exception; }
    /** On the main thread, and done when this returns. */
    static void onMain(Work w) {
        if (Looper.myLooper() == Looper.getMainLooper()) { try { w.run(); } catch (Exception e) { throw new RuntimeException(e); } return; }
        CountDownLatch done = new CountDownLatch(1); Throwable[] failed = {null};
        Main.handler.post(() -> { try { w.run(); } catch (Throwable e) { failed[0] = e; } finally { done.countDown(); } });
        try { done.await(); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        if (failed[0] != null) throw new RuntimeException(failed[0]);
    }

    /** On the main thread, after what is in line there. */
    static void later(Work w) { Main.handler.post(() -> { try { w.run(); } catch (Exception e) { throw new RuntimeException(e); } }); }

    // Input
    private static final Method ENQUEUE;
    static {
        try { ENQUEUE = ViewRootImpl.class.getDeclaredMethod("enqueueInputEvent", InputEvent.class, InputEventReceiver.class, int.class, boolean.class); ENQUEUE.setAccessible(true); }
        catch (NoSuchMethodException e) { throw new Error(e); }
    }
    private static ViewRootImpl touched; private static boolean typed, down;
    /** A drag begins: the finger that is down is no longer the window's. */
    static boolean taken() {
        ViewRootImpl r = touched; if (!down || r == null) return false;
        long t = SystemClock.uptimeMillis(); MotionEvent m = MotionEvent.obtain(t, t, MotionEvent.ACTION_CANCEL, 0, 0, 0); m.setSource(InputDevice.SOURCE_TOUCHSCREEN); later(() -> ENQUEUE.invoke(r, m, null, 0, true)); return true;
    }

    static boolean inject(InputEvent e) {
        boolean[] got = {false};
        onMain(() -> {
            if (Activities.away()) { if (e instanceof KeyEvent && ((KeyEvent) e).getKeyCode() == KeyEvent.KEYCODE_BACK && ((KeyEvent) e).getAction() == KeyEvent.ACTION_UP) Activities.back(); got[0] = true; return; }
            if (e instanceof KeyEvent && Edges.typing && ((KeyEvent) e).getKeyCode() == KeyEvent.KEYCODE_BACK) { if (((KeyEvent) e).getAction() == KeyEvent.ACTION_UP && Edges.target != null) Edges.hide(Edges.target.client.asBinder()); got[0] = true; return; }     // the keyboard takes it
            if (e instanceof KeyEvent) { ViewRootImpl r = Screen.focused; if (r == null) return; ENQUEUE.invoke(r, PHYSICAL ? virtual((KeyEvent) e) : new KeyEvent((KeyEvent) e), null, 0, true); got[0] = true; return; }
            MotionEvent m = MotionEvent.obtain((MotionEvent) e); int action = m.getActionMasked();
            if (action == MotionEvent.ACTION_DOWN) down = true; else if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) down = false;
            if (Clips.dragging() && m.isFromSource(InputDevice.SOURCE_CLASS_POINTER)) { Clips.moved(m); got[0] = true; return; }
            if (m.getActionMasked() == MotionEvent.ACTION_DOWN || m.getActionMasked() == MotionEvent.ACTION_SCROLL || touched == null) { typed = Edges.typing && Edges.keys().contains((int) m.getX(), (int) m.getY()); touched = typed ? null : Screen.under(m.getX(), m.getY()); }
            if (typed) { got[0] = true; return; }      // a finger on the keyboard
            if (touched == null) return;
            Rect f = Screen.frame(touched); m.offsetLocation(-f.left, -f.top); ENQUEUE.invoke(touched, m, null, 0, true); got[0] = true;
        });
        return got[0];
    }

    // Keyboards: the virtual one that every Android has and, with KOVA_KEYBOARD, a physical one, the same that an emulator reports.
    private static final boolean PHYSICAL = System.getenv("KOVA_KEYBOARD") != null; private static final int ITS_ID = 2;
    private static final Map<Integer, InputDevice> keyboards = new HashMap<>();
    static int[] keyboards() { return PHYSICAL ? new int[] {KeyCharacterMap.VIRTUAL_KEYBOARD, ITS_ID} : new int[] {KeyCharacterMap.VIRTUAL_KEYBOARD}; }
    static synchronized InputDevice keyboard(int id) {
        if (id != KeyCharacterMap.VIRTUAL_KEYBOARD && !(PHYSICAL && id == ITS_ID)) return null;
        return keyboards.computeIfAbsent(id, i -> {
            InputDevice.Builder b = new InputDevice.Builder().setId(id).setKeyboardType(InputDevice.KEYBOARD_TYPE_ALPHABETIC);
            if (id == ITS_ID) b.setName("AT Translated Set 2 keyboard").setVendorId(1).setProductId(1).setDescriptor("485d69228e24f5e46da1598745890b214130dbc4").setSources(InputDevice.SOURCE_KEYBOARD);
            else b.setName("Virtual").setSources(InputDevice.SOURCE_KEYBOARD | InputDevice.SOURCE_DPAD);
            return b.setKeyCharacterMap((KeyCharacterMap) Natives.keys("/system/usr/keychars/" + (id == ITS_ID ? "Generic" : "Virtual") + ".kcm", id)).build();
        });
    }

    /** A key that a test injects comes from the virtual keyboard, whatever it says itself: InputDispatcher.injectInputEvent. */
    private static KeyEvent virtual(KeyEvent e) {
        return KeyEvent.obtain(e.getDownTime(), e.getEventTime(), e.getAction(), e.getKeyCode(), e.getRepeatCount(), e.getMetaState(), KeyCharacterMap.VIRTUAL_KEYBOARD, e.getScanCode(), e.getFlags(), e.getSource(), e.getDisplayId(), e.getCharacters());
    }

    static void key(int code) {
        long t = SystemClock.uptimeMillis();
        for (int action : new int[] {KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP}) inject(new KeyEvent(t, t, action, code, 0, 0, KeyCharacterMap.VIRTUAL_KEYBOARD, 0, KeyEvent.FLAG_FROM_SYSTEM | KeyEvent.FLAG_VIRTUAL_HARD_KEY, InputDevice.SOURCE_KEYBOARD));
    }
    static void swipe(float x0, float y0, float x1, float y1, long ms) {
        long t = SystemClock.uptimeMillis(); int steps = (int) Math.max(1, ms / 16);
        for (int i = 0; i <= steps + 1; i++) {
            float k = Math.min(1f, i / (float) steps);
            MotionEvent m = MotionEvent.obtain(t, SystemClock.uptimeMillis(), i == 0 ? MotionEvent.ACTION_DOWN : i > steps ? MotionEvent.ACTION_UP : MotionEvent.ACTION_MOVE, x0 + (x1 - x0) * k, y0 + (y1 - y0) * k, 0);
            m.setSource(InputDevice.SOURCE_TOUCHSCREEN); inject(m); if (i <= steps) SystemClock.sleep(ms / steps);
        }
    }

    // Pictures: every window, drawn by the CPU now
    static Bitmap picture() {
        Bitmap b = Bitmap.createBitmap(Screen.width, Screen.height, Bitmap.Config.ARGB_8888); b.eraseColor(Color.BLACK);
        onMain(() -> {
            Canvas c = Render.on(b); c.setDensity(Screen.dpi);
            for (Screen.Window w : Screen.shown()) {
                ViewRootImpl r = Screen.root(w.client); View v = r == null ? null : r.getView(); if (v == null || v.getWidth() == 0) continue;
                if ((w.at.flags & WindowManager.LayoutParams.FLAG_DIM_BEHIND) != 0) c.drawColor(Color.argb((int) (255 * w.at.dimAmount), 0, 0, 0));
                Rect f = Screen.frame(r); int s = c.save(); c.translate(f.left, f.top + panned(v)); Render.draw(v, c); c.restoreToCount(s);
            }
            if (Activities.away()) c.drawColor(0x99000000);     // what lies over the app is not there to be drawn
        });
        return b;
    }
    /** How far a window's content is moved down (up, when negative) to show the field with the focus. */
    private static int panned(View root) { int[] at = new int[2]; root.getLocationInWindow(at); return at[1]; }
    private static int kept;
    /** Each picture a test takes, in the folder of the trace, when KOVA_COPIES asks. */
    private static void keep(Bitmap b) throws Exception {
        if (System.getenv("KOVA_COPIES") == null || kept >= 200) return;
        try (java.io.FileOutputStream o = new java.io.FileOutputStream("/data/trace/copy-" + kept++ + ".png")) { b.compress(Bitmap.CompressFormat.PNG, 100, o); }
    }
    /** PixelCopy of a window. */
    static void copy(Surface from, int l, int t, int r, int b, HardwareRenderer.CopyRequest request) {
        onMain(() -> {
            Field own = Surface.class.getDeclaredField("mNativeObject"); own.setAccessible(true);
            for (Screen.Window w : Screen.shown()) {
                ViewRootImpl root = Screen.root(w.client); if (root == null || root.getView() == null || root.mSurface != from && own.getLong(root.mSurface) != own.getLong(from)) continue;
                View v = root.getView(); Rect src = r <= l || b <= t ? new Rect(0, 0, v.getWidth(), v.getHeight()) : new Rect(l, t, r, b);
                request.getDestinationBitmap(src.width(), src.height()); Field f = HardwareRenderer.CopyRequest.class.getDeclaredField("mDestinationBitmap"); f.setAccessible(true);
                Bitmap to = (Bitmap) f.get(request); to.eraseColor(0); Canvas c = Render.on(to); c.scale(to.getWidth() / (float) src.width(), to.getHeight() / (float) src.height()); c.translate(-src.left, panned(v) - src.top); Render.draw(v, c); keep(to);
                request.onCopyFinished(0); return;
            }
            request.onCopyFinished(3); // ERROR_SOURCE_NO_DATA
        });
    }

    private static final Map<Long, Object> listeners = new HashMap<>(); private static long listener = 0x100; static Bitmap last;
    static synchronized long listen(Object consumer) { listeners.put(listener += 16, consumer); return listener; }
    @SuppressWarnings("unchecked")
    static boolean screenshot(Object to) throws Exception {
        Field f = ScreenCapture.ScreenCaptureListener.class.getDeclaredField("mNativeObject"); f.setAccessible(true);
        Object consumer; synchronized (Automation.class) { consumer = listeners.remove((Long) f.get(to)); }
        last = picture(); keep(last);
        Constructor<HardwareBuffer> c = HardwareBuffer.class.getDeclaredConstructor(long.class); c.setAccessible(true);
        ((java.util.function.ObjIntConsumer<Object>) consumer).accept(new ScreenCapture.ScreenshotHardwareBuffer(c.newInstance(0x100L), ColorSpace.get(ColorSpace.Named.SRGB), false, false), 0);
        return true;
    }

    // Accessibility
    private static final boolean NOCACHE = System.getenv("KOVA_NOCACHE") != null;
    private static final int ID = 1; private static IAccessibilityServiceClient service; private static final List<IAccessibilityManagerClient> clients = new ArrayList<>();
    private static final Map<Integer, IAccessibilityInteractionConnection> trees = new LinkedHashMap<>(); private static final Map<Integer, IWindow> treeWindows = new HashMap<>();
    private static boolean explore;     // a screen reader's way with a finger
    private static int state() { return service == null ? 0 : explore ? 3 : 1; }
    private static void tellClients() throws RemoteException { List<IAccessibilityManagerClient> l; synchronized (clients) { l = new ArrayList<>(clients); } for (IAccessibilityManagerClient c : l) c.setState(state()); }
    private static AccessibilityServiceInfo info;
    private static int wants() {
        return ((info.flags & AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS) != 0 ? android.view.accessibility.AccessibilityNodeInfo.FLAG_SERVICE_REQUESTS_INCLUDE_NOT_IMPORTANT_VIEWS : 0)
            | ((info.flags & AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS) != 0 ? android.view.accessibility.AccessibilityNodeInfo.FLAG_SERVICE_REQUESTS_REPORT_VIEW_IDS : 0);
    }
    private static void tell(AccessibilityEvent e) throws RemoteException { IAccessibilityServiceClient s = service; if (s != null && info != null) s.onAccessibilityEvent(e, (info.eventTypes & e.getEventType()) != 0); }

    /** What a service that asks for the windows is told of them: the difference, a moment after the screen has it. It is what empties the service's cache. */
    private static final int WINDOWS_MS = 32;
    private static boolean telling; private static List<AccessibilityWindowInfo> known = new ArrayList<>();
    static void windowsChanged() {
        synchronized (clients) { if (telling || service == null || info == null) return; telling = true; }
        Device.system(WINDOWS_MS, () -> {
            synchronized (clients) { telling = false; } if (service == null) return;
            List<AccessibilityWindowInfo> was = known, now = windows(); known = now;
            for (AccessibilityWindowInfo w : was) if (of(now, w.getId()) == null) tell(AccessibilityEvent.obtainWindowsChangedEvent(0, w.getId(), AccessibilityEvent.WINDOWS_CHANGE_REMOVED));
            for (AccessibilityWindowInfo w : now) {
                AccessibilityWindowInfo o = of(was, w.getId()); int what = o == null ? AccessibilityEvent.WINDOWS_CHANGE_ADDED : o.differenceFrom(w);
                if (what != 0) tell(AccessibilityEvent.obtainWindowsChangedEvent(0, w.getId(), what));
            }
        });
    }
    private static AccessibilityWindowInfo of(List<AccessibilityWindowInfo> l, int id) { for (AccessibilityWindowInfo w : l) if (w.getId() == id) return w; return null; }

    /**
     * What an app answers comes one after the other, each its own way through the system: a millisecond of the device's time. An app
     * sends a node and then those around it, which the service only takes once it has the first: at once, they were lost, and with them
     * what is new on the screen.
     */
    private static android.os.Handler way; private static long arrives;
    private static IAccessibilityInteractionConnectionCallback late(Object to) {
        return (IAccessibilityInteractionConnectionCallback) java.lang.reflect.Proxy.newProxyInstance(Automation.class.getClassLoader(), new Class<?>[] {IAccessibilityInteractionConnectionCallback.class}, (me, m, args) -> {
            if (m.getReturnType() != void.class) return m.getName().equals("equals") ? me == args[0] : m.invoke(to, args);
            for (int i = 0; i < args.length; i++) if (args[i] instanceof List) args[i] = new ArrayList<>((List<?>) args[i]);     // the app goes on with its own
            synchronized (clients) {
                if (way == null) { android.os.HandlerThread t = new android.os.HandlerThread("kova-answers"); t.start(); way = new android.os.Handler(t.getLooper()); }
                arrives = Math.max(SystemClock.uptimeMillis(), arrives) + 1;
                way.postAtTime(() -> { try { m.invoke(to, args); } catch (ReflectiveOperationException e) { throw new RuntimeException(e); } }, arrives);
            }
            return null;
        });
    }

    static Fake accessibility() {
        return new Fake(IAccessibilityManager.class)
            .on("addClient", a -> { synchronized (clients) { clients.add((IAccessibilityManagerClient) a[0]); } return (long) state() << 32 | 0xffffffffL; })
            .on("addAccessibilityInteractionConnection", a -> { synchronized (trees) { int id = trees.size() + 1; trees.put(id, (IAccessibilityInteractionConnection) a[2]); treeWindows.put(id, (IWindow) a[0]); return id; } })
            .on("removeAccessibilityInteractionConnection", a -> { synchronized (trees) { for (Integer id : new ArrayList<>(treeWindows.keySet())) if (treeWindows.get(id).asBinder() == ((IWindow) a[0]).asBinder()) { trees.remove(id); trees.put(-id, null); treeWindows.remove(id); } } return null; })
            .on("sendAccessibilityEvent", a -> { tell(AccessibilityEvent.obtain((AccessibilityEvent) a[0])); return null; })
            .on("getFocusStrokeWidth", a -> 4).on("getFocusColor", a -> 0xbf39b500).on("getRecommendedTimeoutMillis", a -> 0L);
    }
    private static int active() {
        synchronized (trees) { for (Map.Entry<Integer, IWindow> e : treeWindows.entrySet()) if (Screen.focused != null && Screen.root(e.getValue()) == Screen.focused) return e.getKey(); }
        return -1;
    }
    private static IAccessibilityInteractionConnection tree(int window) { synchronized (trees) { return trees.get(window == AccessibilityWindowInfo.ACTIVE_WINDOW_ID || window < 0 ? active() : window); } }
    private static Fake connection() {
        String[] names = {Packages.all.keySet().iterator().next()}; int pid = android.os.Process.myPid();
        info = new AccessibilityServiceInfo(); info.eventTypes = AccessibilityEvent.TYPES_ALL_MASK; info.feedbackType = AccessibilityServiceInfo.FEEDBACK_GENERIC;
        info.flags = AccessibilityServiceInfo.FLAG_INCLUDE_NOT_IMPORTANT_VIEWS | AccessibilityServiceInfo.FLAG_REPORT_VIEW_IDS;
        return new Fake(IAccessibilityServiceConnection.class)
            .on("getServiceInfo", a -> info).on("setServiceInfo", a -> { info = (AccessibilityServiceInfo) a[0]; windowsChanged(); explore = (info.flags & AccessibilityServiceInfo.FLAG_REQUEST_TOUCH_EXPLORATION_MODE) != 0; tellClients(); return null; })
            .on("findAccessibilityNodeInfoByAccessibilityId", a -> { if (NOCACHE) { Method m = android.view.accessibility.AccessibilityInteractionClient.class.getDeclaredMethod("getCache", int.class); m.setAccessible(true); Object c = m.invoke(null, ID); if (c != null) { Method on = c.getClass().getDeclaredMethod("setEnabled", boolean.class); on.setAccessible(true); on.invoke(c, false); } }
                IAccessibilityInteractionConnection t = tree((Integer) a[0]); if (t == null) return null; t.findAccessibilityNodeInfoByAccessibilityId((Long) a[1], null, (Integer) a[2], late(a[3]), (Integer) a[4] | wants(), pid, (Long) a[5], null, null, (Bundle) a[6]); return names; })
            .on("findAccessibilityNodeInfosByText", a -> { IAccessibilityInteractionConnection t = tree((Integer) a[0]); if (t == null) return null; t.findAccessibilityNodeInfosByText((Long) a[1], (String) a[2], null, (Integer) a[3], late(a[4]), wants(), pid, (Long) a[5], null, null); return names; })
            .on("findAccessibilityNodeInfosByViewId", a -> { IAccessibilityInteractionConnection t = tree((Integer) a[0]); if (t == null) return null; t.findAccessibilityNodeInfosByViewId((Long) a[1], (String) a[2], null, (Integer) a[3], late(a[4]), wants(), pid, (Long) a[5], null, null); return names; })
            .on("findFocus", a -> { IAccessibilityInteractionConnection t = tree((Integer) a[0]); if (t == null) return null; t.findFocus((Long) a[1], (Integer) a[2], null, (Integer) a[3], late(a[4]), wants(), pid, (Long) a[5], null, null); return names; })
            .on("performAccessibilityAction", a -> { IAccessibilityInteractionConnection t = tree((Integer) a[0]); if (t == null) return false; t.performAccessibilityAction((Long) a[1], (Integer) a[2], (Bundle) a[3], (Integer) a[4], late(a[5]), wants(), pid, (Long) a[6]); return true; })
            .on("performGlobalAction", a -> { if ((Integer) a[0] != AccessibilityService.GLOBAL_ACTION_BACK) return false; key(KeyEvent.KEYCODE_BACK); return true; })
            .on("getWindows", a -> { AccessibilityWindowInfo.WindowListSparseArray all = new AccessibilityWindowInfo.WindowListSparseArray(); List<AccessibilityWindowInfo> l = windows(); if (!l.isEmpty()) all.put(0, l); return all; });
    }
    private static List<AccessibilityWindowInfo> windows() {
        List<AccessibilityWindowInfo> l = new ArrayList<>(); if ((info.flags & AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS) == 0) return l;
        int now = active(), layer = 0;
        for (Screen.Window x : Screen.shown()) {
            ViewRootImpl r = Screen.root(x.client); int id = -1; synchronized (trees) { for (Map.Entry<Integer, IWindow> e : treeWindows.entrySet()) if (e.getValue().asBinder() == x.client.asBinder()) id = e.getKey(); }
            if (r == null || id < 0) continue;
            AccessibilityWindowInfo w = new AccessibilityWindowInfo(); WindowManager.LayoutParams at = r.mWindowAttributes;
            w.setId(id); w.setType(at.type == WindowManager.LayoutParams.TYPE_INPUT_METHOD ? AccessibilityWindowInfo.TYPE_INPUT_METHOD : AccessibilityWindowInfo.TYPE_APPLICATION); w.setTitle(at.accessibilityTitle != null ? at.accessibilityTitle : at.getTitle());
            w.setLayer(layer++); w.setConnectionId(ID); w.setDisplayId(0); w.setActive(id == now); w.setFocused(id == now); w.setRegionInScreen(new Region(Screen.frame(r))); l.add(0, w);
        }
        if (Edges.typing) { AccessibilityWindowInfo w = new AccessibilityWindowInfo(); w.setId(9999); w.setType(AccessibilityWindowInfo.TYPE_INPUT_METHOD); w.setTitle("Keyboard"); w.setLayer(layer++); w.setConnectionId(ID); w.setDisplayId(0); w.setRegionInScreen(new Region(Edges.keys())); l.add(0, w); }
        return l;
    }

    static Fake uiAutomation() {
        return new Fake(IUiAutomationConnection.class)
            .on("connect", a -> {
                service = (IAccessibilityServiceClient) a[0];
                tellClients();
                service.init((IAccessibilityServiceConnection) connection().proxy, ID, new Binder()); return null;
            })
            .on("disconnect", a -> { service = null; explore = false; tellClients(); return null; })
            .on("injectInputEvent", a -> inject((InputEvent) a[0]))
            .on("takeScreenshot", a -> screenshot(a[1]))
            .on("executeShellCommand", a -> { shell((String) a[0], (ParcelFileDescriptor) a[1], (ParcelFileDescriptor) a[2]); return null; })
            .on("executeShellCommandWithStderr", a -> { shell((String) a[0], (ParcelFileDescriptor) a[1], (ParcelFileDescriptor) a[2]); return null; });
    }

    // Shell
    private static void shell(String command, ParcelFileDescriptor out, ParcelFileDescriptor in) throws IOException {
        ParcelFileDescriptor to = out == null ? null : out.dup();
        Thread t = new Thread(() -> {
            byte[] answer; try { answer = run(command); } catch (Throwable e) { answer = (e + "\n").getBytes(); }
            if (to != null) try (OutputStream o = new ParcelFileDescriptor.AutoCloseOutputStream(to)) { o.write(answer); } catch (IOException e) { /* nobody reads */ }
        }, "kova-shell"); t.start();
    }

    static byte[] run(String command) throws Exception {
        if (Fake.TRACE) System.err.println("kova: shell " + command);
        String[] w = command.trim().split("\\s+");
        switch (w[0]) {
            case "settings":
                if (w[1].equals("get")) return (Device.values.getOrDefault(w[3], "null") + "\n").getBytes();
                if (w[1].equals("put")) Device.set(w[2], w[3], w.length > 4 ? w[4] : ""); else if (w[1].equals("delete")) Device.set(w[2], w[3], null);
                return new byte[0];
            case "wm":
                if (w[1].equals("size")) { if (w.length == 2) return ("Physical size: " + Screen.WIDTH + "x" + Screen.HEIGHT + "\n" + (Screen.width == Screen.WIDTH && Screen.height == Screen.HEIGHT ? "" : "Override size: " + Screen.width + "x" + Screen.height + "\n")).getBytes();
                    String[] s = w[2].equals("reset") ? new String[] {"" + Screen.WIDTH, "" + Screen.HEIGHT} : w[2].split("x"); Screen.resize(Integer.parseInt(s[0]), Integer.parseInt(s[1]), Screen.dpi); }
                if (w[1].equals("density")) { if (w.length == 2) return ("Physical density: " + Screen.DPI + "\n" + (Screen.dpi == Screen.DPI ? "" : "Override density: " + Screen.dpi + "\n")).getBytes(); Screen.resize(Screen.width, Screen.height, w[2].equals("reset") ? Screen.DPI : Integer.parseInt(w[2])); }
                return new byte[0];
            case "input": {
                int i = 1; while (i < w.length && !Arrays.asList("keyevent", "tap", "swipe", "text").contains(w[i])) i++;
                switch (w[i]) {
                    case "keyevent": for (int j = i + 1; j < w.length; j++) { int k = KeyEvent.keyCodeFromString(w[j]); if (k != KeyEvent.KEYCODE_WAKEUP) key(k); } break;
                    case "tap": swipe(Float.parseFloat(w[i + 1]), Float.parseFloat(w[i + 2]), Float.parseFloat(w[i + 1]), Float.parseFloat(w[i + 2]), 16); break;
                    case "swipe": swipe(Float.parseFloat(w[i + 1]), Float.parseFloat(w[i + 2]), Float.parseFloat(w[i + 3]), Float.parseFloat(w[i + 4]), w.length > i + 5 ? Long.parseLong(w[i + 5]) : 300); break;
                    case "text": for (KeyEvent e : KeyCharacterMap.load(KeyCharacterMap.VIRTUAL_KEYBOARD).getEvents(command.substring(command.indexOf("text") + 5).replace("%s", " ").toCharArray())) inject(e); break;
                }
                return new byte[0];
            }
            case "cmd": if (command.contains("connectivity airplane-mode ")) Net.airplane(w[3].equals("enable")); return new byte[0];
            case "dumpsys":
                if (w.length > 1 && w[1].equals("input_method")) return ("  mInputShown=" + Edges.typing + "\n  mImeWindowVis=" + (Edges.typing ? 3 : 0) + "\n  mShowInputRequested=" + Edges.typing + "\n").getBytes();
                if (w.length > 1 && w[1].equals("activity")) return Activities.said().getBytes();
                return new byte[0];
            case "am": case "pm": case "svc": case "content": case "logcat": case "screenrecord": return new byte[0];
            default:
                java.lang.Process p = new ProcessBuilder("/system/bin/sh", "-c", command).redirectErrorStream(true).start(); p.getOutputStream().close(); byte[] b = p.getInputStream().readAllBytes(); p.waitFor(); return b;
        }
    }
}
