package kova.hello;

import android.app.Instrumentation;
import android.content.Intent;
import android.graphics.Bitmap;
import android.os.SystemClock;
import android.test.InstrumentationTestCase;
import android.view.ViewGroup;
import android.webkit.JavascriptInterface;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

/** A page in the app's window: it is laid out, its script runs, it is seen and it hears a finger. */
public class PageTest extends InstrumentationTestCase {
    private interface Is { boolean so(); }
    private static void until(String what, Is is) { for (long end = SystemClock.uptimeMillis() + 20_000; !is.so(); SystemClock.sleep(50)) if (SystemClock.uptimeMillis() > end) fail("waited for " + what); }
    private static final String PAGE = "<body style='margin:0;background:#0a0'><div id=d style='height:200px;background:#00f' onclick='told.say(\"clicked \" + event.clientY)'></div><script>told.say('ran ' + (6 * 7)); requestAnimationFrame(() => told.say('a frame'))</script></body>";

    public void testAPage() {
        Instrumentation n = getInstrumentation(); HelloActivity a = (HelloActivity) n.startActivitySync(new Intent(Intent.ACTION_MAIN).setClassName("kova.hello", "kova.hello.HelloActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        List<String> said = Collections.synchronizedList(new ArrayList<>()); WebView[] w = {null}; String[] sum = {null};
        n.runOnMainSync(() -> {
            w[0] = new WebView(a); a.setContentView(w[0], new ViewGroup.LayoutParams(-1, -1)); w[0].getSettings().setJavaScriptEnabled(true);
            w[0].addJavascriptInterface(new Object() { @JavascriptInterface public void say(String what) { said.add(what); } }, "told");
            w[0].setWebViewClient(new WebViewClient() { @Override public void onPageFinished(WebView v, String url) { said.add("finished"); } });
            w[0].loadDataWithBaseURL("https://example.com/", PAGE, "text/html", "utf-8", null);
        });
        until("the page: " + said, () -> said.contains("finished") && said.contains("ran 42")); until("a frame: " + said, () -> said.contains("a frame"));
        n.runOnMainSync(() -> w[0].evaluateJavascript("document.getElementById('d').offsetHeight + location.host", v -> sum[0] = v)); until("an answer", () -> sum[0] != null); assertEquals("\"200example.com\"", sum[0]);
        for (int i = 0; i < 40 && !"1".equals(sum[0]); i++) { SystemClock.sleep(50); sum[0] = null; n.runOnMainSync(() -> w[0].evaluateJavascript("performance.getEntriesByType('paint').length", v -> sum[0] = v)); until("an answer", () -> sum[0] != null); } assertEquals("painted", "1", sum[0]);
        int[] at = new int[2]; w[0].getLocationOnScreen(at); int blue = 0, x = at[0] + 30; float d = a.getResources().getDisplayMetrics().density; int y = at[1] + (int) (150 * d);      // the bar with the title may lie over its first lines
        for (int i = 0; i < 40 && blue != 0xff0000ff; i++) { SystemClock.sleep(100); blue = n.getUiAutomation().takeScreenshot().getPixel(x, y); } assertEquals("blue", Integer.toHexString(0xff0000ff), Integer.toHexString(blue));
        assertEquals("green below", Integer.toHexString(0xff00aa00), Integer.toHexString(n.getUiAutomation().takeScreenshot().getPixel(x, at[1] + (int) (260 * d))));
        long t = SystemClock.uptimeMillis(); for (int action : new int[] {0, 1}) { android.view.MotionEvent e = android.view.MotionEvent.obtain(t, SystemClock.uptimeMillis(), action, x, y, 0); e.setSource(android.view.InputDevice.SOURCE_TOUCHSCREEN); n.getUiAutomation().injectInputEvent(e, true); SystemClock.sleep(50); }
        until("the click: " + said, () -> said.toString().contains("clicked 1")); n.runOnMainSync(w[0]::destroy); a.finish();
    }
}
