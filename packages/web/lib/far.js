// What an observer or a signal of here has to do with nodes and signals of another frame's realm: something of its own kind over
// there does the work, and tells it.

// ---- observers --------------------------------------------------------------------------------------------------------------

// Of each observer, those that work for it: [{ view, peer }].
const peers = new WeakMap();

function observe(observer, callback, name, settings, node, ...options) {
  const view = node.defaultView ?? node.ownerDocument?.defaultView;
  if (!view) return;
  let all = peers.get(observer);
  if (!all) peers.set(observer, all = []);
  let found = all.find((it) => it.view === view);
  if (!found) {
    const tell = (records) => callback.call(observer, [...records], observer);
    all.push(found = { view, peer: settings ? new view[name](tell, settings) : new view[name](tell) });
  }
  found.peer.observe(node, ...options);
}

function unobserve(observer, node) {
  for (const { peer } of peers.get(observer) ?? []) peer.unobserve(node);
}

function disconnect(observer) {
  for (const { peer } of peers.get(observer) ?? []) peer.disconnect();
  peers.delete(observer);
}

function takeRecords(observer, records) {
  for (const { peer } of peers.get(observer) ?? []) records.push(...peer.takeRecords());
  return records;
}

// ---- signals ------------------------------------------------------------------------------------------------------------------

const signals = new WeakMap();

// A signal of here that is aborted when that one is.
function signalHere(far) {
  let controller = signals.get(far);
  if (!controller) {
    signals.set(far, controller = new AbortController());
    if (far.aborted) controller.abort(far.reason);
    else far.addEventListener("abort", () => controller.abort(far.reason), { once: true });
  }
  return controller.signal;
}

// ---- streams ------------------------------------------------------------------------------------------------------------------

const looksLike = (far, name) => internals.isFar(far) && Object.prototype.toString.call(far) === `[object ${name}]`;

// A chunk of bytes becomes one of here: who reads a body takes no others.
const chunkHere = (chunk) => (looksLike(chunk, "Uint8Array") ? new Uint8Array(chunk) : chunk);

// A stream of here that gives what that one gives. It is the same object as before when that is no stream.
function streamHere(far) {
  if (!looksLike(far, "ReadableStream")) return far;
  const reader = far.getReader();
  return new ReadableStream({
    async pull(controller) {
      const { done, value } = await reader.read();
      if (done) controller.close();
      else controller.enqueue(chunkHere(value));
    },
    cancel: (reason) => reader.cancel(reason),
  }, { highWaterMark: 0 });
}

function writableHere(far) {
  if (!looksLike(far, "WritableStream")) return far;
  const writer = far.getWriter();
  return new WritableStream({
    write: (chunk) => writer.write(chunk),
    close: () => writer.close(),
    abort: (reason) => writer.abort(reason),
  });
}

const toHere = (far) => writableHere(streamHere(chunkHere(far)));

return { observe, unobserve, disconnect, takeRecords, signalHere, streamHere, toHere };
