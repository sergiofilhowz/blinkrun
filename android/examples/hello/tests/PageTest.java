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

/** A page in the app's window: it is laid out, its script runs, it is seen, it hears a finger and it makes a sound. */
public class PageTest extends InstrumentationTestCase {
    private interface Is { boolean so(); }
    private static void until(String what, Is is) { for (long end = SystemClock.uptimeMillis() + 20_000; !is.so(); SystemClock.sleep(50)) if (SystemClock.uptimeMillis() > end) fail("waited for " + what); }
    private static final String PAGE = "<body style='margin:0;background:#0a0'><div id=d style='height:200px;background:#00f' onclick='told.say(\"clicked \" + event.clientY)'></div><div style='height:3000px'></div><script>told.say('ran ' + (6 * 7)); requestAnimationFrame(() => told.say('a frame'))</script></body>";

    private void finger(long from, int action, int x, int y) { android.view.MotionEvent e = android.view.MotionEvent.obtain(from, SystemClock.uptimeMillis(), action, x, y, 0); e.setSource(android.view.InputDevice.SOURCE_TOUCHSCREEN); getInstrumentation().getUiAutomation().injectInputEvent(e, true); }
    private String ask(WebView w, String js) { String[] said = {null}; getInstrumentation().runOnMainSync(() -> w.evaluateJavascript(js, v -> said[0] = v)); until("an answer to " + js, () -> said[0] != null); return said[0]; }

    public void testAPage() {
        Instrumentation n = getInstrumentation(); HelloActivity a = (HelloActivity) n.startActivitySync(new Intent(Intent.ACTION_MAIN).setClassName("kova.hello", "kova.hello.HelloActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK));
        List<String> said = Collections.synchronizedList(new ArrayList<>()); WebView[] w = {null};
        n.runOnMainSync(() -> {
            w[0] = new WebView(a); a.setContentView(w[0], new ViewGroup.LayoutParams(-1, -1)); w[0].getSettings().setJavaScriptEnabled(true); w[0].getSettings().setMediaPlaybackRequiresUserGesture(false);
            w[0].addJavascriptInterface(new Object() { @JavascriptInterface public void say(String what) { said.add(what); } }, "told");
            w[0].setWebViewClient(new WebViewClient() { @Override public void onPageFinished(WebView v, String url) { said.add("finished"); } });
            w[0].loadDataWithBaseURL("https://example.com/", PAGE, "text/html", "utf-8", null);
        });
        until("the page: " + said, () -> said.contains("finished") && said.contains("ran 42")); until("a frame: " + said, () -> said.contains("a frame"));
        assertEquals("\"200example.com\"", ask(w[0], "document.getElementById('d').offsetHeight + location.host"));
        until("its picture on the screen", () -> ask(w[0], "performance.getEntriesByType('paint').length").equals("1"));
        int[] at = new int[2]; w[0].getLocationOnScreen(at); int blue = 0, x = at[0] + 30; float d = a.getResources().getDisplayMetrics().density; int y = at[1] + (int) (150 * d);      // the bar with the title may lie over its first lines
        for (int i = 0; i < 40 && blue != 0xff0000ff; i++) { SystemClock.sleep(100); blue = n.getUiAutomation().takeScreenshot().getPixel(x, y); } assertEquals("blue", Integer.toHexString(0xff0000ff), Integer.toHexString(blue));
        assertEquals("green below", Integer.toHexString(0xff00aa00), Integer.toHexString(n.getUiAutomation().takeScreenshot().getPixel(x, at[1] + (int) (260 * d))));
        long t = SystemClock.uptimeMillis(); finger(t, 0, x, y); SystemClock.sleep(50); finger(t, 1, x, y);
        until("the click: " + said, () -> said.toString().contains("clicked 1"));
        assertEquals("a call without end", "\"RangeError\"", ask(w[0], "(() => { const f = () => f() + 1; try { f() } catch (e) { return e.name } })()"));
        t = SystemClock.uptimeMillis(); for (int i = 0; i <= 13; i++) finger(t, i == 0 ? 0 : i == 13 ? 1 : 2, x, y + (int) (100 * d) - (int) (12 * d * Math.min(i, 12)));
        until("the page to follow the finger", () -> Double.parseDouble(ask(w[0], "scrollY")) > 40);
        // What it plays is played by native code: the system knows of it, and it goes on in time
        android.media.AudioManager m = a.getSystemService(android.media.AudioManager.class); assertEquals("players before", 0, m.getActivePlaybackConfigurations().size());
        ask(w[0], "window.c = new AudioContext(), o = c.createOscillator(), o.connect(c.destination), o.start(), 1"); until("the page to play", () -> Double.parseDouble(ask(w[0], "c.currentTime")) > 0.5);
        assertEquals("players", 1, m.getActivePlaybackConfigurations().size()); ask(w[0], "c.suspend(), 1"); until("the page to be silent", () -> m.getActivePlaybackConfigurations().isEmpty());
        n.runOnMainSync(w[0]::destroy); a.finish();
    }
}
