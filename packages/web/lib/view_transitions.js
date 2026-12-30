// `document.startViewTransition`: when its parts happen and how long the page stands behind the pictures of the old and the new
// state. The pictures themselves are not made: who looks at the page meanwhile sees its new state.
const { expose, refuse, need, fail } = library("shape.js");
const { matchMedia, getComputedStyle, requestAnimationFrame } = window;
const { iterator } = Symbol;

const states = new WeakMap();
const START = "Failed to execute 'startViewTransition' on 'Document': ";
// What the browser's own animations take, in milliseconds.
const USUAL = 250;

function stateOf(object, kind) {
  const state = states.get(object);
  if (state?.kind !== kind) throw new TypeError("Illegal invocation");
  return state;
}

// ---- promises that exist once somebody reads them ------------------------------------------------------------------------------

function later() {
  return { promise: undefined, outcome: undefined };
}

function show(it) {
  if (it.promise === undefined) {
    it.promise = internals.promise();
    if (it.outcome !== undefined) tell(it);
  }
  return it.promise;
}

function tell(it) {
  if (it.outcome.fails) internals.reject(it.promise, it.outcome.reason);
  else internals.resolve(it.promise, undefined);
}

// A promise also when the object isn't a transition.
function read(object, name) {
  const state = states.get(object);
  if (state?.kind === "transition") return show(state[name]);
  return show({ promise: undefined, outcome: { fails: true, reason: new TypeError("Illegal invocation") } });
}

function settle(it, fails, reason) {
  if (it.outcome !== undefined) return;
  it.outcome = { fails, reason };
  if (it.promise !== undefined) tell(it);
}

// ---- how long it takes ---------------------------------------------------------------------------------------------------------

function* rulesOf(list) {
  for (const rule of list) {
    if (rule.media !== undefined && !matchMedia(rule.media.mediaText).matches) continue;
    if (rule.styleSheet !== undefined) { yield* rulesOfSheet(rule.styleSheet); continue; }
    if (rule.selectorText !== undefined) yield rule;
    if (rule.cssRules !== undefined && rule.constructor?.name !== "CSSKeyframesRule") yield* rulesOf(rule.cssRules);
  }
}

function* rulesOfSheet(sheet) {
  if (sheet === null || sheet.disabled || !matchMedia(sheet.media.mediaText).matches) return;
  let rules;
  // Another origin's.
  try { rules = sheet.cssRules; } catch { return; }
  yield* rulesOf(rules);
}

function* rulesOfDocument(document) {
  for (const sheet of document.styleSheets) yield* rulesOfSheet(sheet);
  for (const sheet of document.adoptedStyleSheets) yield* rulesOfSheet(sheet);
}

const inMs = (text) => (text.endsWith("ms") ? parseFloat(text) : parseFloat(text) * 1000) || 0;

// The names of the elements that move by themselves, and what the styles say of the animations: null when a name stands twice.
function look(document) {
  const names = new Set();
  const spans = [];
  const named = new Set();
  const root = document.documentElement;
  if (root === null) return { names, spans };
  for (const { selectorText, style } of rulesOfDocument(document)) {
    if (selectorText.includes("::view-transition-")) {
      for (const [, part, name] of selectorText.matchAll(/::view-transition-(group|old|new)\(([^)]*)\)/g)) spans.push({ part, name, style });
    } else if (style.getPropertyValue("view-transition-name") !== "") {
      try { for (const element of document.querySelectorAll(selectorText)) named.add(element); } catch { /* A selector for a nested rule. */ }
    }
  }
  for (const element of document.querySelectorAll("[style*=view-transition-name]")) named.add(element);
  if (!named.has(root)) names.add("root");
  for (const element of named) {
    const style = getComputedStyle(element);
    const name = style.viewTransitionName;
    if (name === "none" || name === "" || style.display === "none") continue;
    if (names.has(name)) return null;
    names.add(name);
  }
  return { names, spans };
}

function lengthOf({ names, spans }) {
  let longest = 0;
  for (const name of names) {
    for (const part of ["group", "old", "new"]) {
      const it = { duration: USUAL, delay: 0, runs: true };
      const isImportant = {};
      for (const { style, ...of } of spans) {
        if (of.part !== part || (of.name !== "*" && of.name !== name)) continue;
        const take = (property, use) => {
          const text = style.getPropertyValue(property);
          const important = style.getPropertyPriority(property) !== "";
          if (text === "" || (isImportant[property] && !important)) return;
          isImportant[property] = important;
          use(text);
        };
        take("animation-duration", (text) => { it.duration = Math.max(...text.split(",").map((one) => inMs(one.trim()))); });
        take("animation-delay", (text) => { it.delay = Math.max(...text.split(",").map((one) => inMs(one.trim()))); });
        take("animation-name", (text) => { it.runs = text !== "none"; });
      }
      if (it.runs) longest = Math.max(longest, it.duration + it.delay);
    }
  }
  return longest;
}

// ---- the transition ------------------------------------------------------------------------------------------------------------

// The one of each document that isn't over.
const active = new WeakMap();

// The callback runs once, also of a transition that was skipped before.
function update(state) {
  if (state.isCalled) return;
  state.isCalled = true;
  const over = () => {
    settle(state.updated, false);
    if (state.isSkipped) finish(state);
    else begin(state);
  };
  const failed = (reason) => {
    settle(state.updated, true, reason);
    settle(state.ready, true, reason);
    settle(state.finished, true, reason);
    finish(state);
  };
  if (state.callback === null) { over(); return; }
  let result;
  try { result = state.callback.call(undefined); } catch (error) { failed(error); return; }
  internals.upon(internals.promiseOf(result), over, failed);
}

function begin(state) {
  const seen = look(state.document);
  if (seen === null) { skip(state, "InvalidStateError", "Transition was aborted because of invalid state"); return; }
  settle(state.ready, false);
  const over = () => {
    if (state.isSkipped) return;
    if (state.waits > 0) state.isDue = true;
    else finish(state);
  };
  state.over = over;
  const length = lengthOf(seen);
  if (length > 0) internals.after(length, () => requestAnimationFrame(over));
  else requestAnimationFrame(over);
}

function finish(state) {
  if (active.get(state.document) === state.object) {
    active.delete(state.document);
    internals.coverPage(null);
  }
  state.isSkipped = true;
  settle(state.finished, false);
}

function skip(state, name, message) {
  if (state.isSkipped) return;
  state.isSkipped = true;
  if (active.get(state.document) === state.object) {
    active.delete(state.document);
    internals.coverPage(null);
  }
  settle(state.ready, true, fail(name, message));
  if (state.updated.outcome !== undefined) finish(state);
  else internals.later(() => update(state));
}

// Selectors ask for the types of the running one.
function typesChanged(types) {
  const { set, transition } = stateOf(types, "types");
  if (active.get(transition.document) === transition.object) internals.coverPage([...set]);
}

class ViewTransition {
  constructor() { refuse(new.target); }
  get finished() { return read(this, "finished"); }
  get ready() { return read(this, "ready"); }
  get updateCallbackDone() { return read(this, "updated"); }
  get types() { return stateOf(this, "transition").types; }
  skipTransition() { skip(stateOf(this, "transition"), "AbortError", "Transition was skipped"); }
  waitUntil(promise) {
    const state = stateOf(this, "transition");
    need("Failed to execute 'waitUntil' on 'ViewTransition': ", 1, arguments.length);
    state.waits++;
    const over = () => { if (--state.waits === 0 && state.isDue) state.over(); };
    internals.upon(internals.promiseOf(promise), over, over);
  }
}

class ViewTransitionTypeSet {
  constructor() { refuse(new.target); }
  get size() { return stateOf(this, "types").set.size; }
  add(value) {
    const { set } = stateOf(this, "types");
    need("Failed to execute 'add' on 'ViewTransitionTypeSet': ", 1, arguments.length);
    set.add(`${value}`);
    typesChanged(this);
    return this;
  }
  clear() { stateOf(this, "types").set.clear(); typesChanged(this); }
  delete(value) {
    const { set } = stateOf(this, "types");
    need("Failed to execute 'delete' on 'ViewTransitionTypeSet': ", 1, arguments.length);
    const had = set.delete(`${value}`);
    typesChanged(this);
    return had;
  }
  entries() { return stateOf(this, "types").set.entries(); }
  forEach(callback, thisArg = undefined) {
    const { set } = stateOf(this, "types");
    need("Failed to execute 'forEach' on 'ViewTransitionTypeSet': ", 1, arguments.length);
    if (typeof callback !== "function") throw new TypeError("Failed to execute 'forEach' on 'ViewTransitionTypeSet': parameter 1 is not of type 'Function'.");
    for (const value of set) callback.call(thisArg, value, value, this);
  }
  has(value) { const { set } = stateOf(this, "types"); need("Failed to execute 'has' on 'ViewTransitionTypeSet': ", 1, arguments.length); return set.has(`${value}`); }
  keys() { return stateOf(this, "types").set.keys(); }
  values() { return stateOf(this, "types").set.values(); }
}
expose(ViewTransition, ViewTransitionTypeSet);
Object.defineProperty(ViewTransitionTypeSet.prototype, iterator, { value: ViewTransitionTypeSet.prototype.values, writable: true, configurable: true });

function start(document, given, isShown, isHidden) {
  let callback = null;
  let types = [];
  if (typeof given === "function") callback = given;
  else if (given !== undefined && given !== null) {
    if (typeof given !== "object") throw new TypeError(`${START}Overload resolution failed.`);
    const { types: names, update: called } = given;
    if (names !== undefined && names !== null) {
      if (typeof names !== "object" || typeof names[iterator] !== "function") {
        throw new TypeError(`${START}Failed to read the 'types' property from 'ViewTransitionOptions': The provided value cannot be converted to a sequence.`);
      }
      types = [...names].map((one) => `${one}`);
    }
    if (called !== undefined && called !== null) {
      if (typeof called !== "function") {
        throw new TypeError(`${START}Failed to read the 'update' property from 'ViewTransitionOptions': The given value is not a function.`);
      }
      callback = called;
    }
  }
  if (!isShown) return null;
  const object = Object.create(ViewTransition.prototype);
  const set = Object.create(ViewTransitionTypeSet.prototype);
  states.set(set, { kind: "types", set: new Set(types) });
  const state = {
    kind: "transition", object, document, callback, types: set, updated: later(), ready: later(), finished: later(),
    isCalled: false, isSkipped: false, isDue: false, waits: 0, over: undefined,
  };
  states.set(object, state);
  states.get(set).transition = state;
  const before = active.get(document);
  if (before !== undefined) states.get(before).object.skipTransition();
  if (isHidden) {
    skip(state, "InvalidStateError", "Transition was aborted because of invalid state");
    return object;
  }
  active.set(document, object);
  internals.coverPage(types);
  // The old state is taken with the next frame, behind the callbacks of that frame.
  requestAnimationFrame(() => internals.later(() => {
    if (state.isSkipped) return;
    if (look(document) === null) skip(state, "InvalidStateError", "Transition was aborted because of invalid state");
    else update(state);
  }));
  return object;
}

const activeOf = (document) => active.get(document) ?? null;

return { ViewTransition, ViewTransitionTypeSet, start, activeOf };
