# Troubleshooting

First: does `blinkrun android setup` end with `5 passed`? If not, look under **The machine**. If it does, the machine is fine: **The app**.

To see more of one class: `blinkrun android test APP TESTS com.example.SomeTest --log` leaves its output (`.txt`) and its Android log (`.log`) in the output folder.

## The machine

| You see | Why | Do |
| --- | --- | --- |
| `bwrap: setting up uid map: Permission denied`, `No permissions to create new namespace` | Ubuntu 24.04 and later restrict user namespaces | `sudo sysctl kernel.apparmor_restrict_unprivileged_userns=0`, or run a device with `android/tools/docker.sh` |
| `no Android in … yet` | `BLINKRUN_ANDROID_HOME` isn't what it was for `setup` | set it for every command, or leave it alone everywhere |
| Nothing at all is printed, exit 0. The log says `ro.product.cpu.abilist64 is not expected to be empty` | `BLINKRUN_ANDROID_HOME/properties` may be written to by others than its owner (a copy or a cache lost its mode), and Android ignores it | `chmod 644 $BLINKRUN_ANDROID_HOME/properties` |
| `ran without its compiled code` in Docker, and the log says `read barrier state mismatch` | the container's filter refuses `userfaultfd` | use `android/tools/docker.sh`, or `--security-opt seccomp=android/tools/seccomp.json` |
| It worked for weeks, and now a font, a class or a library isn't found | the system lies in `/tmp` or `/var/tmp`, and a clean-up took files that nobody had read for long | `blinkrun android setup` again, with `BLINKRUN_ANDROID_HOME` elsewhere |
| `nothing came out of the image` | another image than the one asked for, or half a download | install `system-images;android-36;google_apis;x86_64` again |
| A class `kova.…` isn't found | the folder `parts` lost files | delete `BLINKRUN_ANDROID_HOME/parts`: the next command writes it again |

## The app

| You see | Why | Do |
| --- | --- | --- |
| `No APK Signature Scheme v2 signature` | the APK isn't signed | build debug, or sign it with `apksigner` |
| `Failed to read manifest` | not an APK, or a split of one | one universal APK |
| `has native code and none of it for x86_64` | `abiFilters`, `splits` or a library without that ABI | add `x86_64` to the debug build |
| `ran without its compiled code`, `was not compiled` | the device's compiler refused an APK | the `.txt` the message names says why |
| `ClassNotFoundException` of a test class | the test APK is older than the app's, or the other way round | build both, install both |
| `the APK names no tests` | the runner stopped before it began | read what is printed below that line |
| Exit 71, `kova: the app crashed` | an exception nobody caught in the app | the stack follows that line. If it ends in `android.…` with a `null` from a service, the device lacks an answer: [INTERNALS.md](INTERNALS.md#a-service-answers-nothing) |
| Exit 72 | the class didn't end in its time | `android/tools/hang.py OUT`, then the stacks in the `.txt`. Waiting for a socket: it wants a server. Calculating: `--timeout 200` |
| Exit 139 | native code crashed | the end of the `.log` has the backtrace. If the `.txt` says `a page in a web view crashed`, the page did it: on a device it has a process of its own |
| Passes alone, fails in the suite | with `--network`, devices share a server. Else it hangs on order or load | a server for each device, or `-j 1`; then `android/tools/same.py` over several rounds |
| Fails here, passes on the emulator | a bug or a limit of the device | [INTERNALS.md](INTERNALS.md#when-the-emulator-says-something-else) |
| A test wants words of another language | the device speaks English | `--locale pt-BR` |
| `InputDevice.getDeviceIds()` has no physical keyboard: `NoSuchElementException`, a `null` | the device has the virtual one only | `--keyboard` |
| Times that make no sense | the clock is virtual | `--real-time` for a measurement |
| Slow with many devices at once | more devices than processors | `-j` at half the processors |
