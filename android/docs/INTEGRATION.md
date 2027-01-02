# Putting an app on `blinkrun android`

From an app with instrumented tests to a command that runs them, on a workstation and in CI.

## 1. What the machine needs

| | |
| --- | --- |
| Linux on x86_64 | Tried on Ubuntu 26.04 with kernel 7.0, and nowhere else yet. No KVM, no root for running. |
| `bwrap`, `debugfs` | `sudo apt install bubblewrap e2fsprogs` |
| Android's system image | `sdkmanager 'system-images;android-36;google_apis;x86_64'`, in `ANDROID_HOME` or `~/Android/Sdk` |
| Disk | 1.8 GB for the system, 4 GB while `setup` works; 6 to 8 times the size of the two APKs for each app |
| Memory | 260 to 460 MB for each device at once; a heavy class can take 800 MB |

```
blinkrun android setup --check     # says what is missing, with the command that brings it
blinkrun android setup             # some seconds; ends with 5 passed
```

Ubuntu 24.04 and later let only some programs make user namespaces. If `--check` names that, `sudo sysctl kernel.apparmor_restrict_unprivileged_userns=0` allows it until the next start.

`BLINKRUN_ANDROID_HOME` is where the system goes, `~/.local/share/blinkrun/android` without it. Keep it out of `/tmp` and `/var/tmp`: many systems delete there what nobody touched for some weeks, file by file. Run `setup` again after an update of the system image.

## 2. The two APKs

In the app's repository:

```
./gradlew :app:assembleDebug :app:assembleDebugAndroidTest
```

- `app/build/outputs/apk/debug/app-debug.apk` and `app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk`.
- **Any runner works** that the test manifest names (`AndroidJUnitRunner`, one of your own for Hilt, `InstrumentationTestRunner`). Nothing has to be added to the app.
- **Native code**: the APK needs `lib/x86_64`. Debug builds have all ABIs unless `abiFilters` or `splits` say otherwise. One APK, not a bundle or splits.
- **A library module** has only a test APK, which tests itself: name it alone, `blinkrun android test lib-debug-androidTest.apk`.
- **Test Orchestrator** isn't needed: each class has a new device with empty data. Leave `clearPackageData` out.

## 3. Run

```
blinkrun android test app-debug.apk app-debug-androidTest.apk                                  # all
blinkrun android test app-debug.apk app-debug-androidTest.apk LoginTest CartTest#addsOne       # a class, a test
```

The first run after a build installs the two: 10 to 25 s for APKs of 25 to 60 MB together, less for small ones. After that it begins at once.

- `-j`: devices at once. Half the processors is the default and a good start.
- `--screen 1080x2400@420` is the size and density in px and dpi; the default is that phone. Tests written for a tablet want `--screen 2560x1600@320`.
- `--locale pt-BR` and `--font 1.3` set the language and the font size; the default is en-US and 1.
- `-e key value` hands an argument to the runner. `--grep regex` chooses classes by name.
- It ends with what failed, by reason, the most frequent first. The output folder has a `.txt` with the stacks for each class, `junit.xml` for CI and `results.json` for programs.

## 4. Sort what fails

Go through the groups, biggest first. One reason often holds dozens.

| You see | It is | Do |
| --- | --- | --- |
| `kova: a page in a web view crashed`, exit 139 | a limit, if the test crashes or hangs its page on purpose: the page has no process of its own | known, `a page's own process`. The tests after the crash never ran: run them by name to learn how they stand |
| `kova: … there are no codecs here`, `NAME_NOT_FOUND`, `Failed to instantiate extractor`, a video that never shows its length | a limit | known: `no codecs` |
| `Unknown URL content://com.android.contacts/…` | a limit | known: `no contacts` |
| Something about landscape, or rotation | a limit | known, or `--screen` with the sides exchanged for a class that only wants landscape |
| Google Play services, Firebase, sign-in with Google | a limit, unless the test puts a fake in their place | known |
| A connection refused, `UnknownHostException`, a wait for a server's answer | the test wants a server | [The network](#the-network) |
| `AssumptionViolatedException` (skipped) | the test asks for an argument or another screen | `-e`, `--screen`, or leave it |
| Words, or something that only happens when words are long (a line that breaks, buttons one below the other) | another language or font size than the test was written for | `--locale`, `--font` |
| A physical keyboard isn't there, or a shortcut of one | the device has the virtual keyboard only | `--keyboard` |
| Sizes and places, by a px or a node that isn't on the screen | another screen, or another language | the `--screen`, `--locale` and `--font` of the emulator it was written on |
| An assertion with none of the above | not known yet | [below](#when-nothing-explains-it) |

### When nothing explains it

In this order, the cheapest first:

1. **Is the test older than what it tests?** `git log -3 --format='%h %cd %s' -- THE_TEST THE_SCREEN`. Instrumented tests that seldom run fall behind their screens, and fail on every device.
2. **Did somebody see it fail before?** Search the app's notes, issues and CI for the test's name.
3. **Another device**: `--screen`, `--locale`, `--font`.
4. **An emulator**, for these classes only: `tools/emulator.sh`, then `tools/compare.py`. Fails there too: the test or the app. Passes there: a bug of the device, [INTERNALS.md](INTERNALS.md#when-the-emulator-says-something-else).

Without an emulator, and with nothing found, the reason is `not explained`.

### The list

Write what stays into a file in the app's repository, a line each, with the reason you found. A name without a test stands for the whole class:

```
# Class.test, then why
com.example.HelpScreenTest.aPageThatCrashesIsLoadedAgain  a page's own process
com.example.VideoTest  no codecs
com.example.CartTest.keepsItsPlace  fails on the emulator too
com.example.MapTest.zooms  not explained
```

With `--known FILE` the suite exits with 0 as long as nothing else fails: `7 fail as the list says, 0 beside it`. It also names what is on the list and passes by now: take that off.

**Is it steady?** Run it twice, each round with its own `--output`, and compare: `android/tools/same.py OUT1 OUT2`. A test that changes between rounds is a race, in the app, in the test or here. Repeating it while the machine is busy shows it sooner.

## 5. Keep it in the app's repository

A script with the two builds and the command with its options, and the list beside it:

```bash
#!/bin/bash
# The instrumented tests without an emulator. Arguments go to blinkrun: LoginTest, -j 8, -e key value.
set -e; cd "$(dirname "$0")/../android"
[ -n "$SKIP_BUILD" ] || ./gradlew --console=plain :app:assembleDebug :app:assembleDebugAndroidTest
exec blinkrun android test app/build/outputs/apk/debug/app-debug.apk app/build/outputs/apk/androidTest/debug/app-debug-androidTest.apk \
  --known device-tests-known.txt --output app/build/blinkrun "$@"
```

## 6. CI

**A runner of your own** is the simple way: `blinkrun android setup` on it once, then the script in the job. Publish `junit.xml` as the report and keep the `.txt` files when it fails.

**A runner that is new each time** has to make or restore the system: `BLINKRUN_ANDROID_HOME` can be kept in a private cache. Use the same path and restore the file modes: Android ignores `properties`, without a
word, when others than its owner may write to it. This was not tried on hosted runners yet.

**In containers** `bwrap` needs `--privileged`. Without it `android/tools/docker.sh` runs a single device in a container with no privileges, network or KVM; the command doesn't do that by itself yet.
`android/tools/seccomp.json` is what makes it fast there: Docker's own filter refuses `userfaultfd`, and without that ART runs nothing that was compiled.

Keep a run on an emulator beside it, every night for example.

## The network

A device has a network of its own with nothing on it but itself: a server that the test starts in its own process (MockWebServer) works, all others are refused.

`--network` gives it the machine's network, for a server on `127.0.0.1` (the address `10.0.2.2` of the emulator doesn't exist here: hand the test the address with `-e`).
The clock then stands still while a thread waits for an answer, so a server in real time isn't outrun. Devices that run at once share the server and its data.

## The clock, in one paragraph

When every thread waits, the clock jumps to the next moment somebody asked for: a sleep of a minute takes no time, animations end at once, timeouts come as soon as nothing else can happen. Dates and
`SystemClock` all go along. A test that measures real time (a benchmark) sees numbers that mean nothing; `--real-time` turns the jumps off.
