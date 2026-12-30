package kova;

import android.net.*;
import android.os.*;
import java.util.*;

/** One Wi-Fi: the machine's own sockets are what is behind it. Airplane mode takes it away and brings back another. */
final class Net {
    static Network wifi = new Network(100); static boolean up = true;
    private static final class Asked { NetworkRequest what; Messenger to; }
    private static final List<Asked> asked = new ArrayList<>(); private static int available, lost;
    static NetworkCapabilities can() {
        NetworkCapabilities c = new NetworkCapabilities(); c.addTransportType(NetworkCapabilities.TRANSPORT_WIFI);
        for (int x : new int[] {NetworkCapabilities.NET_CAPABILITY_INTERNET, NetworkCapabilities.NET_CAPABILITY_VALIDATED, NetworkCapabilities.NET_CAPABILITY_NOT_METERED, NetworkCapabilities.NET_CAPABILITY_NOT_ROAMING, NetworkCapabilities.NET_CAPABILITY_NOT_SUSPENDED, NetworkCapabilities.NET_CAPABILITY_FOREGROUND}) c.addCapability(x);
        return c;
    }
    static NetworkInfo info() { NetworkInfo i = new NetworkInfo(1, 0, "WIFI", ""); i.setDetailedState(NetworkInfo.DetailedState.CONNECTED, null, null); return i; }

    private static int ids = 1;
    private static NetworkRequest tell(NetworkCapabilities wanted, Messenger to, NetworkRequest.Type type, int code) throws RemoteException {
        NetworkRequest r; synchronized (Net.class) { r = new NetworkRequest(wanted == null ? can() : wanted, -1, ids++, type); }
        if (to != null && (wanted == null || wanted.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) || !wanted.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR) && !wanted.hasTransport(NetworkCapabilities.TRANSPORT_VPN))) {
            Asked x = new Asked(); x.what = r; x.to = to; synchronized (asked) { asked.add(x); } if (up) say(x, code);
        }
        return r;
    }

    private static void say(Asked x, int code) throws RemoteException {
        Bundle b = new Bundle(); b.putParcelable("NetworkRequest", x.what); b.putParcelable("Network", wifi); b.putParcelable("NetworkCapabilities", can()); b.putParcelable("LinkProperties", new LinkProperties());
        Message m = Message.obtain(); m.what = code; m.setData(b); x.to.send(m);
    }
    private static final int[] turn = {0};
    /** Gone at once; back, as another network, once the device has found it again. */
    static void airplane(boolean on) throws RemoteException {
        if (on == "1".equals(Device.values.get("airplane_mode_on"))) return;
        Device.set("global", "airplane_mode_on", on ? "1" : "0"); Messages.broadcast(new android.content.Intent(android.content.Intent.ACTION_AIRPLANE_MODE_CHANGED).putExtra("state", on));
        int mine; synchronized (turn) { mine = ++turn[0]; }
        Device.system(on ? LOST_MS : FOUND_MS, () -> { synchronized (turn) { if (mine != turn[0] || up == !on) return; if (!on) wifi = new Network(wifi.getNetId() + 1); up = !on; }
            List<Asked> now; synchronized (asked) { now = new ArrayList<>(asked); } for (Asked x : now) say(x, on ? lost : available); Messages.broadcast(new android.content.Intent(ConnectivityManager.CONNECTIVITY_ACTION)); });
    }
    private static final int LOST_MS = 100, FOUND_MS = 3_000;

    static Fake service() throws Exception {
        java.lang.reflect.Field f = ConnectivityManager.class.getDeclaredField("CALLBACK_AVAILABLE"); f.setAccessible(true); available = f.getInt(null); f = ConnectivityManager.class.getDeclaredField("CALLBACK_LOST"); f.setAccessible(true); lost = f.getInt(null);
        return new Fake(Class.forName("android.net.IConnectivityManager"))
            .on("getActiveNetwork", a -> up ? wifi : null).on("getActiveNetworkForUid", a -> up ? wifi : null).on("getAllNetworks", a -> up ? new Network[] {wifi} : new Network[0])
            .on("releaseNetworkRequest", a -> { synchronized (asked) { asked.removeIf(x -> x.what.requestId == ((NetworkRequest) a[0]).requestId); } return null; })
            .on("setAirplaneMode", a -> { airplane((Boolean) a[0]); return null; })
            .on("getActiveNetworkInfo", a -> up ? info() : null).on("getActiveNetworkInfoForUid", a -> up ? info() : null).on("getNetworkInfoForUid", a -> up ? info() : null).on("getNetworkInfo", a -> up && (Integer) a[0] == 1 ? info() : null).on("getAllNetworkInfo", a -> up ? new NetworkInfo[] {info()} : new NetworkInfo[0])
            .on("getNetworkCapabilities", a -> up && wifi.equals(a[0]) ? can() : null).on("getLinkProperties", a -> up ? new LinkProperties() : null).on("getActiveLinkProperties", a -> up ? new LinkProperties() : null)
            .on("isActiveNetworkMetered", a -> false)
            .on("requestNetwork", a -> tell((NetworkCapabilities) a[1], (Messenger) a[3], (Integer) a[2] >= 0 ? NetworkRequest.Type.values()[(Integer) a[2]] : NetworkRequest.Type.REQUEST, available))
            .on("listenForNetwork", a -> tell((NetworkCapabilities) a[0], (Messenger) a[1], NetworkRequest.Type.LISTEN, available));
    }
}
