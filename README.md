# Blinkrun

https://sergiofilhowz.github.io/blinkrun/

Runs Playwright test suites with the browser inside the program: one native binary, written in [Kova](https://github.com/kovalang-org/kova), without Node, Chromium or the DevTools protocol. Where a standard
and Chromium differ, it does what Chromium 145 does.

```
blinkrun test                 # or `blinkrun web test`; in a folder with a playwright.config.ts: the same configuration, specs and npm dependencies
blinkrun test --help          # Playwright's options, and a few of our own (--serve, --worker-memory, --file-order)
blinkrun android test APP.apk TESTS.apk    # an Android app's instrumented tests, without an emulator: android/README.md
blinkrun ios test             # an iPhone app's tests, compiled from its Swift, without Xcode or a Mac: ios/README.md
```

## Install

```
curl -fsSL https://sergiofilhowz.github.io/blinkrun/install.sh | sh
```

It takes the latest [release](https://github.com/sergiofilhowz/blinkrun/releases), checks its SHA-256 and puts the program in `~/.local/bin`; `BLINKRUN_BIN` names another folder and
`BLINKRUN_VERSION` another version. [install.sh](site/install.sh) is short, if you want to read it first.

- x86-64 Linux with glibc 2.34 or later: Ubuntu 22.04, Debian 12, RHEL 9, Amazon Linux 2023 and newer.
- Pages need fonts, which a bare container doesn't have: `apt-get install fonts-liberation`, or `dnf install liberation-fonts`. For the pictures that Playwright's own
  image gives, use that image.

## Build

```
kova build --release          # Kova 0.3.2 or 0.3.3; writes kova-out/release/blinkrun: 57 MB, 12 MB with zstd -19
tools/check.sh --test         # what is committed: every package checked and tested; wants what docs/SUITES.md names
```

The C compiler must know `#embed`: GCC 15 or Clang 19. `tools/dist.sh` makes what a release has, in a container, so that it runs on older systems too.

## What it costs, measured

One real suite, 370 desktop tests, 4 CPUs, trace and video on, a quiet machine (2026-12-28):

| | Blinkrun, 12 workers | Playwright 1.58.2 and Chromium, 3 workers |
| --- | --- | --- |
| Time | 59 s | 311 and 335 s |
| CPU | 157 s | 935 and 1,019 s |
| Memory, peak of all | 2.6 GB | 2.7 GB |

## What it doesn't do

- Browsers other than Chromium; systems other than x86-64 Linux.
- `file://` pages: `page.goto` answers `net::ERR_FILE_NOT_FOUND`. Serve the folder instead.
- WebGL draws nothing but the colour of `clear`; no sound is computed.
- The rest: [docs/PLAY_NATIVE.md](docs/PLAY_NATIVE.md#known-differences-from-playwright) and [packages/web/README.md](packages/web/README.md).

**Chromium stays the judge**: what passes here and fails there is a bug here. Keep a run on Chromium, every night for example.

## Where things are

| | |
| --- | --- |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | the parts and the contracts between them |
| [docs/PLAY.md](docs/PLAY.md), [docs/PLAY_NATIVE.md](docs/PLAY_NATIVE.md) | the Playwright side |
| [docs/WEB.md](docs/WEB.md) | the browser side |
| [docs/KOVA_NOTES.md](docs/KOVA_NOTES.md) | what is easy to trip over in Kova |
| [android/](android/README.md) | Android: what runs inside the device, and how to use it; the command is `packages/android` |
| [ios/](ios/README.md) | `blinkrun ios`: an iPhone app compiled from its Swift, shown and tested on Linux, with nothing of Apple's and no toolchain |
| [docs/SUITES.md](docs/SUITES.md) | the public suites and the fonts that the tests want, and where to get them |
| [site/](site/index.html) | the landing page; `cd site && ../kova-out/release/blinkrun test` tests it, `site/art/make.sh` makes its pictures again, and a push to `main` puts it on GitHub Pages |

## Licence

[MIT](LICENSE), but for the code of others, which keeps its own. [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) names all of it, says where it is and has the
texts; it goes with every copy of the program, also with the binary alone. Two files are under the LGPL: Blink's style sheet for HTML and the sine and cosine.

Playwright is a trademark of Microsoft; Chromium and Android are trademarks of Google. Blinkrun is independent of both.
