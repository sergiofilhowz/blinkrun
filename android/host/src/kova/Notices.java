package kova;

import android.app.*;
import android.content.pm.ParceledListSlice;
import android.service.notification.StatusBarNotification;
import java.util.*;

/** The system's notifications: what the app has up, and the channels it made. Nobody draws them. */
final class Notices {
    private static final Map<String, StatusBarNotification> up = new LinkedHashMap<>();
    private static final Map<String, NotificationChannel> channels = new LinkedHashMap<>(); private static final Map<String, NotificationChannelGroup> groups = new LinkedHashMap<>();
    private static String key(String pkg, String tag, int id) { return pkg + "|" + id + "|" + tag; }

    static synchronized void post(String pkg, String tag, int id, Notification n) {
        // As the system: with no channel, or one the person turned off, nothing comes of it
        NotificationChannel c = channels.get(n.getChannelId()); if (c == null || c.getImportance() == NotificationManager.IMPORTANCE_NONE) { android.util.Log.e("NotificationService", "No Channel found for pkg=" + pkg + ", channelId=" + n.getChannelId() + ", id=" + id); return; }
        up.remove(key(pkg, tag, id)); up.put(key(pkg, tag, id), new StatusBarNotification(pkg, pkg, id, tag, Packages.UID, android.os.Process.myPid(), n, android.os.UserHandle.of(0), null, System.currentTimeMillis()));
    }
    static synchronized void cancel(String pkg, String tag, int id) { up.remove(key(pkg, tag, id)); }
    private static synchronized ParceledListSlice list(Collection<?> l) { return new ParceledListSlice(new ArrayList<Object>(l)); }

    static Fake service() {
        return new Fake(INotificationManager.class)
            .on("areNotificationsEnabled", a -> true).on("areNotificationsEnabledForPackage", a -> true).on("canShowBadge", a -> true).on("getPackageImportance", a -> NotificationManager.IMPORTANCE_DEFAULT)
            .on("enqueueNotificationWithTag", a -> { post((String) a[0], (String) a[2], (Integer) a[3], (Notification) a[4]); return null; })
            .on("cancelNotificationWithTag", a -> { cancel((String) a[0], (String) a[2], (Integer) a[3]); return null; })
            .on("cancelAllNotifications", a -> { synchronized (Notices.class) { up.values().removeIf(n -> n.getPackageName().equals(a[0]) && (n.getNotification().flags & Notification.FLAG_FOREGROUND_SERVICE) == 0); } return null; })
            .on("getAppActiveNotifications", a -> list(up.values()))
            .on("createNotificationChannels", a -> { synchronized (Notices.class) { for (Object c : ((ParceledListSlice) a[1]).getList()) { NotificationChannel n = (NotificationChannel) c, was = channels.get(n.getId()); if (was == null) channels.put(n.getId(), n); else { was.setName(n.getName()); was.setDescription(n.getDescription()); } } } return null; })
            .on("createNotificationChannelGroups", a -> { synchronized (Notices.class) { for (Object g : ((ParceledListSlice) a[1]).getList()) groups.put(((NotificationChannelGroup) g).getId(), (NotificationChannelGroup) g); } return null; })
            .on("getNotificationChannel", a -> { synchronized (Notices.class) { return channels.get((String) a[3]); } })
            .on("getConversationNotificationChannel", a -> { synchronized (Notices.class) { return channels.get((String) a[3]); } })
            .on("getNotificationChannels", a -> list(channels.values())).on("getNotificationChannelGroups", a -> list(groups.values()))
            .on("getNotificationChannelGroup", a -> { synchronized (Notices.class) { return groups.get((String) a[1]); } })
            .on("deleteNotificationChannel", a -> { synchronized (Notices.class) { channels.remove((String) a[1]); up.values().removeIf(n -> a[1].equals(n.getNotification().getChannelId())); } return null; })
            .on("getZenMode", a -> 0).on("getCurrentInterruptionFilter", a -> NotificationManager.INTERRUPTION_FILTER_ALL);
    }
}
