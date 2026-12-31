package kova.hello;

import android.content.Intent;
import android.content.res.Configuration;
import android.os.SystemClock;
import android.test.InstrumentationTestCase;
import android.view.InputDevice;
import android.view.KeyCharacterMap;
import android.view.KeyEvent;
import java.util.ArrayList;
import java.util.List;

/** What an app's tests ask of a physical keyboard. An emulator always has one, blinkrun with `--keyboard`. */
public class KeyboardTest extends InstrumentationTestCase {
    private static InputDevice keyboard() {
        for (int id : InputDevice.getDeviceIds()) { InputDevice d = InputDevice.getDevice(id); if (!d.isVirtual() && d.getKeyboardType() == InputDevice.KEYBOARD_TYPE_ALPHABETIC) return d; }
        throw new AssertionError("no physical keyboard: blinkrun has one with --keyboard");
    }

    private HelloActivity open() {
        Intent i = new Intent(Intent.ACTION_MAIN).setClassName("kova.hello", "kova.hello.HelloActivity").addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        HelloActivity a = (HelloActivity) getInstrumentation().startActivitySync(i); getInstrumentation().runOnMainSync(() -> a.name.requestFocus()); getInstrumentation().waitForIdleSync(); return a;
    }

    /** As a key arrives from the keyboard itself: at the window, with the keyboard's id. */
    private void press(HelloActivity a, int id, int key, int meta) {
        long t = SystemClock.uptimeMillis();
        getInstrumentation().runOnMainSync(() -> { for (int action : new int[] {KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP}) a.dispatchKeyEvent(new KeyEvent(t, SystemClock.uptimeMillis(), action, key, 0, meta, id, 0, 0, InputDevice.SOURCE_KEYBOARD)); });
    }

    public void testItIsThereAndTheVirtualOneToo() {
        InputDevice mine = keyboard(), virtual = InputDevice.getDevice(KeyCharacterMap.VIRTUAL_KEYBOARD);
        assertTrue(mine.getId() > 0); assertTrue(mine.supportsSource(InputDevice.SOURCE_KEYBOARD)); assertTrue(virtual.isVirtual());
        Configuration c = getInstrumentation().getTargetContext().getResources().getConfiguration();
        assertEquals(Configuration.KEYBOARD_QWERTY, c.keyboard); assertEquals(Configuration.HARDKEYBOARDHIDDEN_NO, c.hardKeyboardHidden);
    }

    public void testItsLetters() {
        KeyCharacterMap m = KeyCharacterMap.load(keyboard().getId());
        assertEquals('a', m.get(KeyEvent.KEYCODE_A, 0)); assertEquals('A', m.get(KeyEvent.KEYCODE_A, KeyEvent.META_SHIFT_ON)); assertEquals('@', m.get(KeyEvent.KEYCODE_2, KeyEvent.META_SHIFT_ON)); assertEquals('\n', m.get(KeyEvent.KEYCODE_ENTER, 0));
    }

    public void testItTypes() {
        int id = keyboard().getId(); HelloActivity a = open(); List<Integer> from = new ArrayList<>(); a.name.setOnKeyListener((v, key, e) -> { from.add(e.getDeviceId()); return false; });
        press(a, id, KeyEvent.KEYCODE_A, KeyEvent.META_SHIFT_ON | KeyEvent.META_SHIFT_LEFT_ON); press(a, id, KeyEvent.KEYCODE_D, 0); press(a, id, KeyEvent.KEYCODE_A, 0);
        assertEquals("Ada", a.name.getText().toString()); assertEquals(6, from.size()); for (int one : from) assertEquals(id, one);
        a.finish();
    }

    /** Android gives every injected event the virtual keyboard's id, also one that names another. */
    public void testWhatATestInjectsIsTheVirtualOnes() {
        int id = keyboard().getId(); HelloActivity a = open(); List<Integer> from = new ArrayList<>(); a.name.setOnKeyListener((v, key, e) -> { from.add(e.getDeviceId()); return false; });
        long t = SystemClock.uptimeMillis(); for (int action : new int[] {KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP}) getInstrumentation().sendKeySync(new KeyEvent(t, SystemClock.uptimeMillis(), action, KeyEvent.KEYCODE_B, 0, 0, id, 0, 0, InputDevice.SOURCE_KEYBOARD));
        getInstrumentation().sendKeyDownUpSync(KeyEvent.KEYCODE_C); getInstrumentation().waitForIdleSync();
        assertEquals("bc", a.name.getText().toString()); assertEquals(4, from.size()); for (int one : from) assertEquals(KeyCharacterMap.VIRTUAL_KEYBOARD, one);
        // A shortcut is the window's work, after the key found nobody: it takes the way of an injected one
        int ctrl = KeyEvent.META_CTRL_ON | KeyEvent.META_CTRL_LEFT_ON; for (int action : new int[] {KeyEvent.ACTION_DOWN, KeyEvent.ACTION_UP}) getInstrumentation().sendKeySync(new KeyEvent(t, SystemClock.uptimeMillis(), action, KeyEvent.KEYCODE_A, 0, ctrl));
        getInstrumentation().waitForIdleSync(); assertEquals("Ctrl+A", 2, a.name.getSelectionEnd() - a.name.getSelectionStart());
        a.finish();
    }
}
