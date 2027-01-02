package kova;

import android.content.ComponentName;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.*;
import android.content.pm.pkg.FrameworkPackageUserState;
import java.io.File;
import java.util.*;

/** What the package manager knows: the app and its tests, read by the framework's own parser. */
final class Packages {
    static final Map<String, PackageParser.Package> all = new LinkedHashMap<>();
    static final int UID = android.os.Process.myUid();

    static PackageParser.Package install(String apk) throws Exception {
        PackageParser.Package p = new PackageParser().parsePackage(new File(apk), 0, false);
        PackageParser.collectCertificates(p, true);
        ApplicationInfo i = p.applicationInfo;
        if (i.processName == null) i.processName = p.packageName; if (i.taskAffinity == null) i.taskAffinity = p.packageName;
        i.uid = UID; i.sourceDir = i.publicSourceDir = apk; i.primaryCpuAbi = "x86_64"; i.enabled = true;
        i.nativeLibraryRootDir = i.nativeLibraryDir = new File(apk).getParent() + "/lib/x86_64"; i.nativeLibraryRootRequiresIsa = true;
        i.flags |= ApplicationInfo.FLAG_INSTALLED | ApplicationInfo.FLAG_HAS_CODE;
        i.dataDir = i.credentialProtectedDataDir = "/data/user/0/" + p.packageName; i.deviceProtectedDataDir = "/data/user_de/0/" + p.packageName;
        if (p.usesLibraries != null) { // android.test.runner and friends lie beside the framework
            List<String> files = new ArrayList<>(); List<SharedLibraryInfo> infos = new ArrayList<>();
            for (Object name : p.usesLibraries) add((String) name, files, infos);
            if (p.usesOptionalLibraries != null) for (Object name : p.usesOptionalLibraries) add((String) name, files, infos);
            i.sharedLibraryFiles = files.toArray(new String[0]); i.sharedLibraryInfos = infos;
        }
        for (String d : new String[] {"", "/cache", "/code_cache", "/files"}) { new File(i.dataDir + d).mkdirs(); new File(i.deviceProtectedDataDir + d).mkdirs(); }
        all.put(p.packageName, p);
        return p;
    }

    private static void add(String name, List<String> files, List<SharedLibraryInfo> infos) {
        File f = new File("/system/framework/" + name + ".jar");
        if (f.exists() && !files.contains(f.getPath())) files.add(f.getPath());
        if (name.equals("android.test.runner")) for (String n : new String[] {"android.test.base", "android.test.mock"}) add(n, files, infos);      // what it needs itself (/system/etc/permissions)
    }

    /** What lies before the tests' APK in the class path, in the order LoadedApk gives it: install.sh compiles for that. */
    static String path(PackageParser.Package app, PackageParser.Package tests) {
        LinkedList<String> l = new LinkedList<>(); String[] a = app.applicationInfo.sharedLibraryFiles, t = tests.applicationInfo.sharedLibraryFiles;
        if (a != null) l.addAll(Arrays.asList(a)); if (t != null && !app.packageName.equals(tests.packageName)) for (String f : t) if (!l.contains(f)) l.addFirst(f);
        return String.join(":", l);
    }

    /** The app's, the tests', or one of the system's that an app may meet. */
    private static PackageParser.Package named(String name) { PackageParser.Package p = all.get(name); return p != null ? p : Web.named(name); }
    static ApplicationInfo application(String name) {
        PackageParser.Package p = named(name); return p == null ? null : PackageParser.generateApplicationInfo(p, FLAGS, FrameworkPackageUserState.DEFAULT, 0);
    }
    static final int FLAGS = PackageManager.GET_META_DATA | PackageManager.GET_SHARED_LIBRARY_FILES;

    static PackageInfo info(String name, long flags) {
        PackageParser.Package p = named(name); if (p == null) return null;
        Set<String> granted = new HashSet<>(p.requestedPermissions);
        PackageInfo i = PackageParser.generatePackageInfo(p, new int[0], (int) flags | FLAGS, 1, 1, granted, FrameworkPackageUserState.DEFAULT, 0);
        return i;
    }

    static ComponentInfo component(Collection<?> list, ComponentName c) {
        for (Object o : list) {
            PackageParser.Component x = (PackageParser.Component) o;
            if (x.className.equals(c.getClassName())) return info(x);
        }
        return null;
    }
    static ComponentInfo info(PackageParser.Component x) {
        ComponentInfo i = x instanceof PackageParser.Activity ? new ActivityInfo(((PackageParser.Activity) x).info)
            : x instanceof PackageParser.Service ? new ServiceInfo(((PackageParser.Service) x).info) : new ProviderInfo(((PackageParser.Provider) x).info);
        i.applicationInfo = application(i.packageName); i.metaData = x.metaData; if (i.processName == null) i.processName = i.applicationInfo.processName;
        return i;
    }
    static ActivityInfo activity(ComponentName c) {
        PackageParser.Package p = c == null ? null : all.get(c.getPackageName()); return p == null ? null : (ActivityInfo) component(p.activities, c);
    }
    interface Part { Collection<?> of(PackageParser.Package p); }

    static ComponentInfo find(Part part, ComponentName c) { PackageParser.Package p = all.get(c.getPackageName()); return p == null ? null : component(part.of(p), c); }

    static List<ResolveInfo> query(Part part, Intent intent, String type) {
        List<ResolveInfo> r = new ArrayList<>();
        if (intent.getSelector() != null) intent = intent.getSelector();
        for (PackageParser.Package p : all.values()) {
            if (intent.getComponent() != null ? !intent.getComponent().getPackageName().equals(p.packageName) : intent.getPackage() != null && !intent.getPackage().equals(p.packageName)) continue;
            for (Object o : part.of(p)) {
                PackageParser.Component x = (PackageParser.Component) o; IntentFilter match = null; boolean hit = false;
                if (intent.getComponent() != null) hit = x.className.equals(intent.getComponent().getClassName());
                else for (Object f : x.intents)
                    if (((IntentFilter) f).match(intent.getAction(), type, intent.getScheme(), intent.getData(), intent.getCategories(), "kova") >= 0) { hit = true; match = (IntentFilter) f; break; }
                if (!hit) continue;
                ResolveInfo i = new ResolveInfo(); ComponentInfo c = info(x);
                if (c instanceof ActivityInfo) i.activityInfo = (ActivityInfo) c; else if (c instanceof ServiceInfo) i.serviceInfo = (ServiceInfo) c; else i.providerInfo = (ProviderInfo) c;
                i.filter = match; i.isDefault = true; i.match = IntentFilter.MATCH_CATEGORY_EMPTY; r.add(i);
            }
        }
        if (r.isEmpty() && part == ACTIVITIES && intent.getComponent() == null && Intent.ACTION_CHOOSER.equals(intent.getAction())) { ResolveInfo i = new ResolveInfo(); i.activityInfo = SHARE; r.add(i); }
        return r;
    }
    /** The system's screen with the apps to share with: every Android has it. */
    static final ActivityInfo SHARE = new ActivityInfo(); static { SHARE.packageName = "com.android.intentresolver"; SHARE.name = "com.android.intentresolver.ChooserActivity"; SHARE.exported = true; SHARE.applicationInfo = new ApplicationInfo(); SHARE.applicationInfo.packageName = SHARE.packageName; }

    static final Part ACTIVITIES = p -> p.activities, SERVICES = p -> p.services, RECEIVERS = p -> p.receivers, PROVIDERS = p -> p.providers;

    static ProviderInfo provider(String authority) {
        for (PackageParser.Package p : all.values()) for (Object o : p.providers) {
            PackageParser.Provider x = (PackageParser.Provider) o;
            if (x.info.authority != null && Arrays.asList(x.info.authority.split(";")).contains(authority)) return (ProviderInfo) info(x);
        }
        return null;
    }

    static ParceledListSlice slice(List<?> l) { return new ParceledListSlice(l); }
    private static ResolveInfo first(List<ResolveInfo> l) { return l.isEmpty() ? null : l.get(0); }

    static Fake service() {
        return new Fake(IPackageManager.class)
            .on("getApplicationInfo", a -> application((String) a[0]))
            .on("getPackageInfo", a -> info((String) a[0], (Long) a[1]))
            .on("getPackageInfoVersioned", a -> info(((VersionedPackage) a[0]).getPackageName(), (Long) a[1]))
            .on("getActivityInfo", a -> activity((ComponentName) a[0]))
            .on("getReceiverInfo", a -> find(RECEIVERS, (ComponentName) a[0]))
            .on("getServiceInfo", a -> find(SERVICES, (ComponentName) a[0]))
            .on("getProviderInfo", a -> find(PROVIDERS, (ComponentName) a[0]))
            .on("resolveContentProvider", a -> provider((String) a[0]))
            .on("queryIntentActivities", a -> slice(query(ACTIVITIES, (Intent) a[0], (String) a[1])))
            .on("queryIntentServices", a -> slice(query(SERVICES, (Intent) a[0], (String) a[1])))
            .on("queryIntentReceivers", a -> slice(query(RECEIVERS, (Intent) a[0], (String) a[1])))
            .on("queryIntentContentProviders", a -> slice(query(PROVIDERS, (Intent) a[0], (String) a[1])))
            .on("resolveIntent", a -> first(query(ACTIVITIES, (Intent) a[0], (String) a[1])))
            .on("resolveService", a -> first(query(SERVICES, (Intent) a[0], (String) a[1])))
            .on("getInstrumentationInfoAsUser", a -> {
                ComponentName c = (ComponentName) a[0];
                for (Object o : all.get(c.getPackageName()).instrumentation) {
                    PackageParser.Instrumentation x = (PackageParser.Instrumentation) o;
                    if (!x.className.equals(c.getClassName())) continue;
                    ApplicationInfo app = application(c.getPackageName()); InstrumentationInfo i = new InstrumentationInfo(x.info); i.metaData = x.metaData;
                    i.sourceDir = i.publicSourceDir = app.sourceDir; i.dataDir = app.dataDir; i.credentialProtectedDataDir = app.dataDir;
                    i.deviceProtectedDataDir = app.deviceProtectedDataDir; i.nativeLibraryDir = app.nativeLibraryDir; i.primaryCpuAbi = app.primaryCpuAbi;
                    return i;
                }
                return null;
            })
            .on("getPackagesForUid", a -> all.keySet().toArray(new String[0]))
            .on("getNameForUid", a -> all.keySet().iterator().next())
            .on("getPackageUid", a -> all.containsKey(a[0]) ? UID : -1)
            .on("getTargetSdkVersion", a -> all.get(a[0]).applicationInfo.targetSdkVersion)
            .on("hasSystemFeature", a -> Arrays.asList("android.hardware.touchscreen", "android.hardware.microphone", "android.software.input_methods", "android.software.activities_on_secondary_displays").contains(a[0]) || "android.software.webview".equals(a[0]) && Web.there())
            .on("isPackageAvailable", a -> all.containsKey(a[0]));
    }
}
