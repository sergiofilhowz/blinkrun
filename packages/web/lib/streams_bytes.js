// Streams of bytes: the controller that hands buffers over instead of copying them, and the reader that brings its own.

const {
  expose, calling, making, reading, illegal, need, dictionary, whole,
  promise, resolve, reject, promiseOf, upon, resolved, rejected, promised, nothing,
} = library("common.js");
const {
  ReadableStream, OURS, LOCKED, RELEASED, method, streamOf, cancelStream, closeStream, errorStream, failRequests, detachReader, setUpReader,
  acquireReader, releaseReader, read, waitingReads, fulfillRead, closedOf, cancelReader,
} = library("streams.js");
const { isView } = ArrayBuffer;

let controllerOf, byobReaderOf, requestOf;

const waitingReadsInto = (stream) => (stream.reader && stream.reader.isByob ? stream.reader.requests.length : 0);
const hasReader = (stream, isByob) => stream.reader !== undefined && stream.reader.isByob === isByob;
const TypedArray = Object.getPrototypeOf(Uint8Array);
const views = {
  Int8Array, Uint8Array, Uint8ClampedArray, Int16Array, Uint16Array, Int32Array, Uint32Array, Float16Array, Float32Array, Float64Array,
  BigInt64Array, BigUint64Array,
};
const kindOf = Object.getOwnPropertyDescriptor(TypedArray.prototype, Symbol.toStringTag).get;
const elementSizeOf = (view) => (view instanceof TypedArray ? view.BYTES_PER_ELEMENT : 1);
const copyOf = (view) => new Uint8Array(view.buffer.slice(view.byteOffset, view.byteOffset + view.byteLength));

// ---- the controller ------------------------------------------------------------------------------------------------------------

class ReadableByteStreamController {
  #c;

  static {
    controllerOf = (v) => (typeof v === "object" && v !== null && #c in v ? v.#c : undefined);
  }

  constructor(token) {
    if (token !== OURS) throw new TypeError(`${making("ReadableByteStreamController")}Illegal constructor`);
    this.#c = new ByteController(this);
  }

  get byobRequest() {
    const c = controllerOf(this);
    if (!c) throw illegal();
    return c.byobRequest();
  }

  get desiredSize() {
    const c = controllerOf(this);
    if (!c) throw illegal();
    return c.desiredSize();
  }

  close() {
    const c = controllerOf(this);
    if (!c) throw illegal();
    const place = calling("close", "ReadableByteStreamController");
    if (c.closeRequested || c.stream.state !== "readable") throw new TypeError(`${place}Cannot close a readable stream that is not readable`);
    c.close(place);
  }

  enqueue(chunk) {
    const c = controllerOf(this);
    if (!c) throw illegal();
    const place = calling("enqueue", "ReadableByteStreamController");
    need(place, 1, arguments.length);
    if (!isView(chunk)) throw new TypeError(`${place}parameter 1 is not of type 'ArrayBufferView'.`);
    if (chunk.byteLength === 0) throw new TypeError(`${place}chunk is empty`);
    if (chunk.buffer.byteLength === 0) throw new TypeError(`${place}chunk's buffer is empty`);
    if (c.closeRequested || c.stream.state !== "readable") throw new TypeError(`${place}stream is not readable`);
    c.enqueue(chunk, place);
  }

  error(reason = undefined) {
    const c = controllerOf(this);
    if (!c) throw illegal();
    c.error(reason);
  }
}

class ByteController {
  object;
  stream;
  pull;
  cancel;
  highWaterMark;
  chunkSize;
  // Pieces of buffers, `{ buffer, offset, length }`, and how many bytes they have together.
  queue = [];
  total = 0;
  // Buffers that wait to be filled: `{ buffer, bufferLength, offset, length, filled, least, elementSize, View, reader }`, whose `reader` is
  // "default" for one that the stream made itself, "byob", or "none" once the reader has gone.
  pending = [];
  request = null;
  started = false;
  closeRequested = false;
  pulling = false;
  pullAgain = false;

  constructor(object) {
    this.object = object;
  }

  setUp(stream, start, pull, cancel, highWaterMark, chunkSize) {
    this.stream = stream;
    this.pull = pull;
    this.cancel = cancel;
    this.highWaterMark = highWaterMark;
    this.chunkSize = chunkSize;
    stream.controller = this;
    const result = start();
    upon(promiseOf(result), () => {
      this.started = true;
      this.pullIfNeeded();
    }, (reason) => this.error(reason));
  }

  forget() {
    this.pull = this.cancel = undefined;
  }

  desiredSize() {
    if (this.stream.state === "errored") return null;
    if (this.stream.state === "closed") return 0;
    return this.highWaterMark - this.total;
  }

  shouldPull() {
    if (this.stream.state !== "readable" || this.closeRequested || !this.started) return false;
    return waitingReads(this.stream) > 0 || waitingReadsInto(this.stream) > 0 || this.desiredSize() > 0;
  }

  pullIfNeeded() {
    if (!this.shouldPull()) return;
    if (this.pulling) {
      this.pullAgain = true;
      return;
    }
    this.pulling = true;
    upon(this.pull(this), () => {
      this.pulling = false;
      if (this.pullAgain) {
        this.pullAgain = false;
        this.pullIfNeeded();
      }
    }, (reason) => this.error(reason));
  }

  // ---- what the source does

  close(place) {
    if (this.closeRequested || this.stream.state !== "readable") return;
    if (this.total > 0) {
      this.closeRequested = true;
      return;
    }
    if (this.pending.length > 0 && this.pending[0].filled % this.pending[0].elementSize !== 0) {
      const error = new TypeError(`${place}Cannot close while responding`);
      this.error(error);
      throw error;
    }
    this.forget();
    closeStream(this.stream);
  }

  // The end of a source of ours, whose readers may wait with buffers of theirs.
  finish() {
    this.close("");
    if (this.pending.length > 0) this.respond(0, "");
  }

  enqueue(chunk, place = "") {
    const { stream } = this;
    if (this.closeRequested || stream.state !== "readable") return;
    const { byteOffset, byteLength } = chunk;
    const buffer = chunk.buffer.transfer();
    if (this.pending.length > 0) {
      const first = this.pending[0];
      if (first.buffer.detached) throw new TypeError(`${place}first pending read's buffer is detached`);
      this.invalidateRequest();
      first.buffer = first.buffer.transfer();
      if (first.reader === "none") this.queueAbandoned(first);
    }
    if (hasReader(stream, false)) {
      while (stream.reader.requests.length > 0 && this.total > 0) this.fillRead(stream.reader.requests.shift());
      if (stream.reader.requests.length === 0) {
        this.queueChunk(buffer, byteOffset, byteLength);
      } else {
        // The buffer that the stream made for this read isn't needed.
        if (this.pending.length > 0) this.pending.shift();
        fulfillRead(stream, new Uint8Array(buffer, byteOffset, byteLength), false);
      }
    } else {
      this.queueChunk(buffer, byteOffset, byteLength);
      if (hasReader(stream, true)) for (const filled of this.fillPending()) this.commit(filled);
    }
    this.pullIfNeeded();
  }

  error(reason) {
    if (this.stream.state !== "readable") return;
    this.invalidateRequest();
    this.pending = [];
    this.queue = [];
    this.total = 0;
    this.forget();
    errorStream(this.stream, reason);
  }

  byobRequest() {
    if (this.request === null && this.pending.length > 0) {
      const first = this.pending[0];
      this.request = new ReadableStreamBYOBRequest(OURS);
      const state = requestOf(this.request);
      state.controller = this;
      state.view = new Uint8Array(first.buffer, first.offset + first.filled, first.length - first.filled);
    }
    return this.request;
  }

  invalidateRequest() {
    if (this.request === null) return;
    const state = requestOf(this.request);
    state.controller = undefined;
    state.view = null;
    this.request = null;
  }

  // ---- the queue

  queueChunk(buffer, offset, length) {
    this.queue.push({ buffer, offset, length });
    this.total += length;
  }

  queueCopy(buffer, offset, length) {
    this.queueChunk(buffer.slice(offset, offset + length), 0, length);
  }

  queueAbandoned(descriptor) {
    if (descriptor.filled > 0) this.queueCopy(descriptor.buffer, descriptor.offset, descriptor.filled);
    this.pending.shift();
  }

  drained() {
    if (this.total === 0 && this.closeRequested) {
      this.forget();
      closeStream(this.stream);
    } else {
      this.pullIfNeeded();
    }
  }

  fillRead(request) {
    const { buffer, offset, length } = this.queue.shift();
    this.total -= length;
    this.drained();
    request.chunk(new Uint8Array(buffer, offset, length));
  }

  // Moves bytes of the queue into a waiting buffer. Whether it has enough then.
  fill(descriptor) {
    const most = Math.min(this.total, descriptor.length - descriptor.filled);
    const end = descriptor.filled + most;
    const aligned = end - (end % descriptor.elementSize);
    const isEnough = aligned >= descriptor.least;
    let left = isEnough ? aligned - descriptor.filled : most;
    while (left > 0) {
      const head = this.queue[0];
      const n = Math.min(left, head.length);
      new Uint8Array(descriptor.buffer, descriptor.offset + descriptor.filled, n).set(new Uint8Array(head.buffer, head.offset, n));
      if (head.length === n) {
        this.queue.shift();
      } else {
        head.offset += n;
        head.length -= n;
      }
      this.total -= n;
      descriptor.filled += n;
      left -= n;
    }
    return isEnough;
  }

  // Fills waiting buffers from the queue, and takes out those that have enough.
  fillPending() {
    const filled = [];
    while (this.pending.length > 0 && this.total > 0 && this.fill(this.pending[0])) filled.push(this.pending.shift());
    return filled;
  }

  // Gives a filled buffer to the read that waits for it.
  commit(descriptor) {
    const { stream } = this;
    const isDone = stream.state === "closed";
    const view = filledView(descriptor);
    if (descriptor.reader === "default") {
      fulfillRead(stream, view, isDone);
    } else {
      const request = stream.reader.requests.shift();
      if (isDone) request.close(view);
      else request.chunk(view);
    }
  }

  // ---- what readers do

  pullSteps(request) {
    if (this.total > 0) {
      this.fillRead(request);
      return;
    }
    if (this.chunkSize !== undefined) {
      let buffer;
      try {
        buffer = new ArrayBuffer(this.chunkSize);
      } catch (error) {
        request.error(error);
        return;
      }
      this.pending.push({
        buffer, bufferLength: this.chunkSize, offset: 0, length: this.chunkSize, filled: 0, least: 1, elementSize: 1, View: Uint8Array,
        reader: "default",
      });
    }
    this.stream.reader.requests.push(request);
    this.pullIfNeeded();
  }

  pullInto(view, least, request) {
    const { stream } = this;
    const elementSize = elementSizeOf(view);
    const { byteOffset: offset, byteLength: length } = view;
    const View = views[kindOf.call(view)] ?? DataView;
    let buffer;
    try {
      buffer = view.buffer.transfer();
    } catch (error) {
      request.error(error);
      return;
    }
    const descriptor = {
      buffer, bufferLength: buffer.byteLength, offset, length, filled: 0, least: least * elementSize, elementSize, View, reader: "byob",
    };
    if (this.pending.length > 0) {
      this.pending.push(descriptor);
      stream.reader.requests.push(request);
      return;
    }
    if (stream.state === "closed") {
      request.close(new View(buffer, offset, 0));
      return;
    }
    if (this.total > 0) {
      if (this.fill(descriptor)) {
        const filled = filledView(descriptor);
        this.drained();
        request.chunk(filled);
        return;
      }
      if (this.closeRequested) {
        const error = new TypeError("Insufficient bytes to fill elements in the given buffer");
        this.error(error);
        request.error(error);
        return;
      }
    }
    this.pending.push(descriptor);
    stream.reader.requests.push(request);
    this.pullIfNeeded();
  }

  respond(written, place) {
    const first = this.pending[0];
    if (this.stream.state === "closed") {
      if (written !== 0) throw new TypeError(`${place}bytes written is not 0`);
    } else {
      if (written === 0) throw new TypeError(`${place}bytes written is 0`);
      if (first.filled + written > first.length) throw new RangeError(`${place}available read buffer is too small for specified number of bytes`);
    }
    first.buffer = first.buffer.transfer();
    this.responded(written);
  }

  respondWithNewView(view, place) {
    const first = this.pending[0];
    if (this.stream.state === "closed") {
      if (view.byteLength !== 0) throw new TypeError(`${place}view's byte length is not 0`);
    } else if (view.byteLength === 0) {
      throw new TypeError(`${place}view's byte length is 0`);
    }
    if (first.offset + first.filled !== view.byteOffset) throw new RangeError(`${place}supplied view's byte offset doesn't match the expected value`);
    if (first.bufferLength !== view.buffer.byteLength) throw new RangeError(`${place}buffer byte lengths are not equal`);
    if (first.filled + view.byteLength > first.length) throw new RangeError(`${place}supplied view's byte length is too big`);
    const written = view.byteLength;
    first.buffer = view.buffer.transfer();
    this.responded(written);
  }

  responded(written) {
    const { stream } = this;
    const first = this.pending[0];
    this.invalidateRequest();
    if (stream.state === "closed") {
      if (first.reader === "none") this.pending.shift();
      if (hasReader(stream, true)) {
        const filled = [];
        while (filled.length < waitingReadsInto(stream)) filled.push(this.pending.shift());
        for (const one of filled) this.commit(one);
      }
    } else {
      this.respondWhileReadable(first, written);
    }
    this.pullIfNeeded();
  }

  respondWhileReadable(first, written) {
    first.filled += written;
    if (first.reader === "none") {
      this.queueAbandoned(first);
      for (const one of this.fillPending()) this.commit(one);
      return;
    }
    if (first.filled < first.least) return;
    this.pending.shift();
    const rest = first.filled % first.elementSize;
    if (rest > 0) this.queueCopy(first.buffer, first.offset + first.filled - rest, rest);
    first.filled -= rest;
    const filled = this.fillPending();
    this.commit(first);
    for (const one of filled) this.commit(one);
  }

  cancelSteps(reason) {
    this.invalidateRequest();
    this.pending = [];
    this.queue = [];
    this.total = 0;
    const result = this.cancel(reason);
    this.forget();
    return result;
  }

  releaseSteps() {
    if (this.pending.length === 0) return;
    this.pending[0].reader = "none";
    this.pending = [this.pending[0]];
  }
}

function filledView(descriptor) {
  return new descriptor.View(descriptor.buffer.transfer(), descriptor.offset, descriptor.filled / descriptor.elementSize);
}

// ---- requests for bytes in a buffer of the reader -----------------------------------------------------------------------

class ReadableStreamBYOBRequest {
  #q = { controller: undefined, view: null };

  static {
    requestOf = (v) => (typeof v === "object" && v !== null && #q in v ? v.#q : undefined);
  }

  constructor(token) {
    if (token !== OURS) throw new TypeError(`${making("ReadableStreamBYOBRequest")}Illegal constructor`);
  }

  get view() {
    const request = requestOf(this);
    if (!request) throw illegal();
    return request.view;
  }

  respond(bytesWritten) {
    const request = requestOf(this);
    if (!request) throw illegal();
    const place = calling("respond", "ReadableStreamBYOBRequest");
    need(place, 1, arguments.length);
    const written = whole(place, bytesWritten);
    if (!request.controller) throw new TypeError(`${place}Cannot respond to an invalidated ReadableStreamBYOBRequest`);
    if (request.view.buffer.detached) throw new TypeError(`${place}ArrayBufferView is detached`);
    request.controller.respond(written, place);
  }

  respondWithNewView(view) {
    const request = requestOf(this);
    if (!request) throw illegal();
    const place = calling("respondWithNewView", "ReadableStreamBYOBRequest");
    need(place, 1, arguments.length);
    if (!isView(view)) throw new TypeError(`${place}parameter 1 is not of type 'ArrayBufferView'.`);
    if (!request.controller) throw new TypeError(`${place}Cannot respond to an invalidated ReadableStreamBYOBRequest`);
    if (view.buffer.detached) throw new TypeError(`${place}ArrayBufferView is detached`);
    request.controller.respondWithNewView(view, place);
  }
}

// ---- the reader ----------------------------------------------------------------------------------------------------------------------

class ReadableStreamBYOBReader {
  #r = { object: this, isByob: true, stream: undefined, closed: undefined, requests: [] };

  static {
    byobReaderOf = (v) => (typeof v === "object" && v !== null && #r in v ? v.#r : undefined);
  }

  constructor(stream) {
    if (stream === OURS) return;
    const place = making("ReadableStreamBYOBReader");
    need(place, 1, arguments.length);
    const s = streamOf(stream);
    if (!s) throw new TypeError(`${place}parameter 1 is not of type 'ReadableStream'.`);
    setUpByobReader(place, this.#r, s);
  }

  read(view, options = undefined) {
    const place = calling("read", "ReadableStreamBYOBReader");
    try {
      const reader = byobReaderOf(this);
      if (!reader) throw new TypeError(`${place}Illegal invocation`);
      need(place, 1, arguments.length);
      if (!isView(view)) throw new TypeError(`${place}parameter 1 is not of type 'ArrayBufferView'.`);
      const given = dictionary(place, "ReadableStreamBYOBReaderReadOptions", options);
      const least = given.min === undefined ? 1 : whole(place + reading("min", "ReadableStreamBYOBReaderReadOptions"), given.min);
      if (view.byteLength === 0) throw new TypeError(`${place}This readable stream reader cannot be used to read as the view has byte length equal to 0`);
      if (view.buffer.byteLength === 0) throw new TypeError(`${place}This readable stream reader cannot be used to read as the viewed array buffer has 0 byte length`);
      if (view.buffer.detached) throw new TypeError(`${place}This readable stream reader cannot be used to read as the viewed array buffer is detached`);
      if (least === 0) throw new TypeError(`${place}min cannot be 0`);
      if (view instanceof TypedArray) {
        if (least > view.length) throw new RangeError(`${place}min cannot be larger than view's length`);
      } else if (least > view.byteLength) {
        throw new RangeError(`${place}min cannot be larger than view's byteLength`);
      }
      if (!reader.stream) throw new TypeError(`${place}${RELEASED}read from its previous owner stream`);
      const p = promise();
      readInto(reader, view, least, {
        chunk: (value) => resolve(p, { value, done: false }),
        close: (value) => resolve(p, { value, done: true }),
        error: (reason) => reject(p, reason),
      });
      return p;
    } catch (error) {
      return rejected(error);
    }
  }

  releaseLock() {
    const reader = byobReaderOf(this);
    if (!reader) throw illegal();
    if (reader.stream) releaseByobReader(reader);
  }

  get closed() {
    return closedOf(byobReaderOf(this), "ReadableStreamBYOBReader");
  }

  cancel(reason = undefined) {
    return cancelReader(byobReaderOf(this), "ReadableStreamBYOBReader", reason);
  }
}

function setUpByobReader(place, reader, stream) {
  if (stream.reader) throw new TypeError(`${place}ReadableStreamBYOBReader ${LOCKED}`);
  if (!(stream.controller instanceof ByteController)) throw new TypeError(`${place}Cannot use a BYOB reader with a non-byte stream`);
  setUpReader(place, reader, stream, "ReadableStreamBYOBReader");
}

function acquireByobReader(place, stream) {
  const reader = byobReaderOf(new ReadableStreamBYOBReader(OURS));
  setUpByobReader(place, reader, stream);
  return reader;
}

function releaseByobReader(reader) {
  detachReader(reader);
  if (reader.requests.length) failRequests(reader, new TypeError("Releasing BYOB reader"));
}

function readInto(reader, view, least, request) {
  const { stream } = reader;
  stream.disturbed = true;
  if (stream.state === "errored") request.error(stream.error);
  else stream.controller.pullInto(view, least, request);
}

// ---- making -----------------------------------------------------------------------------------------------------------------------------

function setUpFromSource(place, stream, source, highWaterMark) {
  const { autoAllocateChunkSize } = source;
  const chunkSize = autoAllocateChunkSize === undefined ? undefined
    : whole(place + reading("autoAllocateChunkSize", "UnderlyingSource"), autoAllocateChunkSize);
  const cancel = method(place, source, "underlyingSource", "cancel");
  const pull = method(place, source, "underlyingSource", "pull");
  const start = method(place, source, "underlyingSource", "start");
  if (chunkSize === 0) throw new TypeError(`${place}autoAllocateChunkSize cannot be 0`);
  const object = new ReadableByteStreamController(OURS);
  controllerOf(object).setUp(
    stream,
    () => (start ? Reflect.apply(start, source, [object]) : undefined),
    () => (pull ? promised(pull, source, [object]) : resolved(undefined)),
    (reason) => (cancel ? promised(cancel, source, [reason]) : resolved(undefined)),
    highWaterMark,
    chunkSize,
  );
}

function createByteStream(start, pull, cancel) {
  const stream = streamOf(new ReadableStream(OURS));
  controllerOf(new ReadableByteStreamController(OURS)).setUp(stream, start, pull, cancel, 0, undefined);
  return stream;
}

// ---- tee ---------------------------------------------------------------------------------------------------------------------------------

function teeBytes(stream) {
  let reader = acquireReader("", stream);
  const branches = [];
  const canceled = [false, false];
  const reasons = [undefined, undefined];
  const readAgain = [false, false];
  const bothCanceled = promise();
  let isReading = false;

  const settle = () => {
    if (!canceled[0] || !canceled[1]) resolve(bothCanceled, undefined);
  };
  const failBoth = (reason) => {
    for (const branch of branches) branch.controller.error(reason);
  };
  const watch = (watched) => upon(watched.closed, nothing, (reason) => {
    if (watched !== reader) return;
    failBoth(reason);
    settle();
  });
  // Steps for a chunk run in a microtask, so that an error of the stream comes to the branches first.
  const later = (steps) => upon(resolved(undefined), steps, nothing);
  const again = () => {
    isReading = false;
    if (readAgain[0]) pull(0);
    else if (readAgain[1]) pull(1);
  };
  const copied = (chunk) => {
    try {
      return copyOf(chunk);
    } catch (error) {
      failBoth(error);
      resolve(bothCanceled, cancelStream(stream, error));
      return undefined;
    }
  };

  const pullByDefault = () => {
    if (reader.isByob) {
      releaseByobReader(reader);
      reader = acquireReader("", stream);
      watch(reader);
    }
    read(reader, {
      chunk: (chunk) => later(() => {
        readAgain[0] = readAgain[1] = false;
        let second = chunk;
        if (!canceled[0] && !canceled[1]) {
          second = copied(chunk);
          if (!second) return;
        }
        if (!canceled[0]) branches[0].controller.enqueue(chunk);
        if (!canceled[1]) branches[1].controller.enqueue(second);
        again();
      }),
      close: () => {
        isReading = false;
        for (const i of [0, 1]) if (!canceled[i]) branches[i].controller.close("");
        for (const branch of branches) if (branch.controller.pending.length > 0) branch.controller.respond(0, "");
        settle();
      },
      error: () => {
        isReading = false;
      },
    });
  };
  const pullInto = (view, i) => {
    if (!reader.isByob) {
      releaseReader(reader);
      reader = acquireByobReader("", stream);
      watch(reader);
    }
    const [own, other] = [branches[i].controller, branches[1 - i].controller];
    readInto(reader, view, 1, {
      chunk: (chunk) => later(() => {
        readAgain[0] = readAgain[1] = false;
        if (!canceled[1 - i]) {
          const second = copied(chunk);
          if (!second) return;
          if (!canceled[i]) own.respondWithNewView(chunk, "");
          other.enqueue(second);
        } else if (!canceled[i]) {
          own.respondWithNewView(chunk, "");
        }
        again();
      }),
      close: (chunk) => {
        isReading = false;
        if (!canceled[i]) own.close("");
        if (!canceled[1 - i]) other.close("");
        if (chunk !== undefined) {
          if (!canceled[i]) own.respondWithNewView(chunk, "");
          if (!canceled[1 - i] && other.pending.length > 0) other.respond(0, "");
        }
        settle();
      },
      error: () => {
        isReading = false;
      },
    });
  };
  const pull = (i) => {
    if (isReading) {
      readAgain[i] = true;
      return resolved(undefined);
    }
    isReading = true;
    const request = branches[i].controller.byobRequest();
    if (request === null) pullByDefault();
    else pullInto(requestOf(request).view, i);
    return resolved(undefined);
  };
  const cancel = (i) => (reason) => {
    canceled[i] = true;
    reasons[i] = reason;
    if (canceled[1 - i]) resolve(bothCanceled, cancelStream(stream, [...reasons]));
    return bothCanceled;
  };
  for (const i of [0, 1]) branches.push(createByteStream(nothing, () => pull(i), cancel(i)));
  watch(reader);
  return branches;
}

expose(ReadableByteStreamController, ReadableStreamBYOBRequest, ReadableStreamBYOBReader);

return {
  ReadableByteStreamController, ReadableStreamBYOBRequest, ReadableStreamBYOBReader,
  setUpFromSource, acquireByobReader, createByteStream, teeBytes,
};
