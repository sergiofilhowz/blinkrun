# blinkrun android

An Android device in one Linux process, for an app's instrumented tests. No emulator, no KVM, no root, no kernel of its own.

It runs the real thing where that matters: Android 36's own ART, framework, ICU, Skia, fonts and resources, taken from the SDK's system image.
An app's APK and its instrumentation APK run as they are. What an emulator spends most of its memory and time on (a kernel, `system_server`,
SurfaceFlinger, Play services, launchers, a GPU) isn't there; what the app asks of it is answered in the same process.

```
blinkrun android setup                                         # once per machine, some seconds: the system out of the SDK's image
blinkrun android test app-debug.apk app-debug-androidTest.apk  # every class in a device of its own, several at a time
blinkrun android test app-debug.apk app-debug-androidTest.apk com.example.CartTest#addsOne
```

The program carries what runs inside the device: the system's services (`host/`, Java) and the libraries beneath them (`shim/`, C). Using it takes the SDK's system image, `bwrap` and `debugfs`, and neither a JDK
nor an NDK. The command itself is `packages/android`, in Kova.

| Read | For |
| --- | --- |
| [AGENTS.md](AGENTS.md) | the short way, for an agent that is told to integrate or to repair this |
| [docs/INTEGRATION.md](docs/INTEGRATION.md) | putting an app on it, from nothing to CI |
| [docs/REFERENCE.md](docs/REFERENCE.md) | every option, variable, exit code and file |
| [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) | what you see, what it means, what to do |
| [docs/INTERNALS.md](docs/INTERNALS.md) | how it works, and how to teach it what it doesn't know |

## What it costs, measured

One machine, busy with other work in both cases, the same APKs. On an idle one the emulator would be faster and the difference smaller:

| | Emulator | blinkrun |
| --- | --- | --- |
| Until the first test can run | 64 to 68 s | less than 1 s |
| Memory | 5 to 6 GB, 9 GB after 21 classes | 260 to 460 MB each device at its peak, one class of 146 took 774 MB |
| The same 33 classes, one after another | 1,179 s, 3,868 s of CPU | 128 s, 42 s of CPU |

A second app, which it had never seen, ran its 125 tests in 4 s: 117 passed, 7 failed, 1 is ignored by itself. The five classes with the failures were run on an emulator too:
the same result in all 33 tests and the same message in all 7 failures, in 221 s there and 5 s here.

## What it doesn't do

- **A page with a process of its own.** A WebView is the system image's own Chromium, and shows, scrolls, runs and plays its page. But it all happens in the app's process: a page that crashes takes the app along (exit 139, and `kova:` says so),
  and one that hangs can't be ended. No `onRenderProcessGone`, no `terminate()`. What a page draws with WebGL isn't seen.
- **Video and packed sound.** There are no codecs: MediaPlayer, MediaExtractor, MediaRecorder and MediaCodec throw what they throw on a device that lacks the format, a page's `<video>` is an error. Sound itself goes on in time without being heard
  (AudioTrack, AAudio, a page's AudioContext), and a microphone hears silence (AudioRecord, AAudio).
- **Camera, contacts, calendar**, and voices that read a text aloud. Photos, videos and files of MediaStore are there, and begin empty.
- **Turning the screen** (`setRotation`, `UiAutomation.setRotation`). Choose the size at the start with `--screen`.
- **A language or font size by itself.** It is a phone in English (en-US) at font size 1 and time zone UTC, unless `--locale` and `--font` say otherwise.
- **A physical keyboard by itself.** `InputDevice` lists the virtual one only, unless `--keyboard` says otherwise. An emulator always has one, also with `hw.keyboard=no`.
- **GPU.** Pictures are drawn by the CPU (Skia) when somebody asks for one: no shadows of elevation, no blur, no contents of a SurfaceView or a TextureView.
- **The rest of the system.** No other apps (a share or a link to one is kept, as `Instrumentation` monitors see it, and opens nothing), notification shade, permission dialogs, launcher or Play services. Permissions that the manifest asks for are granted.
- **Speed of a phone.** It says nothing of frame times.
- **Other systems.** Only Android 36 (API 36), only on x86_64 Linux.

**The emulator stays the judge**: what passes here and fails there is a bug here. Keep a run on an emulator, every night for example.
