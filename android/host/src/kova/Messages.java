package kova;

import android.app.*;
import android.content.*;
import android.content.pm.*;
import android.content.res.CompatibilityInfo;
import android.os.*;
import java.util.*;

/** Broadcasts and services of the app itself. */
final class Messages {
    private static final class Listener { IIntentReceiver to; IntentFilter filter; }
    private static final List<Listener> listeners = new ArrayList<>();
    private static final class Running { final IBinder token = new Binder(); ServiceInfo info; int starts; IBinder binder; boolean asked, bound; final Set<IServiceConnection> clients = new LinkedHashSet<>(); }
    private static final Map<String, Running> services = new LinkedHashMap<>();

    static synchronized Object listen(Object[] a) {
        Listener l = new Listener(); l.to = (IIntentReceiver) a[4]; l.filter = (IntentFilter) a[5];
        if (l.to != null) listeners.add(l);
        if (l.filter != null && l.filter.hasAction(Intent.ACTION_BATTERY_CHANGED)) {
            Intent i = new Intent(Intent.ACTION_BATTERY_CHANGED); i.putExtra("level", 80); i.putExtra("scale", 100); i.putExtra("status", 3); i.putExtra("plugged", 0); return i;
        }
        return null;
    }
    static synchronized Object unlisten(Object to) { listeners.removeIf(l -> l.to.asBinder() == ((IIntentReceiver) to).asBinder()); return null; }

    /** From the system, to whoever listens. */
    static void broadcast(Intent i) throws RemoteException { send(new Object[] {null, null, i, null, null, 0, null, null}); }

    static Object send(Object[] a) throws RemoteException {
        Intent intent = (Intent) a[2]; IIntentReceiver last = (IIntentReceiver) a[4]; int code = (Integer) a[5]; String data = (String) a[6]; Bundle extras = (Bundle) a[7];
        List<Listener> now; synchronized (Messages.class) { now = new ArrayList<>(listeners); }
        if (intent.getComponent() == null) for (Listener l : now)
            if (l.filter.match(intent.getAction(), (String) a[3], intent.getScheme(), intent.getData(), intent.getCategories(), "kova") >= 0) l.to.performReceive(new Intent(intent), code, data, extras, false, false, 0);
        if (intent.getComponent() != null || intent.getPackage() != null) for (ResolveInfo r : Packages.query(Packages.RECEIVERS, intent, (String) a[3])) {
            Intent i = new Intent(intent); i.setComponent(new ComponentName(r.activityInfo.packageName, r.activityInfo.name));
            Device.thread.scheduleReceiver(i, r.activityInfo, CompatibilityInfo.DEFAULT_COMPATIBILITY_INFO, code, data, extras, false, true, 0, ActivityManager.PROCESS_STATE_RECEIVER, Packages.UID, r.activityInfo.packageName);
        }
        if (last != null) last.performReceive(intent, code, data, extras, false, false, 0);
        return 0;
    }

    private static final class Watch { android.net.Uri uri; boolean below; android.database.IContentObserver to; }
    private static final List<Watch> watches = new ArrayList<>();
    static void changed(android.net.Uri[] uris, boolean self) {
        List<Watch> now; synchronized (watches) { now = new ArrayList<>(watches); }
        for (Watch w : now) for (android.net.Uri u : uris) if (u.equals(w.uri) || u.toString().startsWith(w.uri + (w.below ? "/" : "\0")) || w.uri.toString().startsWith(u + "/"))
            { w.to.onChangeEtc(self, new android.net.Uri[] {u}, 0, 0); break; }
    }
    static Fake content() {
        return new Fake(IContentService.class)
            .on("registerContentObserver", a -> { Watch w = new Watch(); w.uri = (android.net.Uri) a[0]; w.below = (Boolean) a[1]; w.to = (android.database.IContentObserver) a[2]; synchronized (watches) { watches.add(w); } return null; })
            .on("unregisterContentObserver", a -> { synchronized (watches) { watches.removeIf(w -> w.to.asBinder() == ((android.database.IContentObserver) a[0]).asBinder()); } return null; })
            .on("notifyChange", a -> { changed((android.net.Uri[]) a[0], false); return null; });
    }

    private static Running running(Intent intent) throws RemoteException {
        List<ResolveInfo> l = Packages.query(Packages.SERVICES, intent, null); if (l.isEmpty()) return null;
        ServiceInfo info = l.get(0).serviceInfo; Running r = services.get(info.name);
        if (r == null) {
            services.put(info.name, r = new Running()); r.info = info;
            Device.thread.scheduleCreateService(r.token, info, CompatibilityInfo.DEFAULT_COMPATIBILITY_INFO, ActivityManager.PROCESS_STATE_FOREGROUND_SERVICE);
        }
        return r;
    }
    private static Running of(Object token) { for (Running r : services.values()) if (r.token == token) return r; return null; }

    static synchronized ComponentName start(Intent intent) throws RemoteException {
        Running r = running(intent); if (r == null) return null;
        Device.thread.scheduleServiceArgs(r.token, new ParceledListSlice(new ArrayList<Object>(Collections.singletonList(new ServiceStartArgs(false, ++r.starts, 0, intent)))));
        return new ComponentName(r.info.packageName, r.info.name);
    }

    static synchronized int bind(Intent intent, IServiceConnection client) throws RemoteException {
        Running r = running(intent); if (r == null) return 0;
        r.clients.add(client);
        if (r.binder != null) client.connected(new ComponentName(r.info.packageName, r.info.name), r.binder, false);
        else if (!r.asked) { r.asked = true; Device.thread.scheduleBindService(r.token, intent, false, ActivityManager.PROCESS_STATE_FOREGROUND_SERVICE, 1); }
        return 1;
    }

    static synchronized Object publish(Object token, IBinder binder) throws RemoteException {
        Running r = of(token); if (r == null) return null;
        r.binder = binder; for (IServiceConnection c : r.clients) c.connected(new ComponentName(r.info.packageName, r.info.name), binder, false);
        return null;
    }

    static synchronized boolean stop(Running r) throws RemoteException { if (r == null) return false; services.remove(r.info.name); Device.thread.scheduleStopService(r.token); return true; }

    static void answer(Fake f) {
        f.on("registerReceiverWithFeature", Messages::listen).on("unregisterReceiver", a -> unlisten(a[0])).on("broadcastIntentWithFeature", Messages::send)
            .on("startService", a -> start((Intent) a[1]))
            .on("bindServiceInstance", a -> bind((Intent) a[2], (IServiceConnection) a[4])).on("bindService", a -> bind((Intent) a[2], (IServiceConnection) a[4]))
            .on("unbindService", a -> { synchronized (Messages.class) { for (Running r : new ArrayList<>(services.values())) if (r.clients.removeIf(c -> c.asBinder() == ((IServiceConnection) a[0]).asBinder()) && r.clients.isEmpty() && r.starts == 0) stop(r); } return true; })
            .on("publishService", a -> publish(a[0], (IBinder) a[2]))
            .on("stopService", a -> { synchronized (Messages.class) { List<ResolveInfo> l = Packages.query(Packages.SERVICES, (Intent) a[1], null); return l.isEmpty() ? 0 : stop(services.get(l.get(0).serviceInfo.name)) ? 1 : 0; } })
            .on("stopServiceToken", a -> { synchronized (Messages.class) { Running r = of(a[1]); return r != null && ((Integer) a[2] < 0 || (Integer) a[2] == r.starts) && stop(r); } });
    }
}
