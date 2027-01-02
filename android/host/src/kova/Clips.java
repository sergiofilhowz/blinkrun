package kova;

import android.content.*;
import android.os.*;
import android.view.*;
import com.android.internal.view.IDragAndDropPermissions;
import java.util.*;

/** What is carried from one place to another: the clipboard, and a finger's drag. */
final class Clips {
    // The clipboard
    private static ClipData held; private static String from; private static final List<IOnPrimaryClipChangedListener> listeners = new ArrayList<>();
    /** The most that goes to the system and back at once: Binder's buffer. */
    private static final int MOST = (1 << 20) - 8192;

    /** As it comes out at the other end: a copy, with the spans that a Parcel takes and no others. */
    private static ClipData sent(ClipData c) throws RemoteException {
        Parcel p = Parcel.obtain();
        try { c.writeToParcel(p, 0); if (p.dataSize() > MOST) throw new TransactionTooLargeException("data parcel size " + p.dataSize() + " bytes"); p.setDataPosition(0); return (ClipData) ClipData.CREATOR.createFromParcel(p); }
        finally { p.recycle(); }
    }
    /** Anybody writes; to read is for the app that has the focus. */
    private static boolean reads() { return Screen.focused != null; }

    private static Object set(ClipData c, String pkg) throws RemoteException {
        if (c == null || c.getItemCount() == 0) throw new IllegalArgumentException("No items");
        ClipData now = sent(c); now.getDescription().setTimestamp(System.currentTimeMillis()); keep(now, pkg); return null;
    }
    private static void keep(ClipData c, String pkg) throws RemoteException {
        List<IOnPrimaryClipChangedListener> l; synchronized (Clips.class) { if (c == null && held == null) return; held = c; from = pkg; l = reads() ? new ArrayList<>(listeners) : new ArrayList<>(); }
        for (IOnPrimaryClipChangedListener x : l) x.dispatchPrimaryClipChanged();
    }
    private static synchronized ClipData held() { return reads() ? held : null; }
    private static boolean text(ClipData c) { CharSequence t = c == null ? null : c.getItemAt(0).getText(); return t != null && t.length() > 0; }

    static Fake clipboard() {
        return new Fake(IClipboard.class)
            .on("setPrimaryClip", a -> set((ClipData) a[0], (String) a[1])).on("setPrimaryClipAsPackage", a -> set((ClipData) a[0], (String) a[5]))
            .on("clearPrimaryClip", a -> { keep(null, null); return null; })
            .on("getPrimaryClip", a -> { ClipData c = held(); return c == null ? null : sent(c); })
            .on("getPrimaryClipDescription", a -> { ClipData c = held(); return c == null ? null : sent(c).getDescription(); })
            .on("hasPrimaryClip", a -> held() != null).on("hasClipboardText", a -> text(held())).on("getPrimaryClipSource", a -> held() == null ? null : from)
            .on("addPrimaryClipChangedListener", a -> { synchronized (Clips.class) { listeners.add((IOnPrimaryClipChangedListener) a[0]); } return null; })
            .on("removePrimaryClipChangedListener", a -> { synchronized (Clips.class) { listeners.removeIf(x -> x.asBinder() == ((IOnPrimaryClipChangedListener) a[0]).asBinder()); } return null; });
    }

    // A drag: from performDrag until the finger goes up, what it does is for the windows under it, no longer for the one it came down on
    private static final class Drag { final IBinder token = new Binder(); IWindow source; int flags; ClipData data; float x, y; final Set<IBinder> told = new HashSet<>(); Screen.Window over; boolean dropped; }
    private static Drag drag;
    private static final int RETURN_MS = 300, ANSWER_MS = 5_000;      // the picture's way back where nobody took it, and the longest a window may think

    static boolean dragging() { Drag d = drag; return d != null && !d.dropped; }

    private static void tell(Drag d, Screen.Window w, int action, boolean result) throws RemoteException {
        boolean drop = action == DragEvent.ACTION_DROP, global = (d.flags & View.DRAG_FLAG_GLOBAL) != 0 && (d.flags & (View.DRAG_FLAG_GLOBAL_URI_READ | View.DRAG_FLAG_GLOBAL_URI_WRITE)) != 0;
        boolean placed = action == DragEvent.ACTION_DRAG_STARTED || action == DragEvent.ACTION_DRAG_LOCATION || drop; ViewRootImpl r = Screen.root(w.client); if (r == null) return;
        android.graphics.Rect f = Screen.frame(r);
        w.client.dispatchDragEvent(DragEvent.obtain(action, placed ? d.x - f.left : 0, placed ? d.y - f.top : 0, 0, 0, 0, d.flags, null, action == DragEvent.ACTION_DRAG_EXITED || action == DragEvent.ACTION_DRAG_ENDED || d.data == null ? null : sent(d.data).getDescription(),
            drop && d.data != null ? sent(d.data) : null, null, drop && global ? (IDragAndDropPermissions) new Fake(IDragAndDropPermissions.class).proxy : null, result));
    }

    static Object start(Object[] a) throws RemoteException {
        Drag d = new Drag(); d.source = (IWindow) a[0]; d.flags = (Integer) a[1]; d.x = (Float) a[6]; d.y = (Float) a[7]; d.data = (ClipData) a[10];
        synchronized (Clips.class) { if (drag != null || !Automation.taken()) return null; drag = d; }
        for (Screen.Window w : Screen.shown()) { d.told.add(w.client.asBinder()); tell(d, w, DragEvent.ACTION_DRAG_STARTED, false); }
        return d.token;
    }

    /** The finger of a drag, on the main thread. */
    static void moved(MotionEvent e) throws RemoteException {
        Drag d = drag; int action = e.getActionMasked(); d.x = e.getX(); d.y = e.getY();
        if (action == MotionEvent.ACTION_CANCEL) { ended(d, false); return; }
        ViewRootImpl r = Screen.under(d.x, d.y); Screen.Window now = null; for (Screen.Window w : Screen.shown()) if (r != null && Screen.root(w.client) == r && d.told.contains(w.client.asBinder())) now = w;
        if (action == MotionEvent.ACTION_UP) {
            d.dropped = true; if (now == null) { ended(d, false); return; }
            tell(d, now, DragEvent.ACTION_DROP, false); Device.system(ANSWER_MS, () -> ended(d, false)); return;
        }
        if (d.over != null && d.over != now) tell(d, d.over, DragEvent.ACTION_DRAG_EXITED, false);
        if (now != null) tell(d, now, DragEvent.ACTION_DRAG_LOCATION, false);
        d.over = now;
    }

    private static void ended(Drag d, boolean result) throws RemoteException {
        synchronized (Clips.class) { if (drag != d) return; d.dropped = true; }
        Automation.Work over = () -> { synchronized (Clips.class) { if (drag != d) return; drag = null; } for (Screen.Window w : Screen.shown()) if (d.told.contains(w.client.asBinder())) tell(d, w, DragEvent.ACTION_DRAG_ENDED, result); };
        if (result) Automation.later(over); else Device.system(RETURN_MS, over);
    }
    static void answered(boolean result) throws RemoteException { Drag d = drag; if (d != null) ended(d, result); }
    static void cancel(Object token) throws RemoteException { Drag d = drag; if (d != null && d.token == token) ended(d, false); }
}
