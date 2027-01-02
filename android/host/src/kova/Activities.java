package kova;

import android.app.*;
import android.app.servertransaction.*;
import android.content.ComponentName;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.content.pm.ResolveInfo;
import android.os.*;
import android.window.ActivityWindowInfo;
import java.util.*;

/** The stack of activities. Every step is told to the real ActivityThread the way the system tells it: as a transaction. */
final class Activities {
    static final class Record {
        final IBinder token = new Token(); Intent intent; ActivityInfo info; Record caller; int request = -1; String who; int task; boolean resumed, stopped, finishing, leaving, back; Boolean covers; boolean theirs;
        Bundle state; int result; Intent data;
    }
    static final ArrayList<Record> stack = new ArrayList<>();
    static IApplicationThread thread; static int tasks = 1; static int ident = 1;

    static Record of(Object token) { for (Record r : stack) if (r.token == token) return r; return null; }
    static Record top() { for (int i = stack.size() - 1; i >= 0; i--) if (!stack.get(i).finishing) return stack.get(i); return null; }

    static void send(ClientTransactionItem... items) throws RemoteException {
        ClientTransaction t = new ClientTransaction(thread);
        for (ClientTransactionItem i : items) t.addTransactionItem(i);
        t.schedule();
    }

    static synchronized int start(Intent intent, String type, IBinder resultTo, String who, int request, Bundle options) throws RemoteException {
        List<ResolveInfo> found = Packages.query(Packages.ACTIVITIES, intent, type);
        if (found.isEmpty()) return intent.getComponent() != null ? ActivityManager.START_CLASS_NOT_FOUND : ActivityManager.START_INTENT_NOT_RESOLVED;
        Record r = new Record(), old = top(); r.info = found.get(0).activityInfo; r.caller = of(resultTo); r.request = request; r.who = who;
        r.intent = new Intent(intent); r.intent.setComponent(new ComponentName(r.info.packageName, r.info.name));
        int flags = intent.getFlags();
        if (old != null && old.info.name.equals(r.info.name) && request < 0 && (r.info.launchMode == ActivityInfo.LAUNCH_SINGLE_TOP || r.info.launchMode == ActivityInfo.LAUNCH_SINGLE_TASK || (flags & Intent.FLAG_ACTIVITY_SINGLE_TOP) != 0) && (flags & Intent.FLAG_ACTIVITY_CLEAR_TASK) == 0) {
            ArrayList<Object> intents = new ArrayList<>(); intents.add(new com.android.internal.content.ReferrerIntent(r.intent, r.info.packageName, new Binder()));
            send(new NewIntentItem(old.token, intents, true));
            return ActivityManager.START_DELIVERED_TO_TOP;
        }
        r.theirs = r.info == Packages.SHARE; if (r.theirs) r.covers = false;
        boolean fresh = (flags & Intent.FLAG_ACTIVITY_NEW_TASK) != 0 || old == null; r.task = fresh ? ++tasks : old.task;
        if ((flags & Intent.FLAG_ACTIVITY_CLEAR_TASK) != 0) for (Record x : new ArrayList<>(stack)) if (!x.finishing) { x.finishing = true; destroy(x); }
        if (old != null && old.resumed) { old.resumed = false; if (!old.theirs) send(new PauseActivityItem(old.token)); }
        stack.add(r); if (r.theirs) { r.resumed = true; Automation.later(Screen::focus); } else launch(r, options);
        return ActivityManager.START_SUCCESS;
    }

    // A screen of the system's over the app, as the one to share with: nothing of it is there but that it has the keys, until Back closes it
    static synchronized boolean away() { Record t = top(); return t != null && t.theirs; }
    static synchronized void back() throws RemoteException { Record t = top(); if (t == null || !t.theirs) return; t.finishing = true; t.resumed = false; paused(t.token); Automation.later(Screen::focus); }
    private static void destroy(Record r) throws RemoteException { if (r.theirs) stack.remove(r); else send(new DestroyActivityItem(r.token, true)); }
    /** What `dumpsys activity activities` says. */
    static synchronized String said() {
        StringBuilder b = new StringBuilder("ACTIVITY MANAGER ACTIVITIES (dumpsys activity activities)\nDisplay #0 (activities from top to bottom):\n"); Record t = top();
        for (int i = stack.size() - 1; i >= 0; i--) if (!stack.get(i).finishing) b.append("      * Hist  #").append(i).append(": ").append(said(stack.get(i))).append('\n');
        if (t != null && t.resumed) b.append("  topResumedActivity=").append(said(t)).append("\n  ResumedActivity: ").append(said(t)).append('\n'); return b.toString();
    }
    private static String said(Record r) { return "ActivityRecord{" + Integer.toHexString(System.identityHashCode(r)) + " u0 " + new ComponentName(r.info.packageName, r.info.name).flattenToShortString() + " t" + r.task + "}"; }

    static void launch(Record r, Bundle options) throws RemoteException {
        ActivityWindowInfo w = new ActivityWindowInfo(); w.set(false, Screen.bounds(), Screen.bounds());
        r.resumed = true; r.stopped = r.back = false;
        send(new LaunchActivityItem(r.token, r.intent, ident++, r.info, Screen.configuration(), new android.content.res.Configuration(), 0, r.info.packageName, null,
                ActivityManager.PROCESS_STATE_TOP, r.state, null, null, null, null, true, null, new Binder(), (IActivityClientController) controller.proxy, new Binder(), false, new Binder(), null, w),
            new ResumeActivityItem(r.token, true, false));
    }

    /** The screen changed: an activity that handles the change is told, any other starts again with its state. */
    static synchronized void configure(android.content.res.Configuration old) throws RemoteException {
        android.content.res.Configuration now = Screen.configuration(); int diff = old.diff(now);
        send(new ConfigurationChangeItem(now, 0));
        for (Record r : stack) {
            if (r.finishing || r.theirs) continue;
            ActivityWindowInfo w = new ActivityWindowInfo(); w.set(false, Screen.bounds(), Screen.bounds());
            if ((diff & ~r.info.getRealConfigChanged()) == 0) send(new ActivityConfigurationChangeItem(r.token, new android.content.res.Configuration(), w));
            else send(new ActivityRelaunchItem(r.token, null, null, diff, new android.util.MergedConfiguration(now, new android.content.res.Configuration()), false, w), r.resumed ? new ResumeActivityItem(r.token, true, false) : new StopActivityItem(r.token));
        }
    }

    static synchronized boolean finish(IBinder token, int code, Intent data) throws RemoteException {
        Record r = of(token); if (r == null || r.finishing) return false;
        r.finishing = true; r.result = code; r.data = data;
        if (r.resumed) { r.resumed = false; send(new PauseActivityItem(r.token, true, false, false, false)); } else send(new DestroyActivityItem(r.token, true));
        return true;
    }

    static synchronized void paused(IBinder token) throws RemoteException {
        Record r = of(token); if (r == null || !r.finishing) return;
        if (r.caller != null && r.request >= 0) {
            ArrayList<Object> l = new ArrayList<>(); l.add(new ResultInfo(r.who, r.request, r.result, r.data, new Binder()));
            send(new ActivityResultItem(r.caller.token, l));
        }
        Record next = top();
        if (next != null && !next.resumed) { next.resumed = true; next.stopped = next.back = false; send(new ResumeActivityItem(next.token, true, false)); }
        if (r.theirs) stack.remove(r); else Device.system(AWAY_MS, () -> send(new DestroyActivityItem(r.token, true)));
    }

    static synchronized void idle(IBinder token) throws RemoteException { Record t = top(); if (t != null && t.resumed) seen(); }

    /** Each activity is on the screen down to the first that covers it whole: those under it stop, those over it are there, paused. */
    private static void seen() throws RemoteException {
        boolean covered = false;
        for (int i = stack.size() - 1; i >= 0; i--) {
            Record r = stack.get(i); if (r.finishing) continue;
            if (covered && !r.stopped && !r.resumed) leave(r);
            if (!covered && r.stopped && !r.resumed) { r.stopped = false; send(new StartActivityItem(r.token, null)); }
            covered |= covers(r);
        }
    }
    /** What is covered stops once the change of screens has been drawn: 0.7 to 1.2 s after its pause on the emulator. */
    private static final int AWAY_MS = 700;
    private static void leave(Record r) {
        if (r.leaving) return; r.leaving = true;
        Device.system(AWAY_MS, () -> { synchronized (Activities.class) { r.leaving = false; if (r.finishing || r.stopped || r.resumed || !hidden(r)) return; r.stopped = true; send(new StopActivityItem(r.token)); } });
    }
    private static boolean hidden(Record r) {
        if (r.back) return true;
        for (int i = stack.size() - 1; i >= 0 && stack.get(i) != r; i--) if (!stack.get(i).finishing && covers(stack.get(i))) return true;
        return false;
    }
    private static boolean covers(Record r) {
        if (r.covers == null) try {
            android.content.Context c = ((android.content.Context) ActivityThread.currentActivityThread().getSystemContext()).createApplicationContext(r.info.applicationInfo, 0);
            android.content.res.Resources.Theme look = c.getResources().newTheme(); look.applyStyle(r.info.getThemeResource(), true);
            android.content.res.TypedArray a = look.obtainStyledAttributes(new int[] {android.R.attr.windowIsFloating, android.R.attr.windowIsTranslucent});
            r.covers = !a.getBoolean(0, false) && !a.getBoolean(1, false); a.recycle();
        } catch (RuntimeException e) { r.covers = true; }
        return r.covers;
    }

    static final Fake controller = new Fake(IActivityClientController.class)
        .on("activityIdle", a -> { idle((IBinder) a[0]); return null; })
        .on("activityPaused", a -> { paused((IBinder) a[0]); return null; })
        .on("activityStopped", a -> { synchronized (Activities.class) { Record r = of(a[0]); if (r != null) r.state = (Bundle) a[1]; } return null; })
        .on("activityDestroyed", a -> { synchronized (Activities.class) { stack.remove(of(a[0])); } return null; })
        .on("finishActivity", a -> finish((IBinder) a[0], (Integer) a[1], (Intent) a[2]))
        .on("finishActivityAffinity", a -> finish((IBinder) a[0], 0, null))
        .on("moveActivityTaskToBack", a -> { synchronized (Activities.class) { Record r = of(a[0]); if (r != null && r.resumed) { r.resumed = false; r.back = true; send(new PauseActivityItem(r.token)); leave(r); } } return true; })
        .on("onBackPressed", a -> { ((IRequestFinishCallback) a[1]).requestFinish(); return null; })
        .on("getTaskForActivity", a -> { Record r = of(a[0]); return r == null ? -1 : r.task; })
        .on("isTopOfTask", a -> { Record t = top(); return t != null && t.token == a[0]; })
        .on("convertToTranslucent", a -> { synchronized (Activities.class) { Record r = of(a[0]); if (r == null) return false; r.covers = false; seen(); } return true; })
        .on("convertFromTranslucent", a -> { synchronized (Activities.class) { Record r = of(a[0]); if (r == null) return false; r.covers = true; seen(); } return true; })
        .on("willActivityBeVisible", a -> true)
        .on("getCallingPackage", a -> { Record r = of(a[0]); return r == null || r.caller == null ? null : r.caller.info.packageName; })
        .on("getCallingActivity", a -> { Record r = of(a[0]); return r == null || r.caller == null ? null : new ComponentName(r.caller.info.packageName, r.caller.info.name); })
        .on("getRequestedOrientation", a -> -1)
        .on("getLaunchedFromPackage", a -> Packages.all.keySet().iterator().next());

    static Fake service() {
        Fake.Answer start = a -> start((Intent) a[3], (String) a[4], (IBinder) a[5], (String) a[6], (Integer) a[7], (Bundle) a[10]);
        return new Fake(IActivityTaskManager.class).on("getActivityClientController", a -> controller.proxy)
            .on("startActivity", start).on("startActivityAsUser", start)
            .on("startActivities", a -> { int r = 0; for (Intent i : (Intent[]) a[3]) r = start(i, null, null, null, -1, null); return r; });
    }
}
