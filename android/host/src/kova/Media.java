package kova;

import android.content.ContentProvider;
import android.content.ContentResolver;
import android.content.ContentUris;
import android.content.ContentValues;
import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.ProviderInfo;
import android.database.Cursor;
import android.database.DatabaseUtils;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteQueryBuilder;
import android.graphics.BitmapFactory;
import android.net.Uri;
import android.os.Bundle;
import android.os.FileUtils;
import android.os.ParcelFileDescriptor;
import android.webkit.MimeTypeMap;
import java.io.File;
import java.io.FileNotFoundException;
import java.util.Arrays;
import java.util.List;
import java.util.Locale;

/** MediaStore: what an app puts there and finds again, on a shared storage that is empty as the device starts. */
final class Media extends ContentProvider {
    private static final String ROOT = "/storage/emulated/0/"; private static final int EXCLUDE = 2, ONLY = 3;
    private static ContentProvider one;
    static synchronized ContentProvider one(Context c) {
        if (one == null) { ProviderInfo i = new ProviderInfo(); i.authority = "media"; i.name = "MediaProvider"; i.packageName = "com.google.android.providers.media.module"; i.exported = true; i.applicationInfo = new ApplicationInfo(); i.applicationInfo.packageName = i.packageName; i.applicationInfo.uid = android.os.Process.myUid(); one = new Media(); one.attachInfo(c, i); }
        return one;
    }

    private SQLiteDatabase files; private long generation;
    @Override public boolean onCreate() {
        files = SQLiteDatabase.create(null);
        files.execSQL("create table files (_id integer primary key autoincrement, _data text, _display_name text, title text, _size integer, mime_type text, media_type integer default 0, relative_path text, volume_name text default 'external_primary', "
            + "date_added integer, date_modified integer, datetaken integer, date_expires integer, is_pending integer default 0, is_trashed integer default 0, is_favorite integer default 0, is_download integer default 0, is_drm integer default 0, owner_package_name text, "
            + "bucket_id integer, bucket_display_name text, width integer, height integer, resolution text, orientation integer, duration integer, bitrate integer, capture_framerate real, artist text, album text, album_artist text, author text, composer text, genre text, track integer, year integer, "
            + "is_music integer, is_ringtone integer, is_alarm integer, is_notification integer, is_podcast integer, is_audiobook integer, is_recording integer, description text, language text, category text, tags text, document_id text, original_document_id text, instance_id text, referer_uri text, download_uri text, "
            + "xmp blob, generation_added integer, generation_modified integer, color_standard integer, color_transfer integer, color_range integer, num_tracks integer, writer text, parent integer, format integer, isprivate integer, _user_id integer default 0)");
        return true;
    }

    /** One of the collections: what may be in it, where, and as what when nobody says. */
    private enum Of {
        IMAGES("image/", "Pictures", "image/jpeg", "media_type = 1", "DCIM", "Pictures"), VIDEO("video/", "Movies", "video/mp4", "media_type = 3", "DCIM", "Movies", "Pictures"),
        AUDIO("audio/", "Music", "audio/mpeg", "media_type = 2", "Alarms", "Audiobooks", "Music", "Notifications", "Podcasts", "Recordings", "Ringtones"), DOWNLOADS("", "Download", "application/octet-stream", "is_download = 1", "Download"), FILES("", "Download", "application/octet-stream", "1", "Download", "Documents");
        final String type, folder, plain, where; final List<String> folders;
        Of(String type, String folder, String plain, String where, String... folders) { this.type = type; this.folder = folder; this.plain = plain; this.where = where; this.folders = Arrays.asList(folders); }
    }
    private static Of of(Uri u) {
        List<String> p = u.getPathSegments(); String what = p.size() < 2 ? "" : p.get(1), then = p.size() < 3 ? "" : p.get(2);
        if (!p.isEmpty() && p.get(0).startsWith("external")) switch (what) {
            case "images": if (then.equals("media")) return Of.IMAGES; break; case "video": if (then.equals("media")) return Of.VIDEO; break; case "audio": if (then.equals("media")) return Of.AUDIO; break;
            case "downloads": return Of.DOWNLOADS; case "file": return Of.FILES;
        }
        throw new IllegalArgumentException("kova: the MediaStore here has no " + u);
    }
    private static long id(Uri u) { List<String> p = u.getPathSegments(); int at = of(u) == Of.DOWNLOADS || of(u) == Of.FILES ? 2 : 3; return p.size() > at ? Long.parseLong(p.get(at)) : -1; }
    private static String where(Uri u) { return of(u).where + (id(u) < 0 ? "" : " and _id = " + id(u)); }

    private static String type(String name) { int dot = name.lastIndexOf('.'); return dot < 0 ? null : MimeTypeMap.getSingleton().getMimeTypeFromExtension(name.substring(dot + 1).toLowerCase(Locale.ROOT)); }
    private static int kind(String type) { return type.startsWith("image/") ? 1 : type.startsWith("audio/") ? 2 : type.startsWith("video/") ? 3 : type.startsWith("text/") || type.equals("application/pdf") ? 6 : 0; }

    /** Where it lies, by its folder, its name and whether it is still to come; a name that is taken gets a number. */
    private static void place(ContentValues v, Of of, Uri u, File now) {
        String folder = v.getAsString("relative_path"), type = v.getAsString("mime_type"), name = FileUtils.buildValidFatFilename(v.getAsString("_display_name"));
        folder = String.join("/", Arrays.stream(folder.split("/")).filter(s -> !s.isEmpty() && !s.equals("..")).map(FileUtils::buildValidFatFilename).toArray(String[]::new)) + "/"; String first = folder.substring(0, folder.indexOf('/'));
        if (!of.folders.contains(first)) throw new IllegalArgumentException("Primary directory " + first + " not allowed for " + u + "; allowed directories are " + of.folders);
        boolean pending = v.getAsInteger("is_pending") == 1; File in = new File(ROOT, folder), to; in.mkdirs();
        to = now != null && new File(in, name).equals(now) ? now : FileUtils.buildUniqueFile(in, type, name);
        v.put("_display_name", to.getName()); v.put("relative_path", folder); int dot = to.getName().lastIndexOf('.'); v.put("title", dot > 0 ? to.getName().substring(0, dot) : to.getName());
        String bucket = in.getPath(); v.put("bucket_id", bucket.toLowerCase(Locale.ROOT).hashCode()); v.put("bucket_display_name", in.getName());
        if (pending) { long until = System.currentTimeMillis() / 1000 + 7 * 24 * 3600; v.put("date_expires", until); to = new File(in, ".pending-" + until + "-" + to.getName()); } else v.putNull("date_expires");
        if (now != null && !now.equals(to) && now.exists() && !now.renameTo(to)) throw new IllegalStateException("not moved to " + to); v.put("_data", to.getPath());
    }
    /** What its file says by now: nobody tells when an app is done with one that it wrote to. */
    private void look() {
        try (Cursor c = files.query("files", new String[] {"_id", "_data", "_size", "media_type", "is_pending", "width"}, null, null, null, null, null)) {
            while (c.moveToNext()) {
                File f = new File(c.getString(1)); if (!f.exists() || c.getLong(2) == f.length() && !c.isNull(2)) continue;
                ContentValues v = new ContentValues(); v.put("_size", f.length()); v.put("date_modified", f.lastModified() / 1000);
                if (c.getInt(3) == 1 && c.getInt(4) == 0) { BitmapFactory.Options o = new BitmapFactory.Options(); o.inJustDecodeBounds = true; BitmapFactory.decodeFile(f.getPath(), o); if (o.outWidth > 0) { v.put("width", o.outWidth); v.put("height", o.outHeight); v.put("resolution", o.outWidth + "×" + o.outHeight); } }
                files.update("files", v, "_id = " + c.getLong(0), null);
            }
        }
    }

    @Override public synchronized Uri insert(Uri u, ContentValues given) {
        Of of = of(u); ContentValues v = given == null ? new ContentValues() : new ContentValues(given); String name = v.getAsString("_display_name"), type = v.getAsString("mime_type"), owner = getCallingPackage(); long now = System.currentTimeMillis();
        for (String s : new String[] {"_id", "_data", "_size", "media_type", "owner_package_name"}) v.remove(s);
        if (type == null) type = name == null || type(name) == null ? of.plain : type(name); if (name == null) name = "" + now;
        if (!type.startsWith(of.type)) throw new IllegalArgumentException("MIME type " + type + " cannot be inserted into " + u + "; expected MIME type under " + of.type + "*");
        v.put("_display_name", name); v.put("mime_type", type); v.put("media_type", kind(type)); if (v.getAsString("relative_path") == null) v.put("relative_path", of.folder); if (v.getAsInteger("is_pending") == null) v.put("is_pending", 0);
        place(v, of, u, null); v.put("is_download", v.getAsString("relative_path").startsWith("Download/") ? 1 : 0); v.put("owner_package_name", owner); v.put("date_added", now / 1000); v.put("date_modified", now / 1000); v.put("generation_added", ++generation); v.put("generation_modified", generation);
        try { new File(v.getAsString("_data")).createNewFile(); } catch (java.io.IOException e) { throw new IllegalStateException(e); }
        Uri it = ContentUris.withAppendedId(id(u) < 0 ? u : Uri.withAppendedPath(u, ".."), files.insertOrThrow("files", null, v)); changed(it); return it;
    }
    @Override public int update(Uri u, ContentValues given, Bundle how) { return update(u, given, how == null ? null : how.getString(ContentResolver.QUERY_ARG_SQL_SELECTION), how == null ? null : how.getStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS)); }
    @Override public synchronized int update(Uri u, ContentValues given, String where, String[] with) {
        int n = 0;
        try (Cursor c = files.query("files", null, DatabaseUtils.concatenateWhere(where(u), where), with, null, null, null)) {
            for (; c.moveToNext(); n++) {
                ContentValues v = new ContentValues(); DatabaseUtils.cursorRowToContentValues(c, v); long id = v.getAsLong("_id"); File was = new File(v.getAsString("_data")); v.putAll(given); v.remove("_id"); if (v.getAsInteger("is_pending") == null) v.put("is_pending", 0);
                place(v, of(u), u, was); v.put("media_type", kind(v.getAsString("mime_type"))); v.putNull("_size"); v.put("generation_modified", ++generation); files.update("files", v, "_id = " + id, null);
            }
        }
        if (n > 0) changed(u); return n;
    }
    @Override public int delete(Uri u, Bundle how) { return delete(u, how == null ? null : how.getString(ContentResolver.QUERY_ARG_SQL_SELECTION), how == null ? null : how.getStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS)); }
    @Override public synchronized int delete(Uri u, String where, String[] with) {
        String all = DatabaseUtils.concatenateWhere(where(u), where);
        try (Cursor c = files.query("files", new String[] {"_data"}, all, with, null, null, null)) { while (c.moveToNext()) new File(c.getString(0)).delete(); }
        int n = files.delete("files", all, with); if (n > 0) changed(u); return n;
    }
    private void changed(Uri u) { getContext().getContentResolver().notifyChange(u, null); }

    @Override public Cursor query(Uri u, String[] columns, String where, String[] with, String order) { return query(u, columns, ContentResolver.createSqlQueryBundle(where, with, order), null); }
    @Override public synchronized Cursor query(Uri u, String[] columns, Bundle how, android.os.CancellationSignal signal) {
        if (how == null) how = new Bundle(); look(); SQLiteQueryBuilder b = new SQLiteQueryBuilder(); b.setTables("files"); b.appendWhere("(" + where(u) + ")");
        // Left out as long as nobody asks for them, or for the one
        for (String s : new String[] {"pending", "trashed"}) { int match = how.getInt("android:query-arg-match-" + s, id(u) < 0 ? EXCLUDE : 0); if (match == EXCLUDE || match == ONLY) b.appendWhere(" and is_" + s + " = " + (match == ONLY ? 1 : 0)); }
        if (how.getInt("android:query-arg-match-favorite") == ONLY) b.appendWhere(" and is_favorite = 1");
        String order = how.getString(ContentResolver.QUERY_ARG_SQL_SORT_ORDER), limit = how.getString(ContentResolver.QUERY_ARG_SQL_LIMIT); if (order == null && how.containsKey(ContentResolver.QUERY_ARG_SORT_COLUMNS)) order = ContentResolver.createSqlSortClause(how);
        if (how.containsKey(ContentResolver.QUERY_ARG_LIMIT)) limit = how.getInt(ContentResolver.QUERY_ARG_OFFSET) + "," + how.getInt(ContentResolver.QUERY_ARG_LIMIT);
        Cursor c = b.query(files, columns, how.getString(ContentResolver.QUERY_ARG_SQL_SELECTION), how.getStringArray(ContentResolver.QUERY_ARG_SQL_SELECTION_ARGS), how.getString(ContentResolver.QUERY_ARG_SQL_GROUP_BY), how.getString(ContentResolver.QUERY_ARG_SQL_HAVING), order, limit);
        c.setNotificationUri(getContext().getContentResolver(), u); return c;
    }

    @Override public synchronized String getType(Uri u) {
        Of of = of(u); if (id(u) < 0) return "vnd.android.cursor.dir/" + (of == Of.IMAGES ? "image" : of == Of.VIDEO ? "video" : of == Of.AUDIO ? "audio" : of == Of.DOWNLOADS ? "download" : "file");
        try (Cursor c = files.query("files", new String[] {"mime_type"}, where(u), null, null, null, null)) { return c.moveToFirst() ? c.getString(0) : null; }
    }
    /** What the method says that it throws is not in the classes that this is compiled against. */
    @SuppressWarnings("unchecked") private static <T extends Throwable> void raise(Throwable e) throws T { throw (T) e; }
    @Override public synchronized ParcelFileDescriptor openFile(Uri u, String mode) {
        try (Cursor c = files.query("files", new String[] {"_data"}, where(u), null, null, null, null)) { if (id(u) < 0 || !c.moveToFirst()) throw new FileNotFoundException("No item at " + u); return ParcelFileDescriptor.open(new File(c.getString(0)), ParcelFileDescriptor.parseMode(mode)); } catch (FileNotFoundException e) { Media.<RuntimeException>raise(e); return null; }
    }
    @Override public synchronized Bundle call(String method, String arg, Bundle extras) {
        Bundle b = new Bundle();
        switch (method) { case "get_version": b.putString("android.intent.extra.TEXT", "1:kova"); return b; case "get_generation": b.putLong("android.intent.extra.INDEX", generation); return b; default: throw new UnsupportedOperationException("kova: the MediaStore here doesn't do " + method); }
    }
}
