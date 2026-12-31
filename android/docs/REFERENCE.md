# Reference

## `blinkrun android setup [--check]`

Takes the system out of the SDK's image into `BLINKRUN_ANDROID_HOME` and tries it with a small app. Some seconds; 1.4 GB, 4 GB while it works. The new system takes the old one's place only when all of it is
there; devices that run at that moment lose theirs. `--check` only says what is missing. Exit 1: something is missing, or the small app failed; 2: a step failed.

## `blinkrun android test APP TESTS [CLASS[#TEST]…]`

Installs the two APKs if they aren't yet (laid out as on a device, compiled ahead of time), asks the runner for its tests, and runs each class in a device of its own. A class by its simple or full name. A
library's tests have one APK: name it alone.

| Option | |
| --- | --- |
| `-j`, `--workers N` | devices at once (half the processors). 260 to 460 MB each |
| `-g`, `--grep REGEX` | only classes whose full name has this |
| `--test-list FILE` | only the classes in the file, simple or full names, one in each line |
| `--known FILE` | what is known to fail: `Class.test`, or a class for all that is in it, then why; `#` begins a comment |
| `--timeout SECONDS` | limit of a class (60). Counts the seconds the device worked or stood still, not those other programs kept it waiting. Three times as long by the wall ends it in any case |
| `--output FOLDER` | where the results go (`test-results/android`) |
| `--log` | keep each class's Android log, `CLASS.log` |
| `-e KEY VALUE` | an argument for the runner, as in `am instrument -e`; more than once |
| `--screen` | width x height @ dpi (`1080x2400@420`) |
| `--locale` | the language, or several in order (`en-US`; `pt-BR,en-US`) |
| `--font` | the font size (`1`) |
| `--keyboard` | a physical keyboard (US English) beside the virtual one, as every emulator has. What a test injects (`sendKeySync`, `UiAutomation`, `input keyevent`) comes from the virtual one all the same, as on Android |
| `--network` | the machine's network |
| `--real-time` | the clock doesn't jump: for a measurement |
| `--set NAME=VALUE` | a switch of the device, below; more than once |
| `--traces FOLDER` | what the device sees as `/data/trace`: `KOVA_METHODS` and `KOVA_COPIES` write there |

| Exit | |
| --- | --- |
| 0 | all passed, but for what `--known` names |
| 1 | a failure, a class that was cut |
| 2 | wrong arguments, no system, APKs the device can't read, no tests |
| 130 | stopped by Ctrl-C |

It leaves in the output folder: `CLASS.txt`, what `am instrument -r` prints and then the device's own lines; `junit.xml` for CI; `results.json` for programs; `tests.txt`, what the runner named.

`results.json`: `{class: {tests: {test: pass|fail|error|skipped|ignored|crash}, trace: {test: stack}, code, wall, cpu, declared}}`. `crash`: the test began and never ended. `declared` more than there are `tests`: the rest never ran. A stack is cut after 4,000 characters; `OUT/<class>.txt` has it whole.

## `blinkrun android shell [APP TESTS] [COMMAND…]`

A shell in the system, or a command: `blinkrun android shell getprop ro.build.version.release`. With two APKs they are in `/data/app`.

## What a device ends with

`code` in `results.json`:

| | |
| --- | --- |
| 0 | the instrumentation ended, whatever its tests said |
| 70 | it couldn't start: an APK without a signature or an `<instrumentation>`, a runner that isn't there |
| 71 | the app crashed; the stack is in the output, after `kova: the app crashed` |
| 72 | the limit (`KOVA_STACKS`): the output has the stack of every thread |
| 124, 137 | the limit by the wall (`T`); in a container, 137 is also the memory (`MEM`) |
| 139, 134 | native code crashed; the log has the backtrace |

The last lines: `kova: 206 ms, 62 frames, 0.252 s cpu, peak 211 MB, clock 62820 ms` is the machine's time, the frames, the processor, the memory and the device's own time. `ran without its compiled code`: see [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Switches of the device

For `--set`:

| | |
| --- | --- |
| `KOVA_TRACE=1` | names each call to the system that nobody answers yet |
| `KOVA_MESSAGES=1` | each message of the app's thread, with its time |
| `KOVA_METHODS=1` | every call from the first focus on, into `--traces`, for `calls.py` |
| `KOVA_COPIES=1` | keeps each picture that a test takes, in `--traces` |
| `KOVA_SAMPLE=Instr` | where threads whose name begins so spend their time |
| `KOVA_CLOCK_LOG=1` | what held the clock; `2`: every long jump and who waits for what |
| `KOVA_CLOCK_RATE=8` | how many times slower the clock goes while somebody works |
| `KOVA_CPU=n\|all` | the processor of the device; `all`: no order between threads, more speed for a single class |

## Tools

For work on the device itself, in `android/tools`. They need `python3`, and some the SDK.

| Tool | Does |
| --- | --- |
| `build.sh` | Builds what the program carries, after a change in `host/`, `shim/` or `examples/hello`. JDK, NDK, platform 36, build tools |
| `same.py OUT... [--known FILE]` | Compares rounds test by test, and what fails with what is known. Exit 1: a difference |
| `hang.py OUT` | Where each class that was cut stood |
| `emulator.sh APP TESTS LIST OUT` | The classes of a list on an emulator that it starts and stops itself (`AVD`, `AVDS`, `PORT`). Needs KVM and systemd |
| `compare.py OUT EMULATOR_OUT` | A round here against a round of `emulator.sh` |
| `calls.py TRACE REGEX [N]` | The calls in a trace of `KOVA_METHODS`, with their stacks |
| `dexsig.py JAR CLASS_REGEX [MEMBER_REGEX]` | The signatures of a DEX, hidden ones included |
| `docker.sh [-e KEY VALUE]...` | One device in a container, where `bwrap` may not run. `MEM` (512m), `CPUS` (2), `IMAGE` (busybox) |
| `memory.py [SECONDS]`, `peek.py [THREAD]`, `meter.sh LABEL COMMAND...` | What running devices take; what their threads do; what a command costs |

## Folders

`BLINKRUN_ANDROID_HOME`, or `~/.local/share/blinkrun/android`: `root/system`, `root/apex` (Android), `classes` (its boot class path), `properties` (mode 644), `linkerconfig`, `parts` (what the program carries, a folder for each build of it), `ready`.

`~/.cache/blinkrun/android`: a folder for each file of tests, by its path, with the two APKs as installed: `app/` and `tests/`, each with `base.apk`, `lib/x86_64`, `oat/x86_64`, and `app.txt`, `tests.txt`, what the compiler said. 6 to 8 times the size of
the APKs. Any of them may be deleted while no tests run. Inside a device `/data` is in memory and goes with it.
