package kova;

import android.content.pm.*;
import android.view.View;
import android.webkit.*;
import java.io.File;

/** The system's web view, Chromium as it comes in the system image, when `setup` laid it out. It is loaded when the app asks for the first one.
    Android draws pages in processes of their own; here the app's does it, as Chromium itself can. */
final class Web {
    private static final String NAME = "com.google.android.webview", APK = "/product/app/WebViewGoogle/WebViewGoogle.apk", LIBRARY = "/product/app/TrichromeLibrary/TrichromeLibrary.apk";
    private static PackageParser.Package it;

    static boolean there() { return new File(APK).exists() && new File(LIBRARY).exists(); }

    private static boolean told;
    /** Chromium is in this process. */
    static volatile boolean loaded;
    /** Whether the app finds one, when it asks. A system laid out before `setup` knew of it has none. */
    static boolean asked() { if (!there() && !told) { told = true; System.out.println("kova: no web view in this system: `blinkrun android setup` again brings it"); } return there(); }

    /** Its package, which the app can ask about like any other. */
    static synchronized PackageParser.Package named(String name) {
        if (it == null && NAME.equals(name) && there()) try {
            it = new PackageParser().parsePackage(new File(APK), 0, false); PackageParser.collectCertificates(it, true); ApplicationInfo i = it.applicationInfo;
            i.uid = 10100; i.sourceDir = i.publicSourceDir = APK; i.primaryCpuAbi = "x86_64"; i.nativeLibraryRootDir = i.nativeLibraryDir = new File(APK).getParent() + "/lib/x86_64"; i.enabled = true; i.processName = NAME;
            i.flags |= ApplicationInfo.FLAG_INSTALLED | ApplicationInfo.FLAG_HAS_CODE | ApplicationInfo.FLAG_SYSTEM; i.dataDir = i.credentialProtectedDataDir = "/data/user/0/" + NAME; i.deviceProtectedDataDir = "/data/user_de/0/" + NAME;
            i.sharedLibraryFiles = it.usesLibraryFiles = new String[] {LIBRARY};
        } catch (Exception e) { throw new RuntimeException(e); }
        return NAME.equals(name) ? it : null;
    }

    static Fake service() {
        return new Fake(IWebViewUpdateService.class).on("waitForAndGetProvider", a -> { one(); return new WebViewProviderResponse(Packages.info(NAME, PackageManager.GET_SIGNATURES | PackageManager.GET_META_DATA), WebViewProviderResponse.STATUS_SUCCESS); })
            .on("getCurrentWebViewPackageName", a -> there() ? NAME : null).on("getCurrentWebViewPackage", a -> there() ? Packages.info(NAME, 0) : null);
    }

    /** One process: what Android 16 says to this question is written into its code. */
    private static void one() throws Exception {
        loaded = true;
        Natives.as(WebViewDelegate.class.getDeclaredMethod("isMultiProcessEnabled"), View.class.getDeclaredMethod("onCheckIsTextEditor"));
    }
}
