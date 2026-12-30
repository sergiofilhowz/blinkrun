# What the tests want that isn't in git

`tools/check.sh --test` and most comparisons read two folders at the root, `.suites/` and `fonts/`. Git ignores both; links to folders elsewhere do as well.

## `.suites/`

| Folder | What it is | The state that was measured |
| --- | --- | --- |
| `wpt` | [web-platform-tests](https://github.com/web-platform-tests/wpt), the folders in [tools/wpt.txt](../tools/wpt.txt) | `afc95417eede`, 2026-12-27 |
| `test262` | [the tests of ECMAScript](https://github.com/tc39/test262) | `3bdf15a6e251`, 2026-12-21 |
| `html5lib-tests` | [the tests of the HTML parser](https://github.com/html5lib/html5lib-tests) | `c5495c539ca8`, 2026-11-04 |
| `playwright-core` | the npm package `playwright-core`, unpacked | 1.58.2 |
| `ucd16` | the files of `https://www.unicode.org/Public/16.0.0/ucd/`, those of `auxiliary`, `extracted` and `emoji` beside the others | 16.0.0 |
| `cldr47` | the JSON of [CLDR](https://github.com/unicode-org/cldr-json): `supplemental`, `bcp47` and a folder for each locale of `de`, `en`, `es` and `pt` | 47.0.0 |

The first three, in the state above:

```
get() {  # folder, repository, commit
    git init -q .suites/$1 && git -C .suites/$1 remote add origin https://github.com/$2 && git -C .suites/$1 fetch -q --depth 1 --filter=blob:none origin $3
}
get wpt web-platform-tests/wpt afc95417eede8a4adacc640c8e6434f409cf257a && git -C .suites/wpt sparse-checkout set --stdin < tools/wpt.txt && git -C .suites/wpt checkout -q FETCH_HEAD
get test262 tc39/test262 3bdf15a6e251c469fea90cc613486b84272785a7 && git -C .suites/test262 checkout -q FETCH_HEAD
get html5lib-tests html5lib/html5lib-tests c5495c539ca8a79c3c5107f5f14010bcff9a35d5 && git -C .suites/html5lib-tests checkout -q FETCH_HEAD
```

The last two are only read by the scripts that write the tables of `packages/text` and `packages/net`.

## `fonts/`

The fonts of Playwright's image, which every measure and picture depends on:

```
docker run --rm -v "$PWD/fonts:/out" mcr.microsoft.com/playwright:v1.58.2-noble bash -c 'cp -rL /usr/share/fonts/. /out/ && cp -r /etc/fonts /out/etc-fonts'
```

## `tools/project`

The real Playwright, and packages that specs often use, for the tests that hold the library against them:

```
(cd tools/project && pnpm install --ignore-workspace) && kova build --release && (cd packages/play && kova build)
packages/play/oracle/library.sh node      # also expect, runner and pages; `secure` and `server` have two lines each that differ, see PLAY_NATIVE.md
```
