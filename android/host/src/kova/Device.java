package kova;

import android.app.*;
import android.content.ComponentName;
import android.content.IContentProvider;
import android.content.Intent;
import android.content.pm.*;
import android.content.res.CompatibilityInfo;
import android.os.*;
import android.view.InputEvent;
import java.lang.reflect.Field;
import java.util.*;

/** A device that lives in one process: `Device app.apk tests.apk [-e key value]…` runs the tests and prints what `am instrument -r` prints. */
public final class Device {
    static String app, tests, runner; static final Bundle arguments = new Bundle(); static final Map<String, IBinder> services = new HashMap<>(); static IApplicationThread thread;
    static final long started = SystemClock.uptimeMillis();

    public static void main(String[] a) {
        try {
            app = a[0]; tests = a[1];
            for (int i = 2; i + 2 < a.length; i += 3) arguments.putString(a[i + 1], a[i + 2]);
            Natives.install(); Natives.testsFirst(); watch(); install();
            PackageParser.Package it = Packages.install(app), t = Packages.install(tests);
            if (System.getenv("KOVA_PATH") != null) { System.out.println("path " + Packages.path(it, t)); System.out.flush(); Runtime.getRuntime().halt(0); }      // install.sh asks
            runner = ((PackageParser.Instrumentation) t.instrumentation.get(0)).className;
            ActivityThread.main(new String[] {"seq=1"});
        } catch (Throwable e) { e.printStackTrace(); System.err.flush(); Runtime.getRuntime().halt(70); }
    }

    /** KOVA_STACKS=seconds: what every thread is doing by then, for a run that hangs. The seconds are those it worked or had nothing to do, not those
        other programs kept it from the processor; or as soon as the clock is stopped (KOVA_CLOCK_STOP). */
    static void watch() {
        if (System.getenv("KOVA_SAMPLE") != null) { sample(); return; }
        if (System.getenv("KOVA_MESSAGES") != null) new java.lang.Thread(() -> { while (android.os.Looper.getMainLooper() == null) Natives.realSleep(1); android.os.Looper.getMainLooper().setMessageLogging(x -> System.err.println("msg " + System.nanoTime() / 1000 + " " + x)); }).start();       // what the app's thread does, one by one
        String after = System.getenv("KOVA_STACKS"); if (after == null) return;
        java.lang.Thread t = new java.lang.Thread(() -> {
            long left = Long.parseLong(after) * 1000;
            while (left > 0 && !Natives.stopped()) {
                long from = android.os.Process.getElapsedCpuTime(); for (int i = 0; i < 50 && !Natives.stopped(); i++) Natives.realSleep(20);
                long worked = android.os.Process.getElapsedCpuTime() - from; left -= worked < 20 ? 1000 : Math.min(worked, 1000);
            }
            for (Map.Entry<java.lang.Thread, StackTraceElement[]> e : java.lang.Thread.getAllStackTraces().entrySet()) {
                StringBuilder b = new StringBuilder("stack " + e.getKey().getName() + " " + e.getKey().getState());
                int n = 0; for (StackTraceElement x : e.getValue()) if (n++ < 28) b.append("\n    ").append(x);
                System.out.println(b);
            }
            android.os.Looper.getMainLooper().dump(System.out::println, "queue ");
            System.out.flush(); Runtime.getRuntime().halt(72);
        }, "kova-watch"); t.setDaemon(true); t.start();
    }


    /** KOVA_SAMPLE=1: where the test's thread waits, looked at every 20 ms, summed at the end. */
    static final Map<String, Integer> samples = new java.util.concurrent.ConcurrentHashMap<>();
    static void sample() {
        java.lang.Thread t = new java.lang.Thread(() -> {
            for (;;) {
                SystemClock.sleep(20);
                for (Map.Entry<java.lang.Thread, StackTraceElement[]> e : java.lang.Thread.getAllStackTraces().entrySet()) {
                    if (!e.getKey().getName().startsWith(System.getenv("KOVA_SAMPLE"))) continue;
                    StringBuilder b = new StringBuilder(); int n = 0;
                    for (StackTraceElement x : e.getValue()) {
                        String c = x.getClassName(); if (c.startsWith("java.") || c.startsWith("jdk.") || c.startsWith("kotlin")) continue;
                        b.append(c.substring(c.lastIndexOf('.') + 1)).append('.').append(x.getMethodName()).append(':').append(x.getLineNumber()).append(" < "); if (++n == 9) break;
                    }
                    samples.merge(b.toString(), 1, Integer::sum);
                }
            }
        }, "kova-sample"); t.setDaemon(true); t.start();
    }

    private static android.os.Handler server;
    /** The system's side of things, on a thread of its own, some time from now: what takes a device its time takes this one the same, by its clock. */
    static synchronized void system(long ms, Automation.Work w) {
        if (server == null) { android.os.HandlerThread t = new android.os.HandlerThread("kova-system"); t.start(); server = new android.os.Handler(t.getLooper()); }
        server.postDelayed(() -> { try { w.run(); } catch (Exception e) { throw new RuntimeException(e); } }, ms);
    }

    static void put(String name, Fake f) { services.put(name, f.binder); }
    static void put(String name, String type) { try { put(name, new Fake(Class.forName(type))); } catch (ClassNotFoundException e) { System.err.println("kova: no " + type); } }

    static void install() throws Exception {
        for (String s : ("accessibility android.view.accessibility.IAccessibilityManager;account android.accounts.IAccountManager;alarm android.app.IAlarmManager;appops com.android.internal.app.IAppOpsService;"
            + "autofill android.view.autofill.IAutoFillManager;batterystats com.android.internal.app.IBatteryStats;"
            + "connectivity android.net.IConnectivityManager;content android.content.IContentService;content_capture android.view.contentcapture.IContentCaptureManager;device_policy android.app.admin.IDevicePolicyManager;"
            + "dropbox com.android.internal.os.IDropBoxManagerService;graphicsstats android.view.IGraphicsStats;input android.hardware.input.IInputManager;jobscheduler android.app.job.IJobScheduler;"
            + "launcherapps android.content.pm.ILauncherApps;locale android.app.ILocaleManager;media_router android.media.IMediaRouterService;media_session android.media.session.ISessionManager;"
            + "mount android.os.storage.IStorageManager;netpolicy android.net.INetworkPolicyManager;permissionmgr android.permission.IPermissionManager;"
            + "permission_checker android.permission.IPermissionChecker;platform_compat com.android.internal.compat.IPlatformCompat;power android.os.IPowerManager;role android.app.role.IRoleManager;"
            + "search android.app.ISearchManager;sensitive_content_protection_service android.view.ISensitiveContentProtectionManager;servicediscovery android.net.nsd.INsdManager;shortcut android.content.pm.IShortcutService;"
            + "slice android.app.slice.ISliceManager;statusbar com.android.internal.statusbar.IStatusBarService;textclassification android.service.textclassifier.ITextClassifierService;"
            + "textservices com.android.internal.textservice.ITextServicesManager;thermalservice android.os.IThermalService;trust android.app.trust.ITrustManager;uimode android.app.IUiModeManager;"
            + "uri_grants android.app.IUriGrantsManager;user android.os.IUserManager;vibrator_manager android.os.IVibratorManagerService;virtualdevice android.companion.virtual.IVirtualDeviceManager;"
            + "voiceinteraction com.android.internal.app.IVoiceInteractionManagerService;wallpaper android.app.IWallpaperManager;webviewupdate android.webkit.IWebViewUpdateService;wifi android.net.wifi.IWifiManager;"
            + "window_token android.window.IWindowContextToken;phone com.android.internal.telephony.ITelephony;telephony.registry com.android.internal.telephony.ITelephonyRegistry;isub com.android.internal.telephony.ISub;"
            + "performance_hint android.os.IHintManager;game android.app.IGameManagerService;credential android.credentials.ICredentialManager;grammatical_inflection android.app.IGrammaticalInflectionManager;"
            + "device_state android.hardware.devicestate.IDeviceStateManager;appwidget com.android.internal.appwidget.IAppWidgetService;biometric android.hardware.biometrics.IAuthService;auth android.hardware.biometrics.IAuthService;"
            + "contexthub android.hardware.location.IContextHubService;crossprofileapps android.content.pm.ICrossProfileApps;deviceidle android.os.IDeviceIdleController;download android.app.INotificationManager;"
            + "processinfo android.os.IProcessInfoService;tracing.proxy android.tracing.ITracingServiceProxy;file_integrity android.security.IFileIntegrityService;media.camera android.hardware.ICameraService").split(";")) {
            int at = s.indexOf(' '); String type = s.substring(at + 1);
            try { Class.forName(type); } catch (ClassNotFoundException e) { continue; }
            put(s.substring(0, at), type);
        }
        put("package", Packages.service()); put("accessibility", Automation.accessibility()); put("connectivity", Net.service()); put("audio", Sound.service()); put("notification", Notices.service()); put("content", Messages.content()); put("clipboard", Clips.clipboard()); put("android.system.keystore2.IKeystoreService/default", Keys.service()); put("input", new Fake(android.hardware.input.IInputManager.class).on("injectInputEvent", a -> Automation.inject((InputEvent) a[0])).on("injectInputEventToTarget", a -> Automation.inject((InputEvent) a[0])).on("getInputDeviceIds", a -> Automation.keyboards()).on("getInputDevice", a -> Automation.keyboard((Integer) a[0]))); put("activity", manager()); put("activity_task", Activities.service()); put("window", Screen.manager());
        put("display", new Fake(android.hardware.display.IDisplayManager.class).on("getDisplayInfo", a -> (Integer) a[0] == 0 ? Screen.info() : null).on("getDisplayIds", a -> new int[] {0})
            .on("getPreferredWideGamutColorSpaceId", a -> 0).on("getOverlaySupport", a -> android.hardware.OverlayProperties.getDefault()).on("getStableDisplaySize", a -> new android.graphics.Point(Screen.width, Screen.height)));
        put("input_method", Edges.manager()); put("webviewupdate", Web.service());
        put("batteryproperties", new Fake(IBatteryPropertiesRegistrar.class).on("getProperty", a -> battery((Integer) a[0], (BatteryProperty) a[1])));
        put("thermalservice", new Fake(IThermalService.class).on("registerThermalStatusListener", a -> true).on("unregisterThermalStatusListener", a -> true).on("registerThermalEventListener", a -> true).on("unregisterThermalEventListener", a -> true));
        Fake power = new Fake(IPowerManager.class).on("isInteractive", a -> true).on("isDisplayInteractive", a -> true); put("power", power);
        put("user", new Fake(IUserManager.class).on("isUserUnlocked", a -> true).on("isUserUnlockingOrUnlocked", a -> true).on("isUserRunning", a -> true).on("getUserSerialNumber", a -> 0));
        Fake manager = new Fake(IServiceManager.class);
        Fake.Answer get = a -> service((String) a[0]);
        manager.on("getService", get).on("checkService", get).on("isDeclared", a -> false);
        manager.on("getService2", a -> wrap(service((String) a[0]))).on("checkService2", a -> wrap(service((String) a[0])));
        manager.on("addService", a -> { services.put((String) a[0], (IBinder) a[1]); return null; });
        Field f = ServiceManager.class.getDeclaredField("sServiceManager"); f.setAccessible(true); f.set(null, manager.proxy);
        android.security.keystore2.AndroidKeyStoreProvider.install();     // ZygoteInit does it
    }

    /** As the broadcast in Messages says: 80 of 100, on no cable. */
    private static int battery(int what, BatteryProperty p) {
        p.setLong(what == BatteryManager.BATTERY_PROPERTY_CAPACITY ? 80 : what == BatteryManager.BATTERY_PROPERTY_STATUS ? BatteryManager.BATTERY_STATUS_DISCHARGING : what == BatteryManager.BATTERY_PROPERTY_CHARGE_COUNTER ? 3_200_000 : Long.MIN_VALUE); return 0;
    }

    static IBinder service(String name) {
        IBinder b = services.get(name);
        if (b == null && Fake.TRACE) System.err.println("kova: no service " + name);
        return b;
    }
    static android.os.Service wrap(IBinder b) { ServiceWithMetadata m = new ServiceWithMetadata(); m.service = b; return android.os.Service.serviceWithMetadata(m); }

    static final Map<String, String> values = Collections.synchronizedMap(new HashMap<>());
    static final ContentProviderHolder settings = settings();
    static void set(String table, String key, String value) {
        if (value == null) values.remove(key); else values.put(key, value);
        Messages.changed(new android.net.Uri[] {android.net.Uri.parse("content://settings/" + table + "/" + key)}, false);
        if (key.equals("font_scale")) Screen.font(value);
        if (key.equals("animator_duration_scale")) Automation.onMain(() -> { java.lang.reflect.Method m = android.animation.ValueAnimator.class.getDeclaredMethod("setDurationScale", float.class); m.setAccessible(true); m.invoke(null, Float.parseFloat(value == null ? "1" : value)); });
    }
    static ContentProviderHolder settings() {
        ProviderInfo i = new ProviderInfo(); i.authority = "settings"; i.name = "Settings"; i.packageName = "com.android.providers.settings"; i.applicationInfo = new ApplicationInfo();
        ContentProviderHolder h = new ContentProviderHolder(i); Fake f = new Fake(IContentProvider.class); h.provider = (IContentProvider) f.proxy; h.noReleaseNeeded = true;
        values.put("show_ime_with_hard_keyboard", "1"); values.put("transition_animation_scale", "1"); values.put("window_animation_scale", "1"); values.put("animator_duration_scale", "1"); if (Screen.font != 1) values.put("font_scale", "" + Screen.font);
        f.on("call", a -> {
            Bundle b = new Bundle(); String method = (String) a[2], key = (String) a[3];
            if (method.startsWith("PUT_")) set(method.substring(4), key, ((Bundle) a[4]).getString("value")); else b.putString("value", values.get(key));
            return b;
        });
        return h;
    }

    static Fake manager() {
        Fake f = new Fake(IActivityManager.class); Messages.answer(f);
        return f
            .on("attachApplication", a -> { bind((IApplicationThread) a[0]); return null; })
            .on("getContentProvider", a -> {
                if ("settings".equals(a[2])) return settings;
                if ("media".equals(a[2])) { ContentProviderHolder h = new ContentProviderHolder(new ProviderInfo()); android.content.ContentProvider m = Media.one(ActivityThread.currentApplication()); h.info.authority = "media"; h.info.applicationInfo = new ApplicationInfo(); h.provider = m.getIContentProvider(); h.noReleaseNeeded = true; return h; }
                ProviderInfo p = Packages.provider((String) a[2]); if (p == null) return null;
                ContentProviderHolder h = new ContentProviderHolder(p); h.mLocal = true; return h;
            })
            .on("getCurrentUserId", a -> 0).on("getCurrentUser", a -> new UserInfo(0, "Owner", UserInfo.FLAG_FULL))
            .on("getConfiguration", a -> Screen.configuration())
            .on("getProcessLimit", a -> -1).on("isUserAMonkey", a -> false)
            .on("checkPermission", a -> 0).on("checkPermissionForDevice", a -> 0)
            .on("getMemoryInfo", a -> { ActivityManager.MemoryInfo m = (ActivityManager.MemoryInfo) a[0]; m.totalMem = 4L << 30; m.advertisedMem = 4L << 30; m.availMem = 2L << 30; m.threshold = 200 << 20; return null; })
            .on("getRunningAppProcesses", a -> { ArrayList<Object> l = new ArrayList<>(); ActivityManager.RunningAppProcessInfo i = new ActivityManager.RunningAppProcessInfo(Packages.all.keySet().iterator().next(), android.os.Process.myPid(), null); i.importance = 100; l.add(i); return l; })
            .on("getIntentSenderWithFeature", a -> sender((Intent[]) a[6], (Integer) a[0]))
            .on("finishInstrumentation", a -> { finished((Integer) a[1], (Bundle) a[2]); return null; })
            .on("handleApplicationCrash", a -> { ApplicationErrorReport.CrashInfo c = (ApplicationErrorReport.CrashInfo) a[1]; System.out.println("kova: the app crashed\n" + c.stackTrace); System.out.flush(); Runtime.getRuntime().halt(71); return null; });
    }

    static Object sender(Intent[] intents, int type) {
        return new Fake(android.content.IIntentSender.class).on("send", a -> {
            if (type == ActivityManager.INTENT_SENDER_ACTIVITY) for (Intent i : intents) Activities.start(i, null, null, null, -1, null);
            return null;
        }).proxy;
    }

    static void bind(IApplicationThread t) throws RemoteException {
        thread = Activities.thread = t;
        PackageParser.Package p = Packages.all.values().iterator().next(); ApplicationInfo info = Packages.application(p.packageName);
        List<ProviderInfo> providers = new ArrayList<>(); for (Object o : p.providers) providers.add((ProviderInfo) Packages.info((PackageParser.Component) o));
        providers.sort((x, y) -> y.initOrder - x.initOrder);
        Bundle core = new Bundle();
        t.bindApplication(info.processName, info, null, null, false, ProviderInfoList.fromList(providers), new ComponentName(tests(), runner), null, arguments, watcher, (IUiAutomationConnection) Automation.uiAutomation().proxy,
            ApplicationThreadConstants.DEBUG_OFF, false, false, false, true, Screen.configuration(), CompatibilityInfo.DEFAULT_COMPATIBILITY_INFO, services, core, "KOVA0", null, null, new long[0], new long[0], null, memory(), SystemClock.elapsedRealtime(), SystemClock.uptimeMillis());
    }
    static java.io.FileDescriptor memory() {
        com.android.internal.os.ApplicationSharedMemory m = com.android.internal.os.ApplicationSharedMemory.create();
        return m.getReadOnlyFileDescriptor();
    }
    static String tests() { String last = null; for (String n : Packages.all.keySet()) last = n; return last; }

    static final IInstrumentationWatcher watcher = new IInstrumentationWatcher.Stub() {
        @Override public void instrumentationStatus(ComponentName n, int code, Bundle b) { print("INSTRUMENTATION_STATUS", b); System.out.println("INSTRUMENTATION_STATUS_CODE: " + code); System.out.flush(); }
        @Override public void instrumentationFinished(ComponentName n, int code, Bundle b) { finished(code, b); }
    };
    static void print(String what, Bundle b) { if (b != null) for (Object k : b.keySet()) System.out.println(what + ": " + k + "=" + b.get((String) k)); }

    static String peak() {
        try { for (String l : java.nio.file.Files.readAllLines(java.nio.file.Paths.get("/proc/self/status"))) if (l.startsWith("VmHWM")) return "peak " + Integer.parseInt(l.replaceAll("\\D", "")) / 1024 + " MB"; } catch (java.io.IOException e) { /* not told */ }
        return "";
    }

    /** Whether ART took what install.sh compiled: it leaves it alone, and says so only in the log, when the class path is another than it was compiled for. */
    private static boolean compiled() {
        try (java.io.BufferedReader r = new java.io.BufferedReader(new java.io.FileReader("/proc/self/maps"))) { for (String l; (l = r.readLine()) != null; ) if (l.endsWith("/app/app/oat/x86_64/base.odex")) return true; }
        catch (java.io.IOException e) { return true; }
        return false;
    }

    static synchronized void finished(int code, Bundle b) {
        print("INSTRUMENTATION_RESULT", b); System.out.println("INSTRUMENTATION_CODE: " + code);
        samples.entrySet().stream().sorted((x, y) -> y.getValue() - x.getValue()).limit(14).forEach(e -> System.out.println("sample " + e.getValue() * 20 + " ms " + e.getKey()));
        long ahead = Natives.ahead(), all = SystemClock.uptimeMillis() - started;
        System.out.println("kova: " + (all - ahead) + " ms, " + Natives.frames + " frames, " + android.os.Process.getElapsedCpuTime() / 1000f + " s cpu, " + peak() + ", clock " + all + " ms");
        if (!compiled()) System.out.println("kova: the app ran without its compiled code, which is several times slower: lay it out with tools/install.sh (docs/TROUBLESHOOTING.md)"); System.out.flush(); System.err.flush();
        Runtime.getRuntime().halt(code == -1 ? 0 : 1);
    }
}
