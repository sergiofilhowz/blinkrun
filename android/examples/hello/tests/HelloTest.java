package kova.hello;

import android.app.Instrumentation;
import android.content.Intent;
import android.graphics.Bitmap;
import android.os.SystemClock;
import android.test.InstrumentationTestCase;
import android.view.MotionEvent;
import android.view.View;
import java.io.IOException;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;

/** What an app's tests ask of a device: start a screen, touch it, type, wait, talk to a server, take its picture. */
public class HelloTest extends InstrumentationTestCase {
    private HelloActivity open() {
        Intent i = new Intent(Intent.ACTION_MAIN).setClassName("kova.hello", "kova.hello.HelloActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        HelloActivity a = (HelloActivity) getInstrumentation().startActivitySync(i); getInstrumentation().waitForIdleSync(); return a;
    }

    private void touch(View v) {
        Instrumentation n = getInstrumentation(); int[] at = new int[2]; v.getLocationOnScreen(at); long t = SystemClock.uptimeMillis();
        for (int action : new int[] {MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP}) {
            MotionEvent e = MotionEvent.obtain(t, SystemClock.uptimeMillis(), action, at[0] + v.getWidth() / 2f, at[1] + v.getHeight() / 2f, 0); n.sendPointerSync(e); e.recycle();
        }
        n.waitForIdleSync();
    }

    public void testGreetsByName() {
        HelloActivity a = open(); touch(a.name); getInstrumentation().sendStringSync("Ada"); touch(a.greet);
        assertEquals("not yet", "", a.said.getText().toString());
        SystemClock.sleep(2100); getInstrumentation().waitForIdleSync();
        assertEquals("Hello, Ada!", a.said.getText().toString());
        a.finish();
    }

    public void testAMinuteTakesNoTime() {
        long device = SystemClock.uptimeMillis(); SystemClock.sleep(60_000);
        assertTrue(SystemClock.uptimeMillis() - device >= 60_000);
    }

    public void testAServerOfItsOwn() throws Exception {
        try (ServerSocket server = new ServerSocket(0, 1, InetAddress.getByName("127.0.0.1"))) {
            Thread t = new Thread(() -> { try (Socket s = server.accept()) { SystemClock.sleep(5_000); s.getOutputStream().write(42); } catch (IOException e) { throw new RuntimeException(e); } }); t.start();
            try (Socket s = new Socket("127.0.0.1", server.getLocalPort())) { s.setSoTimeout(10_000); assertEquals(42, s.getInputStream().read()); }
            t.join();
        }
    }

    public void testAPictureOfTheScreen() {
        HelloActivity a = open(); Bitmap b = getInstrumentation().getUiAutomation().takeScreenshot();
        assertNotNull(b); assertEquals(a.getResources().getDisplayMetrics().widthPixels, b.getWidth());
        a.finish();
    }
}
