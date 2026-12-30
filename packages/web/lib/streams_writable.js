// `WritableStream` with its controller and writer, after the standard's algorithms.

const {
  expose, calling, making, reading, illegal, need, promise, resolve, reject, promiseOf, upon, resolved, rejected, handled, promised,
} = library("common.js");
const { OURS, Queue, toObject, method, strategyOf, sizeOf } = library("streams.js");

const RELEASED = "This writable stream writer has been released and cannot be ";
const CLOSE = Symbol();

let stateOf, writerOf, controllerOf;

// The call of `write` that the sink runs in, "" when it runs later: errors of our own sinks name it.
let underWay = "";

// ---- the stream -----------------------------------------------------------------------------------------------------------------

class WritableStream {
  #s = {
    object: this, state: "writable", error: undefined, writer: undefined, controller: undefined, backpressure: false,
    // Promises of the writes that wait, of the one that runs, and of `close`.
    writes: [], writing: undefined, closeWaiting: undefined, closing: undefined, aborting: undefined,
  };

  static {
    stateOf = (v) => (typeof v === "object" && v !== null && #s in v ? v.#s : undefined);
  }

  constructor(underlyingSink = undefined, strategy = undefined) {
    if (underlyingSink === OURS) return;
    const place = making("WritableStream");
    const sink = toObject(place, underlyingSink);
    const plan = strategyOf(place, strategy);
    if (sink.type !== undefined) throw new RangeError(`${place}Invalid type is specified`);
    const size = plan.checked();
    const mark = plan.mark(1);
    const write = method(place, sink, "underlyingSink", "write");
    const close = method(place, sink, "underlyingSink", "close");
    const abort = method(place, sink, "underlyingSink", "abort");
    const start = method(place, sink, "underlyingSink", "start");
    const object = new WritableStreamDefaultController(OURS);
    controllerOf(object).setUp(
      this.#s,
      () => (start ? Reflect.apply(start, sink, [object]) : undefined),
      (chunk) => (write ? promised(write, sink, [chunk, object]) : resolved(undefined)),
      () => (close ? promised(close, sink, []) : resolved(undefined)),
      (reason) => (abort ? promised(abort, sink, [reason]) : resolved(undefined)),
      mark,
      size,
    );
  }

  get locked() {
    if (!stateOf(this)) throw illegal();
    return isLocked(this.#s);
  }

  abort(reason = undefined) {
    const place = calling("abort", "WritableStream");
    if (!stateOf(this)) return rejected(new TypeError(`${place}Illegal invocation`));
    if (isLocked(this.#s)) return rejected(new TypeError(`${place}Cannot abort a locked stream`));
    return abortStream(this.#s, reason);
  }

  close() {
    const place = calling("close", "WritableStream");
    if (!stateOf(this)) return rejected(new TypeError(`${place}Illegal invocation`));
    if (isLocked(this.#s)) return rejected(new TypeError(`${place}Cannot close a locked stream`));
    if (isClosing(this.#s)) return rejected(new TypeError(`${place}Cannot close a closed or closing stream`));
    return closeStream(this.#s);
  }

  getWriter() {
    if (!stateOf(this)) throw illegal();
    return acquireWriter(calling("getWriter", "WritableStream"), this.#s).object;
  }
}

const isLocked = (stream) => stream.writer !== undefined;
// `close` was called, and the sink hasn't answered yet.
const isClosing = (stream) => stream.closeWaiting !== undefined || stream.closing !== undefined;

function abortStream(stream, reason) {
  if (stream.state === "closed" || stream.state === "errored") return resolved(undefined);
  stream.controller.signalAbort(reason);
  // The listeners of the signal may have done anything.
  if (stream.state === "closed" || stream.state === "errored") return resolved(undefined);
  if (stream.aborting) return stream.aborting.promise;
  const wasErroring = stream.state === "erroring";
  const p = promise();
  stream.aborting = { promise: p, reason: wasErroring ? undefined : reason, wasErroring };
  if (!wasErroring) startErroring(stream, reason);
  return p;
}

function closeStream(stream) {
  if (stream.state === "closed" || stream.state === "errored") {
    return rejected(new TypeError(`Cannot close a ${stream.state.toUpperCase()} writable stream`));
  }
  const p = stream.closeWaiting = promise();
  if (stream.writer && stream.backpressure && stream.state === "writable") {
    resolve(stream.writer.ready, undefined);
    stream.writer.readyPending = false;
  }
  stream.controller.close();
  return p;
}

function dealWithRejection(stream, error) {
  if (stream.state === "writable") startErroring(stream, error);
  else finishErroring(stream);
}

function startErroring(stream, reason) {
  stream.state = "erroring";
  stream.error = reason;
  if (stream.writer) rejectReady(stream.writer, reason);
  if (!stream.writing && !stream.closing && stream.controller.started) finishErroring(stream);
}

function finishErroring(stream) {
  stream.state = "errored";
  stream.controller.queue.clear();
  for (const p of stream.writes.splice(0)) reject(p, stream.error);
  const { aborting } = stream;
  if (!aborting) {
    rejectClosing(stream);
    return;
  }
  stream.aborting = undefined;
  if (aborting.wasErroring) {
    reject(aborting.promise, stream.error);
    rejectClosing(stream);
    return;
  }
  upon(stream.controller.abortSteps(aborting.reason), () => {
    resolve(aborting.promise, undefined);
    rejectClosing(stream);
  }, (reason) => {
    reject(aborting.promise, reason);
    rejectClosing(stream);
  });
}

function rejectClosing(stream) {
  if (stream.closeWaiting) {
    reject(stream.closeWaiting, stream.error);
    stream.closeWaiting = undefined;
  }
  if (stream.writer) {
    reject(stream.writer.closed, stream.error);
    stream.writer.closedPending = false;
    handled(stream.writer.closed);
  }
}

function finishClose(stream) {
  resolve(stream.closing, undefined);
  stream.closing = undefined;
  if (stream.state === "erroring") {
    stream.error = undefined;
    if (stream.aborting) {
      resolve(stream.aborting.promise, undefined);
      stream.aborting = undefined;
    }
  }
  stream.state = "closed";
  if (stream.writer) {
    resolve(stream.writer.closed, undefined);
    stream.writer.closedPending = false;
  }
}

function failClose(stream, error) {
  reject(stream.closing, error);
  stream.closing = undefined;
  if (stream.aborting) {
    reject(stream.aborting.promise, error);
    stream.aborting = undefined;
  }
  dealWithRejection(stream, error);
}

function updateBackpressure(stream, backpressure) {
  const { writer } = stream;
  if (writer && backpressure !== stream.backpressure) {
    if (backpressure) {
      writer.ready = promise();
      writer.readyPending = true;
    } else {
      resolve(writer.ready, undefined);
      writer.readyPending = false;
    }
  }
  stream.backpressure = backpressure;
}

// ---- the writer -----------------------------------------------------------------------------------------------------------------

class WritableStreamDefaultWriter {
  #w = { object: this, stream: undefined, closed: undefined, ready: undefined, closedPending: false, readyPending: false };

  static {
    writerOf = (v) => (typeof v === "object" && v !== null && #w in v ? v.#w : undefined);
  }

  constructor(stream) {
    if (stream === OURS) return;
    const place = making("WritableStreamDefaultWriter");
    need(place, 1, arguments.length);
    const s = stateOf(stream);
    if (!s) throw new TypeError(`${place}parameter 1 is not of type 'WritableStream'.`);
    setUpWriter(place, this.#w, s);
  }

  get closed() {
    const writer = writerOf(this);
    if (!writer) return rejected(new TypeError(`${reading("closed", "WritableStreamDefaultWriter")}Illegal invocation`));
    return writer.closed;
  }

  get desiredSize() {
    const writer = writerOf(this);
    if (!writer) throw illegal();
    if (!writer.stream) {
      throw new TypeError(`${reading("desiredSize", "WritableStreamDefaultWriter")}${RELEASED}used to get the desiredSize`);
    }
    return desiredSize(writer.stream);
  }

  get ready() {
    const writer = writerOf(this);
    if (!writer) return rejected(new TypeError(`${reading("ready", "WritableStreamDefaultWriter")}Illegal invocation`));
    return writer.ready;
  }

  abort(reason = undefined) {
    const place = calling("abort", "WritableStreamDefaultWriter");
    const writer = writerOf(this);
    if (!writer) return rejected(new TypeError(`${place}Illegal invocation`));
    if (!writer.stream) return rejected(new TypeError(`${place}${RELEASED}aborted`));
    return abortStream(writer.stream, reason);
  }

  close() {
    const place = calling("close", "WritableStreamDefaultWriter");
    const writer = writerOf(this);
    if (!writer) return rejected(new TypeError(`${place}Illegal invocation`));
    if (!writer.stream) return rejected(new TypeError(`${place}${RELEASED}closed`));
    if (isClosing(writer.stream)) {
      return rejected(new TypeError(`${place}Cannot close a writable stream that has already been requested to be closed`));
    }
    return closeStream(writer.stream);
  }

  releaseLock() {
    const writer = writerOf(this);
    if (!writer) throw illegal();
    if (writer.stream) releaseWriter(writer);
  }

  write(chunk = undefined) {
    const place = calling("write", "WritableStreamDefaultWriter");
    const writer = writerOf(this);
    if (!writer) return rejected(new TypeError(`${place}Illegal invocation`));
    if (!writer.stream) return rejected(new TypeError(`${place}${RELEASED}written to`));
    underWay = place;
    const done = write(writer, chunk);
    underWay = "";
    return done;
  }
}

function acquireWriter(place, stream) {
  const writer = writerOf(new WritableStreamDefaultWriter(OURS));
  setUpWriter(place, writer, stream);
  return writer;
}

function setUpWriter(place, writer, stream) {
  if (isLocked(stream)) throw new TypeError(`${place}Cannot create writer when WritableStream is locked`);
  writer.stream = stream;
  stream.writer = writer;
  writer.readyPending = stream.state === "writable" && !isClosing(stream) && stream.backpressure;
  writer.closedPending = stream.state === "writable" || stream.state === "erroring";
  if (writer.readyPending) {
    writer.ready = promise();
  } else if (stream.state === "erroring" || stream.state === "errored") {
    writer.ready = rejected(stream.error);
    handled(writer.ready);
  } else {
    writer.ready = resolved(undefined);
  }
  if (writer.closedPending) {
    writer.closed = promise();
  } else if (stream.state === "closed") {
    writer.closed = resolved(undefined);
  } else {
    writer.closed = rejected(stream.error);
    handled(writer.closed);
  }
}

function rejectReady(writer, error) {
  if (writer.readyPending) reject(writer.ready, error);
  else writer.ready = rejected(error);
  writer.readyPending = false;
  handled(writer.ready);
}

function releaseWriter(writer) {
  const error = new TypeError(`${RELEASED}used to monitor the stream's state`);
  rejectReady(writer, error);
  if (writer.closedPending) reject(writer.closed, error);
  else writer.closed = rejected(error);
  writer.closedPending = false;
  handled(writer.closed);
  writer.stream.writer = undefined;
  writer.stream = undefined;
}

function desiredSize(stream) {
  if (stream.state === "errored" || stream.state === "erroring") return null;
  if (stream.state === "closed") return 0;
  return stream.controller.desiredSize();
}

function write(writer, chunk) {
  const { stream } = writer;
  const { controller } = stream;
  const size = controller.sizeOf(chunk);
  if (writer.stream !== stream) {
    return rejected(new TypeError(`${calling("write", "WritableStreamDefaultWriter")}${RELEASED}written to`));
  }
  if (stream.state === "errored") return rejected(stream.error);
  if (isClosing(stream)) return rejected(new TypeError("Cannot write to a closing writable stream"));
  if (stream.state === "closed") return rejected(new TypeError("Cannot write to a CLOSED writable stream"));
  if (stream.state === "erroring") return rejected(stream.error);
  const p = promise();
  stream.writes.push(p);
  controller.write(chunk, size);
  return p;
}

// `close` for a pipe, which passes on what became of the stream before.
function closeAfterAll(writer) {
  const { stream } = writer;
  if (isClosing(stream) || stream.state === "closed") return resolved(undefined);
  if (stream.state === "errored") return rejected(stream.error);
  return closeStream(stream);
}

// ---- the controller ---------------------------------------------------------------------------------------------------------------

class WritableStreamDefaultController {
  #c;

  static {
    controllerOf = (v) => (typeof v === "object" && v !== null && #c in v ? v.#c : undefined);
  }

  constructor(token) {
    if (token !== OURS) throw new TypeError(`${making("WritableStreamDefaultController")}Illegal constructor`);
    this.#c = new Controller();
  }

  get signal() {
    const c = controllerOf(this);
    if (!c) throw illegal();
    return c.signal();
  }

  error(reason = undefined) {
    const c = controllerOf(this);
    if (!c) throw illegal();
    if (c.stream.state === "writable") c.error(reason);
  }
}

class Controller {
  stream;
  sinkWrite;
  sinkClose;
  sinkAbort;
  highWaterMark;
  size;
  queue = new Queue();
  started = false;
  aborter;

  setUp(stream, start, sinkWrite, sinkClose, sinkAbort, highWaterMark, size) {
    this.stream = stream;
    this.sinkWrite = sinkWrite;
    this.sinkClose = sinkClose;
    this.sinkAbort = sinkAbort;
    this.highWaterMark = highWaterMark;
    this.size = size;
    stream.controller = this;
    updateBackpressure(stream, this.desiredSize() <= 0);
    const result = start();
    upon(promiseOf(result), () => {
      this.started = true;
      this.advance();
    }, (reason) => {
      this.started = true;
      dealWithRejection(stream, reason);
    });
  }

  // Made for the first who asks: hardly any sink looks at it.
  signal() {
    this.aborter ??= new AbortController();
    return this.aborter.signal;
  }

  signalAbort(reason) {
    this.aborter ??= new AbortController();
    this.aborter.abort(reason);
  }

  forget() {
    this.sinkWrite = this.sinkClose = this.sinkAbort = this.size = undefined;
  }

  desiredSize() {
    return this.highWaterMark - this.queue.total;
  }

  sizeOf(chunk) {
    try {
      return sizeOf(calling("write", "WritableStreamDefaultWriter"), this.size, chunk);
    } catch (error) {
      this.errorIfNeeded(error);
      return 1;
    }
  }

  errorIfNeeded(error) {
    if (this.stream.state === "writable") this.error(error);
  }

  error(error) {
    this.forget();
    startErroring(this.stream, error);
  }

  write(chunk, size) {
    this.queue.push(chunk, size);
    if (!isClosing(this.stream) && this.stream.state === "writable") updateBackpressure(this.stream, this.desiredSize() <= 0);
    this.advance();
  }

  close() {
    this.queue.push(CLOSE, 0);
    this.advance();
  }

  abortSteps(reason) {
    const result = this.sinkAbort(reason);
    this.forget();
    return result;
  }

  // Hands the next chunk to the sink, if it is done with the last.
  advance() {
    const { stream } = this;
    if (!this.started || stream.writing) return;
    if (stream.state === "erroring") {
      finishErroring(stream);
      return;
    }
    if (this.queue.length === 0) return;
    if (this.queue.peek() === CLOSE) this.sendClose();
    else this.sendChunk(this.queue.peek());
  }

  sendClose() {
    const { stream } = this;
    stream.closing = stream.closeWaiting;
    stream.closeWaiting = undefined;
    this.queue.shift();
    const done = this.sinkClose();
    this.forget();
    upon(done, () => finishClose(stream), (reason) => failClose(stream, reason));
  }

  sendChunk(chunk) {
    const { stream } = this;
    stream.writing = stream.writes.shift();
    upon(this.sinkWrite(chunk), () => {
      resolve(stream.writing, undefined);
      stream.writing = undefined;
      this.queue.shift();
      if (!isClosing(stream) && stream.state === "writable") updateBackpressure(stream, this.desiredSize() <= 0);
      this.advance();
    }, (reason) => {
      if (stream.state === "writable") this.forget();
      reject(stream.writing, reason);
      stream.writing = undefined;
      dealWithRejection(stream, reason);
    });
  }
}

// A stream of ours: the algorithms are functions that give promises.
function createWritable(start, sinkWrite, sinkClose, sinkAbort, highWaterMark = 1, size = undefined) {
  return fitWritable(new WritableStream(OURS), start, sinkWrite, sinkClose, sinkAbort, highWaterMark, size);
}

// The same for an object that is one already, of a class that extends it.
function fitWritable(object, start, sinkWrite, sinkClose, sinkAbort, highWaterMark = 1, size = undefined) {
  const stream = stateOf(object);
  controllerOf(new WritableStreamDefaultController(OURS)).setUp(stream, start, sinkWrite, sinkClose, sinkAbort, highWaterMark, size);
  return stream;
}

expose(WritableStream, WritableStreamDefaultWriter, WritableStreamDefaultController);

return {
  WritableStream, WritableStreamDefaultWriter, WritableStreamDefaultController,
  stateOf, isLocked, isClosing, abortStream, acquireWriter, releaseWriter, write, closeAfterAll, desiredSize, createWritable, fitWritable,
  placeOfWrite: () => underWay,
};
