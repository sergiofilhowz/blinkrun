# web

The page: the window, the document, the DOM interfaces, loading, events and everything a script can see. [docs/WEB.md](../../docs/WEB.md)
says how the parts fit together and who writes what.

## core

The document, its elements and events, styles as scripts see them, loading, frames and windows, geometry, observers, scrolling and selection.
Of each part of the web platform tests: what Chromium 145 passes, and what of that we pass too. 2026-12-28:

| Tests | We pass | Chromium passes |
|---|---|---|
| `dom` | 59,519 | 59,931 |
| `shadow-dom` | 14,099 | 14,232 |
| `custom-elements` | 4,211 | 4,234 |
| `domparsing` | 821 | 847 |
| `selection` | 34,314 | 34,336 |
| `html/syntax` | 8,452 | 8,483 |
| `html/dom/documents`, `html/semantics` without the parts below | 3,400 | 3,504 |
| `html/webappapis` | 1,456 | 1,515 |
| `css/cssom` | 3,747 | 3,833 |
| `css/cssom-view` | 1,611 | 1,719 |
| `css/selectors` | 5,047 | 5,056 |
| `resize-observer` | 57 | 74 |
| `intersection-observer` | 258 | 336 |
| `uievents` | 255 | 261 |
| `webstorage` | 1,292 | 1,292 |

```sh
cmd/wpt/run.sh dom                          # a line for each file
cmd/wpt/run.sh --tsv dom > ours.tsv         # a line for each subtest
cmd/wpt/chromium.sh dom > chromium.tsv      # the real one's
cmd/wpt/compare.py ours.tsv chromium.tsv    # how much of what it passes we pass; -m tells the others, with their messages
```

Tests that Chromium fails, that need a server written in Python, or a second origin with a certificate, don't count on either side.

Tests may open windows: the runner gives each a tab, and they see into each other.

Tests may open windows: the runner gives each a tab, and they see into each other.

What most of the misses want, and we don't have:

- `Observable` (251), `interestForElement` (45), CSS modules (16), the Navigation API, typed OM (`attributeStyleMap`, `CSSUnitValue`), `document.all`, the
  members of `@page`, `@namespace`, `@counter-style` and `@font-feature-values` rules, `::target-text`.
- `idl/MISSING.md` lists every member that has only its name: `'setHTML' in element` is true, but a call throws a `TypeError` ("blinkrun: Element.setHTML is not
  there yet"), or rejects where it gives a promise, and an attribute is undefined. Among them are `setHTML`, `parseHTML`, `Sanitizer` and `requestPointerLock`.
- The pictures of a view transition: `startViewTransition` has Chromium's times and order, but nothing is painted of it.
- What `moveBefore` keeps: the element moves, also in and out of shadow trees, but focus, selection, pointer capture, running animations and
  transitions, a modal dialog's place and the document of an `<iframe>` start anew, as with `insertBefore` (34).
- `scrollIntoView` in vertical and right-to-left writing (48), the scroll size of `contain: layout` (24), `reading-flow` (41).
- Media that wait while the page isn't visible (24).
- The document that a frame had before it went elsewhere: who still holds it finds it empty. That of a frame that was removed stays whole.
- Order and time: tasks of several frames run frame by frame, not in the order in which they were posted; a slow style sheet in `<body>` doesn't stop
  the parser; pictures of `<style>` are asked for before a slow sheet of the head is there; `ch`, `ex`, `cap` and `lh` ask for no web font by
  themselves; `document.body` of a window whose first page is on its way is null.
- `rootBounds` for observers in frames; `trackVisibility` for what a filter or another element covers (78 with the rest of `intersection-observer`).
- 54 of the misses among the image maps are one file, `hash-name-reference.html`, whose image our copy of the suite lacks. Asked by themselves, its
  documents answer alike in both browsers; why they don't in the runner is not known.

## graphics

Images, canvas, fonts, media, WebGL as far as a page can ask about it, the DOM of SVG, and the picture of a page. Everything is
measured against the Chromium 145 of Playwright 1.58 on Linux (`headless_shell`), not against a specification.

### How to use it

```kova
// `rect`, `full_page`, `scale`, `background: false` for a transparent ground, `hide_caret`, `stop_animations`.
let picture: web::Picture = tab->paint(web::Paint{ full_page: true, scale: 2.0, .. })
```

Scripts do the rest. Nothing here works ahead:

- An image file is kept as its bytes. Its head gives the size; px are decoded when something draws or reads them, and the machine
  keeps them by content for all pages.
- A canvas writes down what is drawn (`DrawLog`). Px are made when somebody asks: `getImageData`, a file of it, another canvas, a
  screenshot.
- The images of styles are asked for when a style that uses them is computed, a font when a layout or a canvas has text for it. Where
  nobody measures the page, `far_pictures.kova` looks by itself after a change, also while the page still loads.
- A player decodes nothing. The head of the file gives length and size, and a clock plays it with a timer only while it plays.
- `document.fonts.ready` settles after `load` and a layout, or before it when faces came that the text needs. `Tab.has_fonts_ready` says
  so to the outside. In a worker it settles only when a face ended.

### How it is made

| Files | |
|---|---|
| `images*`, `image_maps` | `<img>`, `srcset`, `sizes`, `<picture>`, lazy loading, `decode()`, images of styles, SVG images, `usemap` |
| `canvas*`, `bitmap` | 2D contexts, `Path2D`, text, filters, `OffscreenCanvas` here and in workers, `ImageBitmap`, `ImageData`, tainting |
| `fonts*` | `@font-face`, `FontFace`, `document.fonts`, and the measures that `ch`, `ex`, `cap` and `lh` need |
| `media*` | `<video>`, `<audio>`, `<source>`, tracks and WebVTT, the clock; `matchMedia` and `CSS` too, which have only the name in common |
| `webgl`, `lib/webgl*` | WebGL 1 and 2: every constant, limit, extension, state and error of SwiftShader; shaders are read, not run |
| `lib/audio*`, `lib/media_*` | Web Audio, media session, streams and devices, for scripts that expect them |
| `svg_dom`, `lib/svg*` | lengths, points, lists and matrices of SVG, `getBBox`, `getPointAtLength`, places of characters |
| `graphics_geometry`, `graphics_matri*` | `DOMRect`, `DOMQuad`, `DOMMatrix` |

`lib/webgl_tables.js` comes from `tools/webgl.py`, which asks Chromium for it.

### Compared with Chromium

```sh
kova test cmd/ask                                    # every page of pages/, against what Chromium said
tools/ask.py graphics/NAME                           # asks Chromium, writes pages/graphics/NAME.txt
kova-out/release/ask pages/shots/NAME.html out.png   # a picture as the tests take it
```

On 2026-12-28:

| | Equal to Chromium |
|---|---|
| `pages/graphics`: 46 pages with 2,246 answers | all but the 17 that `pages/known.txt` explains |
| `pages/shots`: 27 pictures | all, within the px that each page allows itself (`differs`) |
| Lengths and boxes of 283 paths of a real app's icons | all |
| A page in a PDF viewer (pdf.js), 921,600 px | 921,179 equal, 415 within 3 levels, 6 within 32 |

Of the web platform tests, what Chromium passes and we pass too:

| Tests | We pass | Chromium passes |
|---|---|---|
| `html/semantics/embedded-content/the-img-element` | 1,512 | 1,518 |
| `…/media-elements`, `image-maps`, `the-object-element`, `the-embed-element` | 737 | 824 |
| `…/the-video-element`, `the-audio-element` | 31 | 31 |
| `…/the-canvas-element` | 68 | 70 |
| `css/css-fonts` | 8,153 | 8,266 |

`html/canvas` and `css/css-font-loading` are not in the sparse checkout of `.suites/wpt`; `pages/graphics` stands in for them. 54 of
the 176 answers of `image-maps` fail only because `/images/threecolors.png` is not in it either: with a picture of that size all
176 pass.

### What is missing

- **WebGL draws nothing** but the colour of `clear`. three.js runs without an error and its canvas stays empty.
- **Sound and video have no content**: frames are not decoded, `AudioContext` computes silence, and there is no `MediaSource`,
  `MediaRecorder` or audio worklet.
- **A page whose head waits for a sheet gets frames already**: `requestAnimationFrame`, observers, and the pictures of the styles that
  are there. Chromium makes none before the sheet is there or applies no more. Fonts do wait for it (`is_dark`).
- An iframe may play although it is hidden (24 of the misses above).
- **Faces are matched by italic or not**, never by the angle of `oblique` (46 of `css-fonts`), and `font-family: serif` without
  quotes finds a face that is named `serif` (14).
- SMIL, the density in EXIF, HTML inside `foreignObject` for `innerText`, `currentScale` of an `svg`.
- WebP files that a canvas writes are lossless, whatever quality was asked for; the bytes of PNG and JPEG files aren't Chromium's.

What looks like a mistake and isn't: an element that is full screen in an iframe fills only the iframe, and Escape doesn't end
full screen. Headless Chromium does the same.

## animations

`src/animations*.kova`: `element.animate`, `getAnimations`, `Animation`, `KeyframeEffect`, `CSSTransition`, `CSSAnimation`,
`DocumentTimeline`, their promises and events, and the part of the frame loop that moves them. The model is the style engine's: a
transition, a rule's animation and a script's are one thing there, and this puts the interfaces on it. A page asks for a frame
only while something it shows changes; else the loop sleeps until the next event is due.

What a frame costs on a page of 2,084 elements, one of which moves:

| | |
|---|---|
| `opacity`, by a script's animation | 5 to 7 µs |
| `opacity`, by a script that sets the style | 12 µs |
| `transform` | 104 to 108 µs, no layout |
| `width` | 120 to 145 µs with its layout |

| Web platform tests | We pass | Chromium passes |
|---|---|---|
| `css/css-transitions` | 2,948 | 2,954 |
| `css/css-animations` | 1,215 | 1,220 |
| `web-animations` | 3,841 | 3,848 |

Missing: `ScrollTimeline` and `ViewTimeline`, setting `rangeStart` and `rangeEnd`, and a `KeyframeEffect` for an element of another
frame's window.

## input

What a person does to a page, and what the page makes of it: mouse, wheel, keyboard, touch, pen, HTML drag and drop, focus, forms,
editing, the clipboard, dialogs and popovers. All events come trusted, in the order and with the values that Chromium gives them.

A tab takes them the way Playwright's drivers send them: `Tab.mouse`, `wheel`, `key`, `touch`, `insert_text`; a drag comes of the
mouse. Modifiers there are the protocol's (Alt 1, Control 2, Meta 4, Shift 8). `input_actions.kova` has what a driver does to an
element at once: `focus`, `set_value`, `set_checked`, `set_files`.

| Files | |
|---|---|
| `input*`, `mouse`, `wheel`, `touch*`, `keys*` | From what comes in to events and their default actions; hover, clicks, scrolling |
| `drag*` | Dragging text, links, images and `draggable` things, within a page and from outside |
| `focus*` | Who has the focus, the order of Tab, frames, `:focus-visible` |
| `forms*`, `selects*`, `activation` | Values, checks and their messages (English and Brazilian Portuguese), submission, files, dates |
| `passages`, `caret*`, `selecting*` | The text as a caret goes through it, places and lines, selecting by mouse and keys |
| `typing`, `rich_*`, `commands*`, `undo` | Editing in fields and in `contenteditable`, `execCommand`, input methods, undoing |
| `clipboard*` | Copying, cutting, pasting, `navigator.clipboard`, markup as Chromium writes it |
| `dialogs`, `dialog_element`, `popover*`, `close_watchers`, `invokers` | `alert` and its kin, `<dialog>`, popovers, Escape |

Checked against Chromium 145 itself: `src/testdata/input/NAME.jsonl` holds pages and what is done to them, `NAME.answers` what the
events, values and places were there. `compare.py NAME…` plays them here and tells the differences: 3,494 of
3,840 pages, in 87 files, tell the same. Of the web platform tests, what Chromium passes and we pass too, on 2026-12-28:

| Tests | We pass | Chromium passes |
|---|---|---|
| `editing`, `html/editing` | 102,835 | 103,036 |
| `selection` | 34,314 | 34,336 |
| `html/semantics/forms` | 4,667 | 4,842 |
| `html/semantics/popovers` | 3,607 | 3,622 |
| `input-events` | 2,480 | 2,480 |
| `pointerevents` | 2,344 | 2,364 |
| `custom-elements`: `form-associated`, `state`, `reactions`, `ElementInternals` | 730 | 731 |
| `html/semantics/interactive-elements` | 511 | 518 |
| `focus`, `html/interaction` | 459 | 474 |
| `uievents` | 255 | 261 |
| `shadow-dom/focus`, `shadow-dom/focus-navigation` | 162 | 212 |
| `clipboard-apis` | 105 | 108 |
| `close-watcher` | 62 | 63 |

### What is missing

- `EditContext`, `hidden=until-found` with `beforematch`, `select` with `appearance: base-select`, `reading-flow`, pointer lock,
  `moveBefore` keeping the focus, `DataTransferItem.webkitGetAsEntry`, `webkitEntries`, `webkitRelativePath`, `Range.expand`.
- Pickers of dates and colours are not drawn, and the part of a date that has the focus isn't marked. Fields can be typed into.
- Two fingers don't zoom, a thrown page doesn't go on by itself, and a finger in a frame doesn't scroll what is around the frame. A key
  scrolls at once, not smoothly.
- `selectionchange` comes for a click and for the key right after it; Chromium, which holds tasks back while a person is at it,
  often tells of both once.
- Words of Chinese, Japanese and Thai end where the script's rules say, not where a dictionary would.
- Messages and the order in dates follow the language of the browser, never `lang`, as in Chromium.
- In editors: undoing around an `<hr>`, `<sub>` in what is joined, white space between two `&nbsp;`, the caret after undoing a split.

## data

Everything a page loads, stores and sends: `fetch`, `XMLHttpRequest`, beacons, `EventSource`, `WebSocket`, streams, blobs and files,
`URL` and `URLPattern`, encodings, compression, `crypto`, `localStorage`, IndexedDB, the Cache API, cookies, locks, the origin
private file system, structured clone and messaging, workers of all three kinds, and the timing of resources. `packages/charset` and
`packages/keys` hold the encodings and the cryptography.

The page never reaches the network itself. It gives `IoRequest`s to whoever runs it and takes `IoEvent`s; `packages/play` has the
connections. Tabs of one context share their storage, service workers and shared workers through `Shared`, which the loop lends to the
tab whose turn it is. A script that waits for a request (`importScripts`, `XMLHttpRequest` with `false`) calls `Page.fetch_now`.
What a `blob:` address stands for the page has itself: `IoRequest.Answered` only says that it was asked for, for tests that listen.

Of the web platform tests, over WPT's own server, what Chromium passes and we pass too, on 2026-12-28:

| Tests | We pass | Chromium passes |
|---|---|---|
| `fetch/api` | 1,565 | 1,568 |
| the rest of `fetch` but `metadata`, `fetch-later` and `local-network-access` | 1,052 | 1,111 |
| `xhr`, `workers` | 2,647 | 2,701 |
| `service-workers` | 941 | 963 |
| `websockets`: the rest is `WebSocketStream` | 1,156 | 1,356 |
| `FileAPI` | 1,183 | 1,185 |
| `IndexedDB`, `fs`, `storage` | 3,321 | 3,422 |
| `webstorage`, `url`, `urlpattern`, `encoding`, `compression`, `streams` | 39,093 | 39,382 |
| `resource-timing`, `performance-timeline`, `user-timing`, `hr-time`, `web-locks`, `scheduler`, `notifications` | 1,409 | 1,431 |
| `cookiestore`, `eventsource`, `beacon`, `webmessaging` | 664 | 676 |
| `x-frame-options` | 160 | 160 |

### What is missing

- **A script that waits gets nothing** from a route of the test that matches, from a DevTools session, from a server in the test's own
  process or from the page's service worker: each of them would have to answer while everything stands still. The first three fail with a
  line in the console, the last goes to the network. No such wait is longer than 30 s, nor than the time of the test.
- `WebSocketStream`, `WebSocketError`, `fetchLater`, `Origin`, `SharedArrayBuffer`, storage buckets, `CookieStoreManager`,
  `cookiechange` in service workers, `No-Vary-Search`, compression dictionaries, and WebSockets over HTTP/2 and 3.
- There is no Content Security Policy but `sandbox` (and `frame-ancestors` only turns `X-Frame-Options` off), addresses with
  dangling markup are loaded, the cache doesn't cut a range out of a whole answer, no page is `crossOriginIsolated`, and there are
  no entries for the largest paint, layout shifts and long tasks.
- What follows `await scheduler.yield()` in another function has its own priority, not the one that was inherited.
- An exception that a window throws at a script of another window (`frame.contentWindow.postMessage(() => {}, '*')`) is an object of the
  script's own realm (220 of `url` are this).
- Workers run on the page's thread, in turns: one whose script never ends holds the page up, and `terminate()` never comes to it.
- Redirects of a navigation are not offered to the service worker one by one, a static route with `race-network-and-fetch-handler` asks
  the worker alone, and the Cache API keeps opaque answers without a body.
- `Clear-Site-Data` leaves databases that are open, and does nothing for `"cache"` and `"executionContexts"`.
- Compressed output comes when the stream closes, not in between. Pickers of files always say that the person closed them.
- A file of an origin's private file system holds up to 1 GiB, and blobs live in memory.
