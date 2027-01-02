package kova.hello;

import android.app.Instrumentation;
import android.accessibilityservice.AccessibilityService;
import android.animation.Animator;
import android.animation.AnimatorListenerAdapter;
import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.ContentResolver;
import android.content.ContentValues;
import android.content.Intent;
import android.database.Cursor;
import android.graphics.Bitmap;
import android.graphics.SurfaceTexture;
import android.graphics.drawable.ColorDrawable;
import android.graphics.drawable.RippleDrawable;
import android.content.res.ColorStateList;
import android.media.audiofx.AcousticEchoCanceler;
import android.media.audiofx.AudioEffect;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.os.SystemClock;
import android.provider.MediaStore;
import android.security.keystore.KeyGenParameterSpec;
import android.security.keystore.KeyProperties;
import android.test.InstrumentationTestCase;
import android.view.DragEvent;
import android.view.InputDevice;
import android.view.MotionEvent;
import android.view.Surface;
import android.view.TextureView;
import android.view.View;
import android.view.ViewAnimationUtils;
import android.view.ViewGroup;
import java.io.InputStream;
import java.io.OutputStream;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.security.KeyStore;
import java.security.Signature;
import java.security.cert.X509Certificate;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.concurrent.CountDownLatch;
import java.util.concurrent.TimeUnit;
import javax.crypto.AEADBadTagException;
import javax.crypto.Cipher;
import javax.crypto.KeyGenerator;
import javax.crypto.Mac;
import javax.crypto.SecretKey;
import javax.crypto.spec.GCMParameterSpec;

/** What an app asks of the rest of the system: to keep a copy, a secret, a file, to drag, to share. The same answers as an emulator's. */
public class SystemTest extends InstrumentationTestCase {
    private HelloActivity open() {
        Intent i = new Intent(Intent.ACTION_MAIN).setClassName("kova.hello", "kova.hello.HelloActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        HelloActivity a = (HelloActivity) getInstrumentation().startActivitySync(i); getInstrumentation().waitForIdleSync(); until("the focus", a::hasWindowFocus); return a;
    }
    private interface Is { boolean so() throws Exception; }
    private void until(String what, Is is) {
        try { for (long end = SystemClock.uptimeMillis() + 10_000; !is.so(); SystemClock.sleep(50)) if (SystemClock.uptimeMillis() > end) fail("waited for " + what); } catch (Exception e) { throw new RuntimeException(e); }
    }
    private void finger(int action, long down, float x, float y) { MotionEvent e = MotionEvent.obtain(down, SystemClock.uptimeMillis(), action, x, y, 0); e.setSource(InputDevice.SOURCE_TOUCHSCREEN); getInstrumentation().getUiAutomation().injectInputEvent(e, true); e.recycle(); }
    private static float[] middle(View v) { int[] at = new int[2]; v.getLocationOnScreen(at); return new float[] {at[0] + v.getWidth() / 2f, at[1] + v.getHeight() / 2f}; }

    public void testTheClipboardKeepsWhatIsCopied() {
        HelloActivity a = open(); ClipboardManager c = a.getSystemService(ClipboardManager.class); int[] told = {0}; ClipboardManager.OnPrimaryClipChangedListener l = () -> told[0]++;
        getInstrumentation().runOnMainSync(() -> { c.addPrimaryClipChangedListener(l); c.setPrimaryClip(ClipData.newPlainText("a name", "Ada")); });
        getInstrumentation().waitForIdleSync(); until("the listener", () -> told[0] == 1);
        getInstrumentation().runOnMainSync(() -> {
            assertEquals("Ada", c.getPrimaryClip().getItemAt(0).getText()); assertEquals("a name", c.getPrimaryClipDescription().getLabel()); assertTrue(c.hasPrimaryClip());
            a.name.requestFocus(); a.name.onTextContextMenuItem(android.R.id.paste);
        });
        assertEquals("Ada", a.name.getText().toString());
        getInstrumentation().runOnMainSync(() -> { c.removePrimaryClipChangedListener(l); c.clearPrimaryClip(); assertFalse(c.hasPrimaryClip()); assertNull(c.getPrimaryClip()); }); a.finish();
    }

    public void testADragGoesToTheViewUnderTheFinger() {
        HelloActivity a = open(); List<Integer> heard = Collections.synchronizedList(new ArrayList<>()); String[] got = {null}; boolean[] said = {false};
        getInstrumentation().runOnMainSync(() -> {
            a.said.setOnDragListener((v, e) -> { heard.add(e.getAction()); if (e.getAction() == DragEvent.ACTION_DROP) got[0] = e.getClipData().getItemAt(0).getText().toString(); if (e.getAction() == DragEvent.ACTION_DRAG_ENDED) said[0] = e.getResult(); return true; });
            a.said.setMinHeight(300); a.greet.setOnLongClickListener(v -> v.startDragAndDrop(ClipData.newPlainText("", "Ada"), new View.DragShadowBuilder(v), null, 0));
        });
        getInstrumentation().waitForIdleSync(); float[] from = middle(a.greet), to = middle(a.said); long t = SystemClock.uptimeMillis();
        finger(MotionEvent.ACTION_DOWN, t, from[0], from[1]); until("the start", () -> heard.contains(DragEvent.ACTION_DRAG_STARTED)); SystemClock.sleep(300);
        for (int i = 1; i <= 10; i++) { finger(MotionEvent.ACTION_MOVE, t, from[0] + (to[0] - from[0]) * i / 10, from[1] + (to[1] - from[1]) * i / 10); SystemClock.sleep(20); }
        until("the view under it", () -> heard.contains(DragEvent.ACTION_DRAG_ENTERED)); finger(MotionEvent.ACTION_UP, t, to[0], to[1]); until("the end", () -> heard.contains(DragEvent.ACTION_DRAG_ENDED));
        assertEquals("Ada", got[0]); assertTrue("taken", said[0]); a.finish();
    }

    public void testASecretOfTheKeystore() throws Exception {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore"); store.load(null);
        KeyGenerator g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore"); g.init(new KeyGenParameterSpec.Builder("secret", KeyProperties.PURPOSE_ENCRYPT | KeyProperties.PURPOSE_DECRYPT).setBlockModes(KeyProperties.BLOCK_MODE_GCM).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE).setKeySize(256).build()); g.generateKey();
        SecretKey k = (SecretKey) store.getKey("secret", null); assertNull("it doesn't come out", k.getEncoded()); assertTrue(Collections.list(store.aliases()).contains("secret"));
        Cipher c = Cipher.getInstance("AES/GCM/NoPadding"); c.init(Cipher.ENCRYPT_MODE, k); c.updateAAD("for".getBytes()); byte[] hidden = c.doFinal("Ada".getBytes()), iv = c.getIV(); assertEquals(3 + 16, hidden.length); assertEquals(12, iv.length);
        c.init(Cipher.DECRYPT_MODE, k, new GCMParameterSpec(128, iv)); c.updateAAD("for".getBytes()); assertEquals("Ada", new String(c.doFinal(hidden)));
        hidden[0] ^= 1; c.init(Cipher.DECRYPT_MODE, k, new GCMParameterSpec(128, iv)); c.updateAAD("for".getBytes()); try { c.doFinal(hidden); fail("another text"); } catch (AEADBadTagException e) { }
        try { c.init(Cipher.ENCRYPT_MODE, k, new GCMParameterSpec(128, new byte[12])); fail("a nonce of the caller's"); } catch (java.security.InvalidAlgorithmParameterException e) { }
        try { Cipher.getInstance("AES/CBC/PKCS7Padding").init(Cipher.ENCRYPT_MODE, k); fail("another mode"); } catch (java.security.InvalidKeyException e) { }
        store.deleteEntry("secret"); assertFalse(store.containsAlias("secret")); assertNull(store.getKey("secret", null));

        g = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_HMAC_SHA256, "AndroidKeyStore"); g.init(new KeyGenParameterSpec.Builder("mac", KeyProperties.PURPOSE_SIGN | KeyProperties.PURPOSE_VERIFY).build()); Mac m = Mac.getInstance("HmacSHA256"); m.init(g.generateKey()); byte[] once = m.doFinal("Ada".getBytes());
        assertEquals(32, once.length); assertTrue(Arrays.equals(once, m.doFinal("Ada".getBytes()))); store.deleteEntry("mac");
    }

    public void testAPairOfTheKeystore() throws Exception {
        KeyStore store = KeyStore.getInstance("AndroidKeyStore"); store.load(null);
        for (String kind : new String[] {KeyProperties.KEY_ALGORITHM_EC, KeyProperties.KEY_ALGORITHM_RSA}) {
            boolean rsa = kind.equals("RSA"); KeyPairGenerator g = KeyPairGenerator.getInstance(kind, "AndroidKeyStore"); KeyGenParameterSpec.Builder b = new KeyGenParameterSpec.Builder(kind, KeyProperties.PURPOSE_SIGN | KeyProperties.PURPOSE_VERIFY | (rsa ? KeyProperties.PURPOSE_DECRYPT | KeyProperties.PURPOSE_ENCRYPT : 0)).setDigests(KeyProperties.DIGEST_SHA256);
            if (rsa) b.setSignaturePaddings(KeyProperties.SIGNATURE_PADDING_RSA_PKCS1).setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_RSA_PKCS1); g.initialize(b.build()); KeyPair p = g.generateKeyPair();
            Signature s = Signature.getInstance(rsa ? "SHA256withRSA" : "SHA256withECDSA"); s.initSign(p.getPrivate()); s.update("Ada".getBytes()); byte[] by = s.sign(); s.initVerify(p.getPublic()); s.update("Ada".getBytes()); assertTrue(s.verify(by));
            X509Certificate c = (X509Certificate) store.getCertificate(kind); assertTrue(Arrays.equals(p.getPublic().getEncoded(), c.getPublicKey().getEncoded())); assertEquals("CN=Fake", c.getSubjectX500Principal().getName()); assertEquals(1, c.getSerialNumber().intValue()); assertEquals(3, c.getVersion()); c.checkValidity();
            if (rsa) { Cipher x = Cipher.getInstance("RSA/ECB/PKCS1Padding"); x.init(Cipher.ENCRYPT_MODE, p.getPublic()); byte[] hidden = x.doFinal("Ada".getBytes()); x.init(Cipher.DECRYPT_MODE, store.getKey(kind, null)); assertEquals("Ada", new String(x.doFinal(hidden))); }
            store.deleteEntry(kind);
        }
    }

    private static List<String> names(ContentResolver r, Uri u, String where, String... with) { List<String> l = new ArrayList<>(); try (Cursor c = r.query(u, new String[] {"_display_name"}, where, with, "_display_name")) { while (c.moveToNext()) l.add(c.getString(0)); } return l; }
    public void testAFileInDownloads() throws Exception {
        ContentResolver r = getInstrumentation().getTargetContext().getContentResolver(); Uri all = MediaStore.Downloads.EXTERNAL_CONTENT_URI; String mine = "relative_path = ?", in = "Download/Hello/"; r.delete(all, mine, new String[] {in});
        ContentValues v = new ContentValues(); v.put("_display_name", "note.txt"); v.put("mime_type", "text/plain"); v.put("relative_path", "Download/Hello"); v.put("is_pending", 1); Uri u = r.insert(all, v);
        try (OutputStream o = r.openOutputStream(u)) { o.write("Ada".getBytes()); } assertEquals("still to come", Collections.emptyList(), names(r, all, mine, in));
        v.clear(); v.put("is_pending", 0); assertEquals(1, r.update(u, v, null, null)); assertEquals(Arrays.asList("note.txt"), names(r, all, mine, in)); assertEquals("text/plain", r.getType(u));
        try (Cursor c = r.query(u, new String[] {"_size", "relative_path", "title", "owner_package_name", "is_pending"}, null, null, null)) { assertTrue(c.moveToFirst()); assertEquals(3, c.getLong(0)); assertEquals(in, c.getString(1)); assertEquals("note", c.getString(2)); assertEquals("kova.hello", c.getString(3)); assertEquals(0, c.getInt(4)); }
        try (InputStream i = r.openInputStream(u)) { assertEquals("Ada", new String(i.readAllBytes())); }
        v.clear(); v.put("_display_name", "note.txt"); v.put("mime_type", "text/plain"); v.put("relative_path", "Download/Hello"); Uri two = r.insert(all, v); assertEquals("a name that is taken", Arrays.asList("note (1).txt", "note.txt"), names(r, all, mine, in));
        v.put("relative_path", "Music/Hello"); try { r.insert(all, v); fail("music in the downloads"); } catch (IllegalArgumentException e) { assertTrue(e.getMessage(), e.getMessage().startsWith("Primary directory Music not allowed for content://media/external/downloads")); }
        assertEquals(1, r.delete(u, null, null)); assertEquals(1, r.delete(two, null, null)); assertEquals(Collections.emptyList(), names(r, all, mine, in)); try { r.openInputStream(u); fail("gone"); } catch (java.io.FileNotFoundException e) { }
    }

    public void testAPictureInTheGallery() throws Exception {
        ContentResolver r = getInstrumentation().getTargetContext().getContentResolver(); ContentValues v = new ContentValues(); v.put("_display_name", "red"); v.put("mime_type", "image/png"); v.put("is_pending", 1); Uri u = r.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v);
        try (OutputStream o = r.openOutputStream(u)) { Bitmap b = Bitmap.createBitmap(30, 20, Bitmap.Config.ARGB_8888); b.eraseColor(0xffff0000); b.compress(Bitmap.CompressFormat.PNG, 100, o); }
        v.clear(); v.put("is_pending", 0); r.update(u, v, null, null);
        try (Cursor c = r.query(u, new String[] {"_display_name", "relative_path", "width", "height", "bucket_display_name"}, null, null, null)) { assertTrue(c.moveToFirst()); assertEquals("red.png", c.getString(0)); assertEquals("Pictures/", c.getString(1)); assertEquals(30, c.getInt(2)); assertEquals(20, c.getInt(3)); assertEquals("Pictures", c.getString(4)); }
        v.clear(); v.put("_display_name", "a.txt"); v.put("mime_type", "text/plain"); try { r.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v); fail("a text is no picture"); } catch (IllegalArgumentException e) { }
        assertEquals(1, r.delete(u, null, null));
    }

    public void testATouchIsSeen() {
        HelloActivity a = open(); getInstrumentation().runOnMainSync(() -> { a.greet.setBackground(new RippleDrawable(ColorStateList.valueOf(0xff0000ff), new ColorDrawable(0xffffffff), null)); a.greet.setText(""); }); getInstrumentation().waitForIdleSync(); SystemClock.sleep(200);
        float[] at = middle(a.greet); int before = getInstrumentation().getUiAutomation().takeScreenshot().getPixel((int) at[0], (int) at[1]); long t = SystemClock.uptimeMillis();
        finger(MotionEvent.ACTION_DOWN, t, at[0], at[1]); SystemClock.sleep(700); int held = getInstrumentation().getUiAutomation().takeScreenshot().getPixel((int) at[0], (int) at[1]); finger(MotionEvent.ACTION_UP, t, at[0], at[1]); SystemClock.sleep(1500);
        int after = getInstrumentation().getUiAutomation().takeScreenshot().getPixel((int) at[0], (int) at[1]); assertEquals("white", 0xffffffff, before); assertTrue("blue under the finger: " + Integer.toHexString(held), (held & 0xff) > (held >> 16 & 0xff) + 20); assertEquals("and gone", before, after); a.finish();
    }

    public void testARevealEnds() throws Exception {
        HelloActivity a = open(); CountDownLatch done = new CountDownLatch(1);
        getInstrumentation().runOnMainSync(() -> { Animator r = ViewAnimationUtils.createCircularReveal(a.greet, 10, 10, 0, 500); r.setDuration(400); r.addListener(new AnimatorListenerAdapter() { @Override public void onAnimationEnd(Animator x) { done.countDown(); } }); r.start(); });
        assertTrue(done.await(5, TimeUnit.SECONDS)); a.finish();
    }

    /** What video, maps and cameras draw into. */
    public void testASurfaceWithinTheWindow() {
        HelloActivity a = open(); List<String> heard = Collections.synchronizedList(new ArrayList<>()); TextureView[] v = {null};
        getInstrumentation().runOnMainSync(() -> {
            v[0] = new TextureView(a); v[0].setSurfaceTextureListener(new TextureView.SurfaceTextureListener() {
                @Override public void onSurfaceTextureAvailable(SurfaceTexture t, int w, int h) { heard.add("there " + w + "x" + h); }
                @Override public void onSurfaceTextureSizeChanged(SurfaceTexture t, int w, int h) { heard.add("now " + w + "x" + h); }
                @Override public boolean onSurfaceTextureDestroyed(SurfaceTexture t) { heard.add("gone"); return true; }
                @Override public void onSurfaceTextureUpdated(SurfaceTexture t) { }
            });
            a.addContentView(v[0], new ViewGroup.LayoutParams(300, 200));
        });
        until("its surface", () -> heard.contains("there 300x200")); assertTrue(v[0].isAvailable());
        getInstrumentation().runOnMainSync(() -> { Surface s = new Surface(v[0].getSurfaceTexture()); assertTrue(s.isValid()); s.release(); v[0].getLayoutParams().width = 400; v[0].requestLayout(); });
        until("its new size", () -> heard.contains("now 400x200")); assertNotNull(getInstrumentation().getUiAutomation().takeScreenshot());
        getInstrumentation().runOnMainSync(() -> ((ViewGroup) v[0].getParent()).removeView(v[0])); until("its end", () -> heard.contains("gone")); a.finish();
    }

    public void testWhatIsSharedGoesToTheSystem() {
        HelloActivity a = open(); Instrumentation n = getInstrumentation(); n.runOnMainSync(() -> a.startActivity(Intent.createChooser(new Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, "Ada"), null)));
        until("the sheet", () -> top().contains("Chooser") && !a.hasWindowFocus()); SystemClock.sleep(1000); n.getUiAutomation().performGlobalAction(AccessibilityService.GLOBAL_ACTION_BACK); until("the app again", () -> top().contains("kova.hello") && a.hasWindowFocus()); a.finish();
    }
    private String top() throws Exception {
        try (InputStream i = new ParcelFileDescriptor.AutoCloseInputStream(getInstrumentation().getUiAutomation().executeShellCommand("dumpsys activity activities"))) { for (String l : new String(i.readAllBytes()).split("\n")) if (l.contains("topResumedActivity")) return l; } return "";
    }

    public void testWhichSoundEffectsThereAre() { long t = SystemClock.uptimeMillis(); assertNotNull(AudioEffect.queryEffects()); AcousticEchoCanceler.isAvailable(); assertTrue(SystemClock.uptimeMillis() - t < 3000); }
}
