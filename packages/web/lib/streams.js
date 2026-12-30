// Streams: `ReadableStream` with its default controller and reader, after the standard's algorithms, whose names the functions
// keep. The state of each object is a plain record that no script sees; what is only for bytes, for writing and for pipes is in the
// files beside this one, which come when somebody needs them.

const {
  expose, calling, making, reading, illegal, need, dictionary, choice, signalOf, here,
  promise, resolve, reject, promiseOf, upon, then, resolved, rejected, handled, promised, nothing,
} = library("common.js");

// The only one who makes these objects without a script's asking.
const OURS = Symbol();
const { apply } = Reflect;

const LOCKED = "constructor can only accept readable streams that are not yet locked to a reader";
const RELEASED = "This readable stream reader has been released and cannot be used to ";

let streamOf, readerOf, controllerOf;

// ---- queues and strategies ---------------------------------------------------------------------------------------------

// Values with sizes, first in first out.
class Queue {
  items = [];
  sizes = [];
  first = 0;
  total = 0;
  get length() {
    return this.items.length - this.first;
  }
  push(value, size) {
    this.items.push(value);
    this.sizes.push(size);
    this.total += size;
  }
  peek() {
    return this.items[this.first];
  }
  shift() {
    const value = this.items[this.first];
    this.total = Math.max(0, this.total - this.sizes[this.first]);
    this.items[this.first++] = undefined;
    if (this.first === this.items.length || this.first > 1000) {
      this.items = this.items.slice(this.first);
      this.sizes = this.sizes.slice(this.first);
      this.first = 0;
    }
    return value;
  }
  clear() {
    this.items = [];
    this.sizes = [];
    this.first = this.total = 0;
  }
}

function toObject(place, value) {
  if (value === null) throw new TypeError(`${place}Cannot convert undefined or null to object`);
  return value === undefined ? {} : Object(value);
}

function method(place, holder, name, member) {
  const f = holder[member];
  if (f !== undefined && typeof f !== "function") throw new TypeError(`${place}${name}.${member} must be a function or undefined`);
  return f;
}

// `size` is undefined where every chunk counts as one.
function strategyOf(place, given) {
  const strategy = toObject(place, given);
  const { size, highWaterMark } = strategy;
  return {
    size, highWaterMark,
    mark(usual) {
      if (highWaterMark === undefined) return usual;
      const n = Number(highWaterMark);
      if (Number.isNaN(n) || n < 0) throw new RangeError(`${place}A queuing strategy's highWaterMark property must be a nonnegative, non-NaN number`);
      return n;
    },
    checked() {
      if (size !== undefined && typeof size !== "function") throw new TypeError(`${place}A queuing strategy's size property must be a function`);
      return size;
    },
  };
}

function sizeOf(place, size, chunk) {
  if (size === undefined) return 1;
  const n = Number(size(chunk));
  if (!Number.isFinite(n) || n < 0) {
    throw new RangeError(`${place}The return value of a queuing strategy's size function must be a finite, non-NaN, non-negative number`);
  }
  return n;
}

// ---- the stream -------------------------------------------------------------------------------------------------------------

class ReadableStream {
  #s = { object: this, state: "readable", reader: undefined, error: undefined, disturbed: false, controller: undefined };

  static {
    streamOf = (v) => (typeof v === "object" && v !== null && #s in v ? v.#s : undefined);
  }

  constructor(underlyingSource = undefined, strategy = undefined) {
    if (underlyingSource === OURS) return;
    const place = making("ReadableStream");
    const source = toObject(place, underlyingSource);
    const plan = strategyOf(place, strategy);
    const { type } = source;
    if (type !== undefined && `${type}` === "bytes") {
      if (plan.size !== undefined) throw new RangeError(`${place}Cannot create byte stream with size() defined on the strategy`);
      library("streams_bytes.js").setUpFromSource(place, this.#s, source, plan.mark(0));
    } else if (type === undefined) {
      const size = plan.checked();
      setUpFromSource(place, this.#s, source, plan.mark(1), size);
    } else {
      throw new RangeError(`${place}Invalid type is specified`);
    }
  }

  get locked() {
    if (!streamOf(this)) throw illegal();
    return this.#s.reader !== undefined;
  }

  cancel(reason = undefined) {
    const place = calling("cancel", "ReadableStream");
    if (!streamOf(this)) return rejected(new TypeError(`${place}Illegal invocation`));
    if (this.#s.reader) return rejected(new TypeError(`${place}Cannot cancel a locked stream`));
    return cancelStream(this.#s, reason);
  }

  getReader(options = undefined) {
    if (!streamOf(this)) throw illegal();
    const place = calling("getReader", "ReadableStream");
    const { mode } = dictionary(place, "ReadableStreamGetReaderOptions", options);
    if (mode === undefined) return acquireReader(place, this.#s).object;
    choice(place + reading("mode", "ReadableStreamGetReaderOptions"), "ReadableStreamReaderMode", ["byob"], mode);
    return library("streams_bytes.js").acquireByobReader(place, this.#s).object;
  }

  pipeThrough(transform, options = undefined) {
    if (!streamOf(this)) throw illegal();
    const place = calling("pipeThrough", "ReadableStream");
    need(place, 1, arguments.length);
    const pair = dictionary(place, "ReadableWritablePair", transform);
    const { stateOf: writableOf, isLocked } = library("streams_writable.js");
    const [readable, writable] = [["readable", "ReadableStream", streamOf], ["writable", "WritableStream", writableOf]].map(([member, name, of]) => {
      const value = here(pair[member]);
      const inner = place + reading(member, "ReadableWritablePair");
      if (value === undefined) throw new TypeError(`${inner}Required member is undefined.`);
      if (!of(value)) throw new TypeError(`${inner}Failed to convert value to '${name}'.`);
      return value;
    });
    const pipe = pipeOptions(place, options);
    if (this.#s.reader) throw new TypeError(`${place}Cannot pipe a locked stream`);
    if (isLocked(writableOf(writable))) throw new TypeError(`${place}parameter 1's 'writable' is locked`);
    handled(library("streams_pipe.js").pipe(this.#s, writableOf(writable), pipe));
    return readable;
  }

  pipeTo(destination, options = undefined) {
    const place = calling("pipeTo", "ReadableStream");
    try {
      if (!streamOf(this)) throw new TypeError(`${place}Illegal invocation`);
      need(place, 1, arguments.length);
      const { stateOf: writableOf, isLocked } = library("streams_writable.js");
      const to = writableOf(here(destination));
      if (!to) throw new TypeError(`${place}parameter 1 is not of type 'WritableStream'.`);
      const pipe = pipeOptions(place, options);
      if (this.#s.reader) throw new TypeError(`${place}Cannot pipe a locked stream`);
      if (isLocked(to)) throw new TypeError(`${place}Cannot pipe to a locked stream`);
      return library("streams_pipe.js").pipe(this.#s, to, pipe);
    } catch (error) {
      return rejected(error);
    }
  }

  tee() {
    if (!streamOf(this)) throw illegal();
    const place = calling("tee", "ReadableStream");
    if (this.#s.reader) throw new TypeError(`${place}ReadableStreamDefaultReader ${LOCKED}`);
    return teeStream(this.#s).map((branch) => branch.object);
  }

  values(options = undefined) {
    if (!streamOf(this)) throw illegal();
    const place = calling("values", "ReadableStream");
    const { preventCancel } = dictionary(place, "ReadableStreamIteratorOptions", options);
    const reader = acquireReader(place, this.#s);
    const iterator = Object.create(iteratorPrototype);
    iterators.set(iterator, { reader, preventCancel: !!preventCancel, ongoing: undefined, finished: false });
    return iterator;
  }
}

function pipeOptions(place, options) {
  const given = dictionary(place, "StreamPipeOptions", options);
  return {
    preventAbort: !!given.preventAbort, preventCancel: !!given.preventCancel, preventClose: !!given.preventClose,
    signal: signalOf(place + reading("signal", "StreamPipeOptions"), given.signal),
  };
}

const isLocked = (stream) => stream.reader !== undefined;

function cancelStream(stream, reason) {
  stream.disturbed = true;
  if (stream.state === "closed") return resolved(undefined);
  if (stream.state === "errored") return rejected(stream.error);
  closeStream(stream);
  const { reader } = stream;
  if (reader && reader.isByob) {
    for (const request of reader.requests.splice(0)) request.close(undefined);
  }
  return then(stream.controller.cancelSteps(reason), nothing, undefined);
}

function closeStream(stream) {
  stream.state = "closed";
  const { reader } = stream;
  if (!reader) return;
  resolve(reader.closed, undefined);
  if (!reader.isByob) {
    for (const request of reader.requests.splice(0)) request.close();
  }
}

function errorStream(stream, error) {
  stream.state = "errored";
  stream.error = error;
  const { reader } = stream;
  if (!reader) return;
  reject(reader.closed, error);
  handled(reader.closed);
  failRequests(reader, error);
}

function failRequests(reader, error) {
  for (const request of reader.requests.splice(0)) request.error(error);
}

// ---- readers ------------------------------------------------------------------------------------------------------------------

class ReadableStreamDefaultReader {
  #r;

  static {
    readerOf = (v) => (typeof v === "object" && v !== null && #r in v ? v.#r : undefined);
  }

  constructor(stream) {
    if (stream === OURS) {
      this.#r = { object: this, isByob: false, stream: undefined, closed: undefined, requests: [] };
      return;
    }
    const place = making("ReadableStreamDefaultReader");
    need(place, 1, arguments.length);
    const s = streamOf(stream);
    if (!s) throw new TypeError(`${place}parameter 1 is not of type 'ReadableStream'.`);
    this.#r = { object: this, isByob: false, stream: undefined, closed: undefined, requests: [] };
    setUpReader(place, this.#r, s, "ReadableStreamDefaultReader");
  }

  read() {
    const place = calling("read", "ReadableStreamDefaultReader");
    const reader = readerOf(this);
    if (!reader) return rejected(new TypeError(`${place}Illegal invocation`));
    if (!reader.stream) return rejected(new TypeError(`${place}${RELEASED}read from its previous owner stream`));
    const p = promise();
    read(reader, {
      chunk: (value) => resolve(p, { value, done: false }),
      close: () => resolve(p, { value: undefined, done: true }),
      error: (reason) => reject(p, reason),
    });
    return p;
  }

  releaseLock() {
    const reader = readerOf(this);
    if (!reader) throw illegal();
    if (reader.stream) releaseReader(reader);
  }

  get closed() {
    return closedOf(readerOf(this), "ReadableStreamDefaultReader");
  }

  cancel(reason = undefined) {
    return cancelReader(readerOf(this), "ReadableStreamDefaultReader", reason);
  }
}

function closedOf(reader, name) {
  if (!reader) return rejected(new TypeError(`${reading("closed", name)}Illegal invocation`));
  return reader.closed;
}

function cancelReader(reader, name, reason) {
  const place = calling("cancel", name);
  if (!reader) return rejected(new TypeError(`${place}Illegal invocation`));
  if (!reader.stream) return rejected(new TypeError(`${place}${RELEASED}cancel its previous owner stream`));
  return cancelStream(reader.stream, reason);
}

function setUpReader(place, reader, stream, name) {
  if (stream.reader) throw new TypeError(`${place}${name} ${LOCKED}`);
  reader.stream = stream;
  stream.reader = reader;
  if (stream.state === "readable") {
    reader.closed = promise();
  } else if (stream.state === "closed") {
    reader.closed = resolved(undefined);
  } else {
    reader.closed = rejected(stream.error);
    handled(reader.closed);
  }
}

function acquireReader(place, stream) {
  const reader = readerOf(new ReadableStreamDefaultReader(OURS));
  setUpReader(place, reader, stream, "ReadableStreamDefaultReader");
  return reader;
}

// Unties a reader from its stream; the reads that wait are the caller's.
function detachReader(reader) {
  const { stream } = reader;
  const error = new TypeError(`${RELEASED}monitor the stream's state`);
  if (stream.state === "readable") reject(reader.closed, error);
  else reader.closed = rejected(error);
  handled(reader.closed);
  stream.controller.releaseSteps();
  stream.reader = undefined;
  reader.stream = undefined;
}

function releaseReader(reader) {
  detachReader(reader);
  if (reader.requests.length) failRequests(reader, new TypeError("Releasing Default reader"));
}

function read(reader, request) {
  const { stream } = reader;
  stream.disturbed = true;
  if (stream.state === "closed") request.close();
  else if (stream.state === "errored") request.error(stream.error);
  else stream.controller.pullSteps(request);
}

const waitingReads = (stream) => (stream.reader && !stream.reader.isByob ? stream.reader.requests.length : 0);

function fulfillRead(stream, chunk, done) {
  const request = stream.reader.requests.shift();
  if (done) request.close();
  else request.chunk(chunk);
}

// ---- the default controller ---------------------------------------------------------------------------------------------

class ReadableStreamDefaultController {
  #c;

  static {
    controllerOf = (v) => (typeof v === "object" && v !== null && #c in v ? v.#c : undefined);
  }

  constructor(token) {
    if (token !== OURS) throw new TypeError(`${making("ReadableStreamDefaultController")}Illegal constructor`);
    this.#c = new DefaultController(this);
  }

  get desiredSize() {
    const c = controllerOf(this);
    if (!c) throw illegal();
    return c.desiredSize();
  }

  close() {
    const c = controllerOf(this);
    if (!c) throw illegal();
    const place = calling("close", "ReadableStreamDefaultController");
    if (c.stream.state === "errored") throw new TypeError(`${place}Cannot close an errored readable stream`);
    if (c.closeRequested) throw new TypeError(`${place}Cannot close a readable stream that has already been requested to be closed`);
    if (c.stream.state === "closed") throw new TypeError(`${place}Cannot close a readable stream that has already been closed`);
    c.close();
  }

  enqueue(chunk = undefined) {
    const c = controllerOf(this);
    if (!c) throw illegal();
    const place = calling("enqueue", "ReadableStreamDefaultController");
    c.checkEnqueue(place);
    c.enqueue(chunk, place);
  }

  error(reason = undefined) {
    const c = controllerOf(this);
    if (!c) throw illegal();
    c.error(reason);
  }
}

// Fields are declared, so that no setter of the page's on `Object.prototype` sees them.
class DefaultController {
  object;
  stream;
  pull;
  cancel;
  highWaterMark;
  size;
  queue = new Queue();
  started = false;
  closeRequested = false;
  pulling = false;
  pullAgain = false;

  constructor(object) {
    this.object = object;
  }

  setUp(stream, start, pull, cancel, highWaterMark, size) {
    this.stream = stream;
    this.pull = pull;
    this.cancel = cancel;
    this.highWaterMark = highWaterMark;
    this.size = size;
    stream.controller = this;
    const result = start();
    upon(promiseOf(result), () => {
      this.started = true;
      this.pullIfNeeded();
    }, (reason) => this.error(reason));
  }

  forget() {
    this.pull = this.cancel = this.size = undefined;
  }

  canEnqueue() {
    return !this.closeRequested && this.stream.state === "readable";
  }

  checkEnqueue(place) {
    if (this.canEnqueue()) return;
    if (this.stream.state === "errored") throw new TypeError(`${place}Cannot enqueue a chunk into an errored readable stream`);
    throw new TypeError(`${place}Cannot enqueue a chunk into a readable stream that is closed or has been requested to be closed`);
  }

  desiredSize() {
    if (this.stream.state === "errored") return null;
    if (this.stream.state === "closed") return 0;
    return this.highWaterMark - this.queue.total;
  }

  shouldPull() {
    if (!this.canEnqueue() || !this.started) return false;
    return waitingReads(this.stream) > 0 || this.desiredSize() > 0;
  }

  pullIfNeeded() {
    if (!this.shouldPull()) return;
    if (this.pulling) {
      this.pullAgain = true;
      return;
    }
    this.pulling = true;
    upon(this.pull(), () => {
      this.pulling = false;
      if (this.pullAgain) {
        this.pullAgain = false;
        this.pullIfNeeded();
      }
    }, (reason) => this.error(reason));
  }

  close() {
    if (!this.canEnqueue()) return;
    this.closeRequested = true;
    if (this.queue.length === 0) {
      this.forget();
      closeStream(this.stream);
    }
  }

  enqueue(chunk, place = "") {
    if (!this.canEnqueue()) return;
    if (waitingReads(this.stream) > 0) {
      fulfillRead(this.stream, chunk, false);
    } else {
      let size;
      try {
        size = sizeOf(place, this.size, chunk);
      } catch (error) {
        this.error(error);
        throw error;
      }
      this.queue.push(chunk, size);
    }
    this.pullIfNeeded();
  }

  error(reason) {
    if (this.stream.state !== "readable") return;
    this.queue.clear();
    this.forget();
    errorStream(this.stream, reason);
  }

  cancelSteps(reason) {
    this.queue.clear();
    const result = this.cancel(reason);
    this.forget();
    return result;
  }

  pullSteps(request) {
    if (this.queue.length === 0) {
      this.stream.reader.requests.push(request);
      this.pullIfNeeded();
      return;
    }
    const chunk = this.queue.shift();
    if (this.closeRequested && this.queue.length === 0) {
      this.forget();
      closeStream(this.stream);
    } else {
      this.pullIfNeeded();
    }
    request.chunk(chunk);
  }

  releaseSteps() {}
}

function setUpFromSource(place, stream, source, highWaterMark, size) {
  const pull = method(place, source, "underlyingSource", "pull");
  const cancel = method(place, source, "underlyingSource", "cancel");
  const start = method(place, source, "underlyingSource", "start");
  const object = new ReadableStreamDefaultController(OURS);
  controllerOf(object).setUp(
    stream,
    () => (start ? apply(start, source, [object]) : undefined),
    () => (pull ? promised(pull, source, [object]) : resolved(undefined)),
    (reason) => (cancel ? promised(cancel, source, [reason]) : resolved(undefined)),
    highWaterMark,
    size,
  );
}

// A stream of ours: the algorithms are functions that give promises.
function createStream(start, pull, cancel, highWaterMark = 1, size = undefined) {
  const stream = streamOf(new ReadableStream(OURS));
  controllerOf(new ReadableStreamDefaultController(OURS)).setUp(stream, start, pull, cancel, highWaterMark, size);
  return stream;
}

// ---- tee --------------------------------------------------------------------------------------------------------------------------

function teeStream(stream) {
  if (!(stream.controller instanceof DefaultController)) return library("streams_bytes.js").teeBytes(stream);
  const reader = acquireReader("", stream);
  const branches = [];
  const canceled = [false, false];
  const reasons = [undefined, undefined];
  const bothCanceled = promise();
  let isReading = false;
  let readAgain = false;

  const pull = () => {
    if (isReading) {
      readAgain = true;
      return resolved(undefined);
    }
    isReading = true;
    read(reader, {
      // In a microtask of its own, so that an error of the stream comes to the branches before a chunk that is there already.
      chunk: (chunk) => upon(resolved(undefined), () => {
        readAgain = false;
        for (const i of [0, 1]) if (!canceled[i]) branches[i].controller.enqueue(chunk);
        isReading = false;
        if (readAgain) pull();
      }, nothing),
      close: () => {
        isReading = false;
        for (const i of [0, 1]) if (!canceled[i]) branches[i].controller.close();
        if (!canceled[0] || !canceled[1]) resolve(bothCanceled, undefined);
      },
      error: () => {
        isReading = false;
      },
    });
    return resolved(undefined);
  };
  const cancel = (i) => (reason) => {
    canceled[i] = true;
    reasons[i] = reason;
    if (canceled[1 - i]) resolve(bothCanceled, cancelStream(stream, [...reasons]));
    return bothCanceled;
  };
  for (const i of [0, 1]) branches.push(createStream(nothing, pull, cancel(i)));
  upon(reader.closed, nothing, (reason) => {
    for (const branch of branches) branch.controller.error(reason);
    if (!canceled[0] || !canceled[1]) resolve(bothCanceled, undefined);
  });
  return branches;
}

// ---- for await -----------------------------------------------------------------------------------------------------------------

const iterators = new WeakMap();

// The steps of an iterator run one after the other, however fast they are asked for.
function inTurn(iterator, name, steps) {
  const it = iterators.get(iterator);
  if (!it) return rejected(new TypeError(`${calling(name, "ReadableStreamAsyncIterator")}Illegal invocation`));
  it.ongoing = it.ongoing ? then(it.ongoing, () => steps(it), () => steps(it)) : steps(it);
  return it.ongoing;
}

const END = Symbol();

function nextStep(it) {
  if (it.finished) return resolved({ value: undefined, done: true });
  const p = promise();
  read(it.reader, {
    chunk: (value) => resolve(p, { value, done: false }),
    close: () => {
      releaseReader(it.reader);
      resolve(p, END);
    },
    error: (reason) => {
      releaseReader(it.reader);
      reject(p, reason);
    },
  });
  return then(p, (result) => {
    it.ongoing = undefined;
    if (result !== END) return result;
    it.finished = true;
    return { value: undefined, done: true };
  }, (reason) => {
    it.ongoing = undefined;
    it.finished = true;
    throw reason;
  });
}

function returnStep(it, value) {
  if (it.finished) return resolved({ value, done: true });
  it.finished = true;
  const { reader } = it;
  let result = resolved(undefined);
  if (!it.preventCancel) result = cancelStream(reader.stream, value);
  releaseReader(reader);
  return then(result, () => ({ value, done: true }), undefined);
}

const asyncIteratorPrototype = Object.getPrototypeOf(Object.getPrototypeOf(async function* () {}).prototype);
const iteratorMethods = {
  next() {
    return inTurn(this, "next", nextStep);
  },
  return(value = undefined) {
    return inTurn(this, "return", (it) => returnStep(it, value));
  },
};
const iteratorPrototype = Object.create(asyncIteratorPrototype, {
  next: { value: iteratorMethods.next, writable: true, enumerable: true, configurable: true },
  return: { value: iteratorMethods.return, writable: true, enumerable: true, configurable: true },
  [Symbol.toStringTag]: { value: "ReadableStream AsyncIterator", configurable: true },
});
Object.defineProperty(ReadableStream.prototype, Symbol.asyncIterator, {
  value: ReadableStream.prototype.values, writable: true, enumerable: false, configurable: true,
});

expose(ReadableStream, ReadableStreamDefaultReader, ReadableStreamDefaultController);

// ---- for the other files, and for the bodies of requests and answers -----------------------------------------------------

// Undefined for what isn't a stream, else 1 if it was read from and 2 if it has a reader, or both.
function stateOf(value) {
  const stream = streamOf(value);
  return stream && (stream.disturbed ? 1 : 0) | (stream.reader ? 2 : 0);
}

// The stream of a body whose bytes the page gives piece by piece. `spent`: somebody read all of it without this stream.
function bodyStream(owner, spent) {
  const stream = library("streams_bytes.js").createByteStream(
    nothing,
    (controller) => then(internals.readBody(owner), (bytes) => {
      if (stream.state !== "readable") return;
      if (bytes) controller.enqueue(bytes);
      if (!bytes || internals.isBodyOver(owner)) controller.finish();
    }, undefined),
    (reason) => {
      internals.cancelBody(owner);
      return resolved(undefined);
    },
  );
  if (spent) {
    acquireReader("", stream);
    stream.disturbed = true;
  }
  return stream.object;
}

// The request behind a body is over: with `reason` it broke.
function endBody(object, ...reason) {
  const stream = streamOf(object);
  if (stream.state !== "readable") return;
  if (reason.length) stream.controller.error(reason[0]);
  else stream.controller.finish();
}

// `blob.stream()`: a small piece first, then larger ones, as a pipe that is read gives them.
function blobStream(blob) {
  let at = 0;
  const stream = library("streams_bytes.js").createByteStream(
    nothing,
    (controller) => {
      const bytes = internals.blobBytes(blob, at, at === 0 ? 65536 : at + 1048576);
      if (!bytes) return rejected(new TypeError("network error"));
      at += bytes.length;
      if (bytes.length) controller.enqueue(bytes);
      if (!bytes.length || at >= blob.size) controller.finish();
      return resolved(undefined);
    },
    () => resolved(undefined),
  );
  return stream.object;
}

// All the bytes of a stream, which stays locked. Chunks that aren't bytes make it fail.
function drain(object) {
  const reader = acquireReader("", streamOf(object));
  const chunks = [];
  let length = 0;
  const p = promise();
  const next = () => read(reader, {
    chunk: (given) => {
      const chunk = here(given);
      if (Object.prototype.toString.call(chunk) !== "[object Uint8Array]") {
        const error = new TypeError("Received non-Uint8Array chunk");
        reject(p, error);
        handled(cancelStream(reader.stream, error));
        return;
      }
      chunks.push(chunk);
      length += chunk.byteLength;
      upon(resolved(undefined), next, nothing);
    },
    close: () => {
      if (chunks.length === 1) return resolve(p, chunks[0]);
      const all = new Uint8Array(length);
      let at = 0;
      for (const chunk of chunks) {
        all.set(chunk, at);
        at += chunk.byteLength;
      }
      resolve(p, all);
    },
    error: (reason) => reject(p, reason),
  });
  next();
  return p;
}

// Gives `tell` each chunk of a stream as it comes, with `body`: bytes, `undefined` at the end and `null` when it breaks.
function pump(object, tell, body) {
  const reader = acquireReader("", streamOf(object));
  const next = () => read(reader, {
    chunk: (given) => {
      const chunk = here(given);
      if (Object.prototype.toString.call(chunk) !== "[object Uint8Array]") {
        tell(body, null);
        handled(cancelStream(reader.stream, new TypeError("Received non-Uint8Array chunk")));
        return;
      }
      if (tell(body, chunk)) upon(resolved(undefined), next, nothing);
    },
    close: () => tell(body, undefined),
    error: () => tell(body, null),
  });
  next();
}

// Whoever read the stream wants no more of it, though it is locked.
function abandon(object) {
  handled(cancelStream(streamOf(object), undefined));
}

const tee = (object) => teeStream(streamOf(object)).map((branch) => branch.object);

return {
  ReadableStream, ReadableStreamDefaultReader, ReadableStreamDefaultController,
  stateOf, bodyStream, endBody, blobStream, drain, pump, abandon, tee,
  OURS, Queue, RELEASED, LOCKED, toObject, method, strategyOf, sizeOf, streamOf, isLocked, cancelStream, closeStream, errorStream,
  failRequests, detachReader, setUpReader, acquireReader, releaseReader, read, waitingReads, fulfillRead, closedOf, cancelReader,
  createStream,
};
