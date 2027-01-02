# For agents

`blinkrun android` runs an Android app's instrumented tests (`androidTest`) in a Linux process instead of an emulator. If you were asked to **integrate it into an
app**, follow this page. If you were asked to **repair or extend it**, read [docs/INTERNALS.md](docs/INTERNALS.md) first.

## Integrate, step by step

Each step says how to know that it worked. Don't go on before it did.

1. **Can this machine?** `blinkrun android setup --check` names all that is missing and the command for each. It wants x86_64 Linux and the system image of the Android SDK (`ANDROID_HOME`). Installing
   packages or SDK parts and `sysctl` change the person's machine: ask first unless you were told to. → prints `nothing is missing`.
2. **Set up**, once per machine: `blinkrun android setup`. It makes `~/.local/share/blinkrun/android` anew (1.8 GB; `BLINKRUN_ANDROID_HOME` is another place) and runs five tests of a small app. If other people or agents
   run devices from that folder now, use another. → ends with `5 passed`. If not, your app is not the reason: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).
3. **Build the two APKs** in the app's repository: `./gradlew :app:assembleDebug :app:assembleDebugAndroidTest`. They must be signed (debug builds are) and hold x86_64 libraries if they hold any native code.
4. **Run everything once**: `blinkrun android test APP TESTS`, as the device the tests were written for (`--screen`, `--locale`, `--font`, `--keyboard`: look at the app's CI and notes). It installs by itself what is new, and ends with the failures by reason.
5. **Sort the failures** as [docs/INTEGRATION.md](docs/INTEGRATION.md#4-sort-what-fails) says: a limit of the device, a test that needs something (a server, an argument, a screen size), or a real bug. Write
   what stays into a list, `Class.test  why`. Run again with `--known LIST`. → exit code 0.
6. **Leave it in the app's repository**: the command with its options in a script, and the list. Add a line about it to the instructions that agents and people read there (`AGENTS.md`, `CLAUDE.md`, README), or nobody finds it. → from any folder, exit code 0.

## Rules

- **A test that fails here isn't broken yet.** Before you change the app or the test, look at [what the device doesn't do](README.md#what-it-doesnt-do), and run it on an emulator if you can.
- **A list of known failures is no bin.** Every line has a reason that you checked. If you don't know it, write `not explained`.
- **Don't make a test pass by waiting longer.** The clock is virtual: sleeping takes no time here and changes nothing about a race.
- **Never kill devices by name.** Others may run theirs on the machine. A device ends with the script that started it.
- **Don't share the system files.** What `setup` makes comes from Google's system image, under the SDK's licence: each machine takes its own. Don't commit or publish it.

## Where things are

`../packages/android/` the command, in Kova, and in `device/` the built parts that the program carries · `host/src/kova/` the system's services in Java · `shim/` the C beneath (Binder, clock, native stand-ins) ·
`examples/hello/` the app that `setup` tries · `tools/` for work on the device itself

After a change in `host/` or `shim/`: `tools/build.sh`, `kova build --release` above, `blinkrun android setup`, the small app's keyboard (`blinkrun android test hello-app.apk hello-tests.apk KeyboardTest --keyboard`, the APKs in `packages/android/device`), then the suite of an app twice and `tools/same.py OUT1 OUT2`. Commit `packages/android/device` with it: a test compares it with the sources.
