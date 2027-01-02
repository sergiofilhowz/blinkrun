# How it works, and how to teach it more

## The pieces

| Piece | What it does |
| --- | --- |
| `packages/android/src/box.kova` | A `bwrap` sandbox with the system at its own paths, `/data` in memory, a network of its own, and `app_process64` in it. `tools/docker.sh` does the same with a container. |
| `shim/binder.c` | Loaded first (`LD_PRELOAD`). The Binder driver, ashmem, users and priorities, as Android's C++ expects them. |
| `shim/clock.c` | The device's clock, and whose turn it is. |
| `shim/crash.c` | Says where a crash was; there is no `debuggerd`. |
| `shim/pages.c`, `shim/gles.c` | The render thread that a web view draws its page on, and the GPU's driver beneath it, which draws nothing: Chromium gives its pictures to the CPU when a picture is asked for. |
| `shim/stack.c` | Chromium runs scripts on threads that want a deeper stack than bionic's. |
| `shim/aaudio.c` | `libaaudio.so`: a loudspeaker and a microphone as time, for native code. |
| `shim/natives.c`, `Natives.java` | Stand-ins for native methods that talk to SurfaceFlinger, the GPU and sensors. |
| `host/src/kova` | The system's services in Java, in the app's own process. |
| `tools/stubs.py` | Makes the class path that the host compiles against from the system's own DEX, hidden members included. |

In `host/src/kova`:

| File | Holds |
| --- | --- |
| `Device.java` | `main`, the list of services, settings, the activity manager, the limit and the last lines |
| `Fake.java` | what a service is made of |
| `Packages.java` | the package manager; the two APKs, read by the framework's own parser |
| `Activities.java`, `Token.java` | the stack of activities, told to the real `ActivityThread` as transactions |
| `Screen.java`, `Edges.java` | the display, windows, pictures; the bars and the keyboard |
| `Automation.java` | what a test does from outside: `UiAutomation`, touches, keys, shell commands, screenshots, the accessibility tree |
| `Messages.java`, `Notices.java` | broadcasts, the app's services, content observers; notifications |
| `Net.java`, `Sound.java` | one Wi-Fi with an airplane mode; AudioRecord and AudioTrack as time without sound, and who plays |
| `Clips.java` | the clipboard, and what is dragged |
| `Media.java` | MediaStore, its files and its index |
| `Keys.java` | the keystore: keys that live as long as the device |
| `Web.java` | the web view's package, and who may load it |
| `Codecs.java` | that there are none |
| `Render.java` | animators that Android runs on its render thread |

All of it is one process. There is no `system_server`: `ServiceManager` hands the app a proxy, and a call to a "system service" is a Java call in the same VM.

## Why a round is like the last one

A test says the same every time only if nothing in it hangs on how fast or how busy the machine is. So:

- **Waiting takes no time.** When every thread sleeps, the clock jumps to the next moment somebody asked for, a timer that is a file (`timerfd`, which Chromium lives by) among them.
- **Working takes little.** While anybody works the clock goes at an eighth of the machine's pace; after half a second without a jump at the machine's, less what other programs took.
- **One processor.** The app's thread and the test's come before all others on it, so short works always happen in the same order. Whoever works for 200 ms without a rest gets another processor until it sleeps again.
- **A frame outlasts its beat**, as it does on the emulator: what the app posts within a frame always comes after the next one. With a web view, which asks for frames without end, one that follows a frame in which nothing was drawn comes at its own beat, and the app is idle between the two.
- **The test goes on first** after each thing it hands to the app's thread, up to where it waits again.
- **The limit of a class** (`--timeout`) counts the seconds the device worked or stood still, not those other programs kept it from the processor.

Keep to them. A change that makes one test pass by moving one of these usually makes another one waver: compare several rounds with `tools/same.py`, some of them on a busy machine.

## When the emulator says something else

1. **Make it small.** One test: `blinkrun android test APP TESTS com.example.SomeTest#oneTest --log`. Read the `.txt` (stack, `kova:` lines) and the `.log` (Android's own).
2. **Ask what nobody answered**: `--set KOVA_TRACE=1`, then `grep '^kova: ' OUT/….txt`. Each call to the system that got an empty answer is named once:

   ```
   kova: IPackageManager.getComponentEnabledSetting -> int
   kova: no service netstats
   ```

   Most of these are harmless; every run has dozens. Look for the one that belongs to what the test does.
3. **Find what Android does.** The device runs the real framework, so its source (AOSP, Android 16) says what the caller expects. The other half of the truth is a run on the emulator with the same APKs.
4. **Ask the clock** if it hangs or comes in another order: `KOVA_CLOCK_LOG=2` (every long jump, who waits for what), `KOVA_MESSAGES=1` (what the app's thread does, one by one), `KOVA_METHODS=1` with `tools/calls.py`.
5. **Give the answer Android gives**, not the one that makes this test pass. Then `tools/build.sh`, `kova build --release`, the test, `blinkrun android setup`, and the suite of an app compared with the round before.

## A service answers nothing

A service is a `Fake`: a proxy of the service's interface. A method that isn't named gets the empty answer of its type (`null`, `0`, `false`, an empty list), and an answer to a callback object is "nothing", at once. `on` names a method and gives its answer; `a` holds the arguments:

```java
put("power", new Fake(IPowerManager.class).on("isInteractive", a -> true).on("isDisplayInteractive", a -> true));
```

- **The service is there and a method matters**: add an `.on(…)` where the service is made. Those with a file of their own are above; the others are in `Device.install()`.
- **`kova: no service NAME`** and the app fails for it: add `NAME interface.Name` to the long list at the top of `Device.install()`. All its methods answer empty then. Give it a `put("NAME", new Fake(…).on(…))` of its own when that isn't enough.
- **Exact names and signatures**, hidden ones too: `python3 tools/dexsig.py ~/.local/share/blinkrun/android/root/system/framework/framework.jar 'android.content.IClipboard' 'Primary'`. Interfaces that moved into a module are in `root/apex/*/javalib/*.jar`.
- **An answer that comes later** (the network that returns, a keyboard that slides) goes through `Device.system(ms, () -> { … })`: it is kept by the device's clock and in order. Never start a thread that sleeps, and never use the machine's time.
- **What the app hears back** goes the way the system sends it: a broadcast (`Messages.broadcast`), a transaction (`Activities`), a callback of the interface. Don't call the app's code directly.

## A native method is missing

`UnsatisfiedLinkError`, or a crash in `libandroid_runtime.so` because something it talks to isn't there.

- **Its result doesn't matter**: add the class to the list in `Natives.install()`. All its native methods become stand-ins; `kind()` chooses which by the name and the return type (`0`, `1`, a new handle, a finalizer that does nothing).
- **Its result matters**: write a class with static methods of the same names, the object first and then the arguments, and hand both to `ours(Target.class, Ours.class)`, as `Sound.Record` does for `AudioRecord`. It says on the way if a name fits nothing.

## A provider, a shell command

- A system `ContentProvider`: `Device.settings()` is the model, and `getContentProvider` in `Device.java` is where an authority finds it. `Media.java` is a whole one. `contacts` and `calendar` aren't there yet.
- A command that a test gives to `UiAutomation.executeShellCommand`: the `switch` in `Automation.java`. What it doesn't know gets an empty output.

## Rules of the house

- Nothing of a single app in `host/` or `shim/`. Lists and settings of an app live with the app.
- What the device can't do says so at once and clearly. A silent wrong answer costs its reader a day.
- Nothing asks the machine for the time, for its load or for a number by chance.
- Comments say why, in a line.

## Another version of Android

The version is in few places: the image, platform and build tools in `packages/android/src/setup.kova` (with the list of modules) and `tools/build.sh`, and all interfaces the host names. `tools/build.sh` finds signatures that
changed; the suite of an app finds the rest. Only API 36 was ever tried.
