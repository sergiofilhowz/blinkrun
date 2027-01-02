# `web`: the page

`Page` is one browsing context's document with everything the realm sees. It implements `jsvm::Host`; the `jsvm::Vm` lives beside it
(`Tab { vm: jsvm::Vm, page: Page }`), because all that runs script takes both. A `Page` holds no pointers to the outside:
`Tab.clone()` is a snapshot. The template (a `jslib` realm with every interface installed) is built once per process and cloned.

## Bindings are generated

`tools/idl/generate.py` reads WebIDL (`packages/web/idl/files.txt`), keeps what Chromium 145 exposes (`idl/chromium.json`, taken from
the real one), scans `packages/web/src/*.kova` for behaviour by its name, and writes `src/idl_*.kova` and `idl/MISSING.md`.
**You write only the behaviour**: `fn (p: mut Page)->element_set_attribute(vm: mut jsvm::Vm, this: dom::NodeId, name: String, value: String) !jsvm::Thrown`.
The generator does receiver checks, conversions, defaults, Chrome's messages, wrapping of results. Its header says how. Run it after
adding or changing a behaviour's signature. Need something it can't do? Extend it, don't write glue by hand.

- A native's id is `jsvm::HOST_NATIVES + 2 * member` (getter or method), `+ 1` for the setter; constructors begin at `+ 0x7000`,
  the page's own closures (`Internal`) at `+ 0x8000`. **Internals and tasks have numbers by part**: core 0 to 999, input from 1000, data from
  2000, graphics from 3000, functions of the outside from 4000. A part's closure is made with `vm->native_closure(internal_id(n), …)` and
  arrives in its `call_internal_…`; its task is posted with `page->post(step, a, b, value)` and arrives in its `run_…_step`.
- A node's object: class number and `NodeId`. Any other host object: class number and a handle into the slab of its kind
  (`Slab<EventState>`, `Slab<RangeState>`…). One wrapper for each: `slab->wrap(…)` makes the object once, which gives `[SameObject]`.
- `Target { class, handle }` names anything that can get events. Nodes always say `CLASS_NODE`; the window is `WINDOW_TARGET`.
  Generated code takes and gives them for `EventTarget`. Fire with `page->fire(vm, target, class, kind, flags)`, or `page->post_fire(…)` for a task of its own.
- Three ways to write a member once: a function named after a **mixin** serves all that include it (`parent_node_append`,
  `child_node_remove`, `html_or_svg_element_dataset`); a line in **`idl/fields*.txt`** serves a member that is only a field or one of the `reflect_*`
  functions; `[Reflect]` attributes need nothing at all. Give your part a fields file of its own (`fields_forms.txt`…).
- `where: u32` as a parameter gets the number of the place: hand it to `fail(vm, where, "NotFoundError", "…")`, `fail_type(vm, where, "…")`
  and to the conversions, and the message begins as Chromium's does ("Failed to execute 'x' on 'Y': …").
- JavaScript values that a state holds (listeners, `event.detail`, `history.state`) are marked by `Page->trace`, each part in its
  `mark_…`. Nodes: wrappers and listeners of connected nodes are roots; a detached tree lives while the wrapper of any of its nodes does, or while a
  state names one of them (`held_by_…`). After a collection `free_object` frees the slabs' entries (your `free_interface`) and the detached
  trees that nobody holds. The collector runs between tasks only.
- **Pages talk by letters.** What one page has for others of its context (`BroadcastChannel`, ports, `storage` events) goes into `page.shared.mail`; after a turn the
  loop takes it with `shared->take_mail()` and gives it to every tab of the context, `tab->receive(letters)`, which hands it to its frames and workers.
  A value that leaves its realm is a `Parcel` (`page->clone_value`, `page->open_parcel`).
- **The way to `load`** goes before every other task: from the end of the text through the deferred scripts and `DOMContentLoaded` to `load` in one piece, as in
  Chromium, unless something holds it up (`page->hold_load()`, `release_load()`). An event for an element that `load` has to come after is posted with
  `post_before_load(node, kind)`. Tasks and timers share one order otherwise: a timer takes its place when the page looks and finds it due.
- Unknown members don't fail silently: `missing_member` throws `TypeError: blinkrun: Element.foo is not there yet` and counts it, so a run
  says what to write next.

## Behaviour changes the tree, `changed` does the rest

A behaviour calls `page.dom->…` and returns. After every native that left mutation records `page->changed(vm)` reads them: mutation
observers, ranges, custom element reactions, scripts and style sheets that came into the page, handler attributes. So no behaviour may forget
them, and none has to know. Code that needs the reactions to have happened in the middle of its work calls `page->changed(vm)` itself.
The hooks a part gets are plain functions in its file, called by the core: `form_element_entered`, `form_children_changed`, `form_attribute_changed`,
`image_changed`, `media_entered`, `canvas_changed`… Change their bodies as you like; tell the core's owner to change when they are called.

**Handler attributes** (`handlers.kova`): `is_attribute_type` has Chromium's list, which isn't the list of `on…` properties; a `<body>` or `<frameset>` gives some of its own to
the window (`attribute_target`), whether it is in the page or not. Nothing is compiled for documents that are in no window.

**Markup** (`element_markup.kova`): whoever takes or gives markup asks `speaks_xml(node)`. Documents that aren't HTML are read by `parse_xml_fragment`, where a mistake is a
SyntaxError and nothing changes, and written by `xml_writer.kova`. `document.write` into a document without a window goes through `writer_of`: no script runs there and none stops it.

After a dispatch the event says what can be seen from outside of the shadow trees it went through (`settle_targets`), so nobody may read `event.target` of a finished event to know where it began.
`load`, `pageshow`, `pagehide`, `beforeunload` and `unload` run on the window with the document as their target (`fire_for_document`).

**Custom elements** (`custom_elements`, `custom_reactions`, `custom_parsed`). The parser of the page stops at the start tag of an element whose class is known (`html::Step.Custom`): the class makes it, then it
hears of its attributes, then of its place. What an element was made as (`is`) is `dom.is_values`, never the attribute. While a class makes an element for the parser, `document.write` and its like throw (`custom.locked`).

**Slots** (`slots.kova`): `observers.slots` remembers what each slot shows; `slotchange` comes from comparing, except where Chromium says so without a change (`assign()`, contents that an empty slot shows itself).

Microtasks run when no native and no script is on the stack (`checkpoint`), rejections are reported by a task of their own.
Garbage is collected between two of them too (`collect_within`), so that a chain without an end doesn't fill the memory. Then functions of ours may be waiting for the end of
the drain with the number of a node in their hands: every loose tree stays, as does whatever was there when the engine noted what is alive.

An uncaught error is told where it was made, which its `stack` says, any other value where it was thrown (`report_thrown`).

**View transitions** (`lib/view_transitions.js`, `view_transitions.kova`) keep Chromium's times and order: the callback runs behind the next frame, `finished` comes when
the animations of the browser would end, with the durations and delays that rules for `::view-transition-*` give. Until then every point of the page is the root's, so a
click waits as it does there. The pictures of the old and the new state are not made: a screenshot meanwhile shows the new state, and `getAnimations()` names none of them.

## Written in JavaScript

What standards describe as algorithms over promises and plain objects, and what is rarely used, is written in JavaScript in
`packages/web/lib/*.js` (compiled as `library`), over small natives: streams, compression streams, IndexedDB, `URLPattern`, the Cache API, locks,
`navigator.*` objects, media stubs. What a page touches when it starts is in Kova (`URL`, `Headers`, `Request`, `Response`, `FormData`, `Blob`, storage, messages).
`idl/js.txt` names the interfaces of the files; the generator then only checks that the file defines every member Chromium has. Each file is loaded when one of its
globals is first touched: a page that never asks for `indexedDB` never pays for it.

A file is the body of a function `(window, internals, library)` that returns an object of its classes: `return { Headers, Request }`.
`internals` holds the natives of the namespace `Internals`, declared in `idl/internals*.idl` (one file for each part, `partial namespace Internals`) and written
as `fn (p: mut Page)->internals_name(…)`; `library("other.js")` gives the classes of another file.

## The loop

`Page` never waits. What the outside calls is in `tab.kova` (all that may run script or make a document), `outer.kova` (its types) and `reading.kova`
(what may be read of a page after `tab->ensure_layout()`); `docs/PLAY_NATIVE.md` says what it all means:

```
tab->run_tasks(template, now)       timers due, posted tasks, finished loads, parser and scripts; microtasks after each. New documents begin
                                    here, in realms cloned from `template`
tab->render(now)                    one frame when needed: rAF, style, transitions and animations, layout, ResizeObserver,
                                    IntersectionObserver, `scroll` events, `selectionchange`, media queries
tab.next_deadline() ?f64            when a timer or a frame is due; null: only I/O can wake it
tab->take_io(), tab->finish(event)  fetches and WebSockets for the outside to run, and what came back
tab->take_events()                  console, dialogs, navigations… for `play`
tab.page.shared                     cookies, `localStorage`, permissions: the context's, swapped in before a turn and out after it
```

**A child frame is a `Tab` of its own**, realm included, in `page.children` of its parent. Frames have ids for life (`MAIN_FRAME` is 1), node ids are their own
page's: the functions of `Tab` take a frame and a node, `tab.frame(id)` gives the page to read. A value that stands for an object of another realm is at home elsewhere: `tab.home_of(frame, value)` gives that frame and the value there, `tab->seen_from(frame, home)` what a script of `frame` would have of it. A child borrows its parent's `shared` for its turn.

A turn ends after `TabOptions.turn_ms`, by the machine's clock, also when more is due: a test that looks at the order of things gives it a big number.

A page without running animations, pending frames or timers is idle and costs nothing. Frames run at 60 Hz at most, and only while
something asks for them (rAF callbacks, a running transition, dirty layout with observers).

A frame's size may wait for the layout of its parent: `ensure_style`, `ensure_layout` and `matchMedia` ask for that first (`fit_to_owner`), so media rules hold at once.

Style and layout are pulled: `page->ensure_style()`, `page->ensure_layout()` do nothing when `dom.version`, the style sheets and the viewport are
what they were. Geometry getters, hit tests, `innerText`, `getComputedStyle` and locators call them.

**The place.** `shared.geolocation` and the permission "geolocation" in `shared.permissions` are all that `navigator.geolocation` asks for. When a test changes
the place, call `tab->place_changed()` for every page of the context: those who watch hear of it.

**The window's size.** `tab->set_viewport(size)` is `page.setViewportSize`: the screen has that size too, `resize` comes with the next frame, and a phone that is turned by
it says so (`orientationchange`, `screen.orientation`). For a PDF there is `tab->begin_print(paper)` … `tab->end_print()`: between them the documents are laid out for
`paper` with the print media. Pages hear `beforeprint`, `afterprint` and their media queries; the window keeps its size, and there is no `resize`.

**Phones** (`isMobile`, `phones.kova`) have three sizes: `page.options.viewport` is what the page is laid out for, by its `<meta name=viewport>` and 980 px without one;
`page.window_size()` is the part of the screen that shows it (`page.viewportSize()`, `outerWidth`, a picture of the window); `page.inner_size()` is what the window shows at the
smallest scale (`innerWidth`, what can be pressed without scrolling). On a desktop the three are one. `tab->paint(…)` without a rectangle gives what the window shows, in its
size; with one, and for a full page, the picture is in the px of the page. The mouse, too, is told in the px of the page. The window isn't moved within a page that is shown
larger than it (`visualViewport.offsetLeft` stays 0).

**Members that not every page has.** What Chromium shows only with `hasTouch` or `isMobile` (`ontouchstart`, `Touch`, `orientation`) stands in `idl/chromium_optional.json`
and is put in by `add_optional_members` when a document begins; what needs a secure origin is taken out by `leave_out_secure`. Members of the window's global object are called
on the window or on nothing (`check_scope`); all others check their receiver.

**The clock of animations** stands still while a frame is due, however often somebody looks (`animations_loop.kova`, `follow_clock`): the events of an animation belong to
the frame that ends it, and a clock that ran past it would lose them.

**Scripts that never end.** `page.shared.machine.until` is the time, by the page's clock, at which `Page->now` ends the realm (`docs/PLAY_NATIVE.md` says who sets it).
Nothing in `web` may go on calling script after that without looking at what the call gives back.

**Observers** (`resize_observers`, `intersections`) look once in each frame, after layout, and only when boxes moved since (`view.moves`) or something new is
observed. Whoever moves boxes tells it with `boxes_may_change()`, which asks for a frame if anybody listens (`watches_boxes`). Nothing else may set a timer to look again.

**What stays in view.** After a layout every scroller that isn't at its start is moved by as far as the thing at its top was (`scroll_anchors.kova`, Chromium's
`ScrollAnchor`); layouts that move nothing don't get there. `view.boxes` keeps its tree from one layout to the next: say what changed (`contents_changed(node)`, `boxes_changed()`)
rather than that all did.

## Loading

- **Requests.** `page.ask_for(address, destination, mode)` or `page.ask_as_element(node, …)` (reads `crossorigin`) makes a `net::chromium::Ask` with the document's origin,
  referrer and policy. `page->load(ask, resource_type, step, about, holds_load)` runs task `step` when the answer is here in full (`page->take_load(task.b)`);
  `page->request(ask, body, RequestFor { owner, token, resource_type, holds_load })` hands every event to the part's `finish_data` / `finish_graphics` as it
  comes. `data:` and `blob:` are answered inside (`page.local_content`), in a task. `page.resolve(text)` reads an address against the base.
- **`load`** waits for requests with `holds_load`, for scripts, style sheets and child frames, and for `page->hold_load()` until `page->release_load()`.
  A `javascript:` address that waits for its turn holds it too, its own frame's and that of the frames around it, until it ran or a navigation, `stop()`
  or `document.open()` takes it back. A frame that is through says so once (`loading.owes_load`), and its turn ends there: the parent's `load` of the
  `<iframe>` comes before anything else that the frame has to do. What a frame asks for while it is drawn goes out at once, not with its next turn.
- **The parser** runs in `loading.kova` from what arrives, stops at a script that blocks, and goes on in `advance`. `document.write` borrows it: the rest of the
  input waits in `loading.rests`, one place for each script that the parser runs.
- **A navigation** is a `PendingNavigation` until its document can be shown; the next turn puts a new `Page` in a clone of the template (`commit_navigation`),
  `inherit` moves what belongs to the frame. A failed one shows Chromium's error document.
  `Committed.url` is what the outside hears; `FetchRequest.place` says which document asks. A document that another one replaces before it was read in full is cut short: its loads end, its `load` never comes.
  A `<meta http-equiv=refresh>` to the page's own address replaces the entry, one that only changes the fragment moves within the page.
- **`document.open()`** from another document takes that one's address without its fragment, keeps the encoding, and stops only the parser and its scripts: what was fetched otherwise comes all the same.
- **Frames.** `iframe` makes a `NewFrame`; its tab begins at the next turn, or at once when a script looks into it (the next section). One whose answer is
  no document (204, a file to keep) stays as it was and holds nothing back. One that leaves the page lives in `page.departed` for as long as a request, a
  promise or another realm still needs it, without a window: its scripts run, and what they ask of the page is refused as Chromium refuses it.
- **`<object>` and `<embed>`** (`objects.kova`) are a frame, a picture or nothing, by `type`, else by the ending of the address. They load after the next layout, and only with a box
  (`objects.boxless` waits for one; pictures don't). An `<object>` whose address gives nothing stands in `view.contents.fallbacks`: layout then takes it for
  an ordinary element with its children, and `is_thing` and its like say the same.
- **`<use>` of another file** (`far_uses.kova`): the file is parsed once for each address into a document that no script sees (`far_files`), and the element shows its own copy of the part. Pictures inside such a file aren't loaded.
- **XPath** (`xpath_objects.kova`, the module `web::xpath`): `xpath::Path.parse(text, atoms, spaces)` reads an expression as Chromium does (six digits, `lang()` asks `xml:lang`, names without a prefix
  mean HTML's elements), `path.evaluate(dom, item)` gives an `Outcome`. Whoever depends on `web` may use it: it knows only `dom`.
- **Pictures of styles** (`images_styles.kova`) are asked for when a computed style first has them. Layout reads the size of those in `content` and `list-style-image` from `view.contents.pictures`.
- **Documents that are in no window** (`DOMParser`, `createHTMLDocument`, the insides of `template`): nothing of theirs loads (`may_load`); what would have, waits in `page.graphics.away` until
  the element comes to the page. Their sheets are read when a script asks for one (`sheets_idle.kova`). Addresses count from the document that the element is in: `resolve_at(node, …)`,
  not `resolve(…)`, for whatever a script can ask of any element.
- **Preloads.** `link rel=preload` leaves what it fetched in `page.loads.preloads`; the next request for the same address, destination, mode and credentials takes it and
  sends nothing (`take_preload`).
- **What the loop answers.** Of each request `Head`, `Body`…, then `End` or `Failed` with Chromium's text (`net::ERR_…`). `Weighed`, just before `End`, says what the body weighed on the way
  and whether the server was asked, for `performance`. A socket that never opened gets `Failed` with what the console's line says after "failed: ", or
  `SocketFailed` when there is nothing to say.
- **Encodings.** A document's is that of its byte order mark, of `Content-Type`, or of a `<meta>` that `charset_in_markup` finds: in the first kilobyte whatever stands there, after it
  as long as only a head's elements came; an `<?xml encoding=…?>` in front counts too. The parser waits for that. One that names none has that of the
  document around it, when both are of one origin, else windows-1252; it is guessed from the bytes only for `file:` (`unnamed_charset`).
- **Style sheets** (`sheets.kova`). `judge_style` says what becomes of an answer: one of another type, or with a 404, is a sheet without rules, one that didn't come is a sheet that
  no script may look into, and `load` or `error` follows from that. The element hears of the last of its imports, and `error` when one of them failed.
- **Messages.** `postMessage` of windows, `MessageChannel` and `MessagePort` are in `messages.kova`: `page->pack` clones, `Letter`s travel through the parents.

- **Files that are gone.** An answer with status 400 or more ends a load at its head for scripts, sheets, fonts, prefetches and preloads (`gives_up` in `loads.kova`): the page cancels the request and
  has its `error` at once. Pictures, films and what scripts fetch are read to the end, whatever the status. `real_status` is the status behind an answer that came from a cache or a service worker.
- **Scripts of another origin** without `crossorigin` are in `Scripts.muted`: the page hears "Script error." of what goes wrong in them and nothing of their rejections; the console hears all.
- **Documents of a picture** (`picture_documents.kova`), a film or a sound: `viewers.kova` writes the document, the bytes of the navigation become the file, and nothing is asked for twice. In the main
  frame a picture that is too large fits into the window until it is clicked.

- **Compiled scripts** are kept by their text, address and kind in `Machine.scripts`, for all pages of the process (`compiled_scripts.kova`): code of the
  page is compiled with `page->compile(…)`, not with `jsvm::compile`.
  Each worker compiles them for itself. A file on disk that all of them map was considered and isn't worth its code: with an application of 312 script files,
  9.7 MB, what is compiled again in another worker was 4 % of the processor of ten tests, and 2 % or less of a whole folder of them:

  | Tests | Workers | Processor | Compiling scripts | Again in another worker | Again in the same worker |
  |---|---|---|---|---|---|
  | 10 of all kinds | 2 | 5.4 s | 0.36 s | 0.21 s | 0.001 s |
  | 31 on a phone | 3 | 12.9 s | 0.53 s | 0.26 s | 0.004 s |
  | 60 with boards and lists | 3 | 49.3 s | 0.41 s | 0.25 s | 0.008 s |

  To read a compiled script from disk takes a fourth to an eighth of compiling it. With three workers they keep 53 and 41 MB of code in all, and their peaks were
  437 and 626 MB: one copy for all would save about 30 MB.
  Measured in December 2026 on a busy machine, one round each: the shares hold, the seconds only roughly.

## Frames of one origin

Each frame has a realm, a heap and a node tree of its own, but scripts of one origin reach from one into another: `parent.f()`, `frame.contentDocument.body`.
The frame whose code runs always stands where `p` and `vm` point. To run something in another, `visits.kova` goes there: `dive` into a child, `rise` back,
`go_to_realm(…)` to any; the parent of the running frame waits, whole, in `p.above`. So a function of `Page` never has to ask which frame it is in, and
none may hold on to a place in `p` across a call into script.

An object of another realm is a `Proxy` here (`remote_objects.kova`): a `RemoteName` (frame, realm of the frame, number) stands behind it, `pass_out` makes the name
of an object and `bring_in` the proxy, always the same for the same object. Its traps go over with `ask_realm` (`remote_traps.kova`). A native that gets such
a proxy as `this` refuses it as any other object; the error path looks whether it was one and runs the native where the object lives (`remote_calls.kova`): pages without
frames pay nothing. Windows and `location` of other origins are in `remote_closed.kova`, with Chromium's texts. `sandbox` counts: a frame without
`allow-same-origin` has an origin of its own, one without `allow-scripts` runs none.

A node or an event that goes over (`frame.contentDocument.body.append(node)`, `frame.contentWindow.dispatchEvent(event)`; `remote_nodes.kova`) is described in its realm,
taken out of the tree there and made again in the other one, with attributes, shadow trees, state of form controls and listeners. The object that scripts hold changes sides: where
the node was, it becomes the proxy (`vm->become_proxy`); where it is now, the proxy that was there becomes the object (`vm->become_host_object`). The members that take
nodes are in `TAKING`; those that only read what they are given get a copy (`COPYING`); `getComputedStyle` and walkers run in the element's realm (`FOLLOWING`).
A custom element stays one of its old definition (`custom_moved.kova`): the new page knows it as a guest, whose reactions run in the realm of the class.

What a callback throws is reported to the window that the callback comes from, `report_thrown_by`, which may be another one than that of the page that called it.

Other natives that refuse something of another realm (`remote_values.kova`): what counts only for what it holds (buffers, blobs, `ImageData`, a canvas to draw from)
comes as a copy, a signal gets one here that follows it, and an observer has one of its kind watch in the node's realm (`lib/far.js`). A native that reads
such a value itself, instead of through `value_object`, begins with `p->here(mut vm, value)`.

Not there yet: the document that a frame had before it went elsewhere (another realm that still holds it finds it empty; that of a frame that was
removed stays whole), ranges and selections on nodes of another frame, `new FormData(form)` with a form of there, `relatedTarget`, `root` of an `IntersectionObserver`, own
properties of the window by index.

**History** (`history.kova`, `trail.kova`). A tab has one history for all of its frames. Each frame keeps its entries; a step of `page.trail` says which entry each frame was at, so going back
takes every frame, wherever the step was asked for, to the entry it had there. The frame that runs holds the trail: `dive` and `rise` hand it over, as they do `shared`.

**Who asks.** While a frame does something for a script of another one, `shared.caller` is the frame whose script began it and `shared.asker` the one that asks for this very thing, 0 when it is a function of
the frame itself. Addresses written into `location` are read as the caller's, and the asker is who sends the navigation: `NavigationAsk.sender`, with its origin, referrer and policy.

## Windows that scripts open

`window.open`, a link or a form with a target that no window has: `PageEvent.Popup` asks the loop for a tab of the same context. Its `tab` goes into the new tab's `TabOptions.tab`, and that is all the loop does: the tab knows from `Shared.windows` who opened it, its name and where to go, and goes there in its first turn. A copy of the opener's `sessionStorage` is there already, unless `noopener` cut the tie (links and forms to `_blank` without `rel=opener` do).

From then on `tab_windows.kova` holds both ends together. The window of another tab is a `WindowProxy` like that of a frame of another origin (`remote_closed.kova`), with the number `OTHER_TABS | tab`: messages both ways, `closed`, `opener`, `close()`, `focus()`, `location` (whole where the origin is the same, else only to be set), `name`. What should happen in the other tab waits as a `WindowOrder` in `Shared.windows`, and a letter gives that tab a turn. 

**Into the window of another tab** (`tab_visits.kova`): `w.document.write(…)`, `opener.done()`. With the same origin it is as with a frame: who is visited trades places with who runs, and stand-ins, events and errors cross as they do there. The tabs are the loop's, so it has a part in it, or else asking throws a `TypeError` that begins with `blinkrun:`:

- `page.open_now`, a function like `fetch_now`, gives the `TabOptions` of a tab that a script opens. The tab is then made at once and waits in `shared.lent` by its number; when the loop hears of `PageEvent.Popup` it takes it from there instead of opening one, and gives it its own `ask`, `ask_token`, `fetch_now` and `open_now`.
- Before anything that runs scripts of a tab, the loop moves the tabs of `shared.tied_to(tab)` into `shared.lent`, and afterwards all of them back: they may be others than before. The list is empty, after one look at a `bool`, until a script has opened a window that it knows, and for every tab that has no such tie.
- A tab that was visited says so with `next_deadline()`: it wants a turn, for what was done there may have to be told.

**A window outlives its first document** (`renewed.kova`): what scripts set on the window that `open(address)` gives, or on that of a frame that comes with its `src`, is still there when the document has come, if that is of the same origin; the timers go on. Every other document gets a window of its own.

When the loop takes a tab away for another reason than `Tab->close` (a crash, a test that closes the page without `beforeunload`), it calls `shared->end_tab(tab)`, so that `closed` is true for those who still hold the window.

## What the outside hears

`tab->take_events()` gives `PageEvent`s. Values in them (`Console`, `Error`) belong to the realm of the event's frame and live until the turn after the one in which the list was
taken; `keep` what has to live longer. `page->describe_value(vm, value)` is the text that Playwright shows for a value, `JSHandle@node` for elements: `console`, handles
and the texts of errors all go through it (`describe.kova`), so that they never differ.

Events that a user caused say by what in `EventState.source` (`sourceCapabilities`): `SOURCE_*`, or the handle of an object that a script gave.

`cmd/open` runs a built page without `play` and tells what became of it, `cmd/act` does so with steps in between, `cmd/ask` answers page tests, `cmd/wpt` runs the web platform tests.

## Snapshots for traces

`docs/PLAY.md`, "Traces", has the format. `tab->start_snapshots()` begins with whole trees, `tab->take_snapshots()` gives how all frames are now, the parent first,
`tab->stop_snapshots()` ends it, `tab->mark_target(frame, node, call)` marks an element ("" unmarks it; also across documents: marks end with their document).
Taking one copies the nodes that changed since the last and nothing else; it runs no script. A `Snapshot` belongs to nobody's page: keep it, drop it, take it
to another thread. **`SnapshotWriter`**, one for each frame, makes the texts when they are wanted: `writer->write(own snapshot)` for *all* snapshots of the
frame in their order, also those whose text isn't needed, as each has only what changed. It gives `html`, `doctype`, `url`, `viewport`, `overrides`.

What a snapshot shows has to be noted where it changes: `page->note(node)`, `page->note_sheet(sheet)` (`snapshots.kova`). Tree and attributes come from the mutation
records; whoever adds state that `snapshots.kova` writes (`write_extras`) notes it. `pages/snapshots` has steps and what Playwright's own snapshotter said of
each in Chromium (`tools/snapshots.py`). Known to differ: after a change of `base` ours tells the new address, Playwright the first one; `__playwright_custom_elements__` goes on
naming elements that are gone.

## Working on it together

`web` is one Kova module, and four people write it. Work in a clone and bring home what builds: `packages/web/tools/work.sh start DIR`, then in the clone
`work.sh check` (bindings, then the check) and, after your commits, `work.sh land`. The files `idl_*.kova` are generated and in git; they never conflict.
Keep to your files; in a file of the core change what you need and say so in the commit.

What is still a stub of the core is in `todo.kova`, which shrinks until it is gone.

## Who writes what (`packages/web/src`)

| Part | Files |
|---|---|
| core | `page`, `slab`, `convert`, `events*`, `dispatch`, `xml`, `xml_writer`, `node*`, `element*`, `document*`, `collections`, `range`, `selection`, `traversal`, `observers`, `cssom*`, `view` (geometry), `scrolling`, `scroll_anchors`, `html_*` elements without forms, `custom_elements`, `timers`, `frame`, `window`, `navigator`, `singles` (objects there is one of); loading: `addresses`, `decode`, `loads`, `loading`, `scripts`, `import_map`, `modules`, `sheets`, `navigation`, `objects`, `viewers` (documents made from other types), `history`, `child_frames`, `tab_frames`, `messages`, `steps`, `compiled_scripts`; frames: `visits`, `remote_*`; `snapshots`, `snapshot_text`, `snapshot_writer` |
| input | `input*` (mouse, keyboard, touch, wheel, drag and drop), `focus`, `forms*`, `editing*` (contenteditable, `beforeinput`, `execCommand`), `clipboard`, `dialogs`, `popover`, accessibility names and roles |
| data | `fetch*`, `xhr`, `websocket`, `blob`, `url`, `storage`, `workers`, `crypto`, `encoding`, `performance`, everything in `lib/` |
| graphics | `graphics_geometry` (`DOMRect`, `DOMMatrix`…), `canvas*`, `images`, `media`, `fonts`, `webgl*`, screenshots (`painting`), pictures that are painted when somebody wants to see them (`sketches`) |
