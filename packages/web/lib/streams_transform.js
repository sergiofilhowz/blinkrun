// `TransformStream`, the queuing strategies, and streams made of a function that turns chunks into others.

const {
  expose, calling, making, reading, illegal, need, isObject, promise, resolve, promiseOf, then, resolved, rejected, promised, nothing,
} = library("common.js");
const { OURS, toObject, method, strategyOf, createStream } = library("streams.js");
const { createWritable } = library("streams_writable.js");

let transformOf, controllerOf;

class TransformStream {
  #t;

  static {
    transformOf = (v) => (typeof v === "object" && v !== null && #t in v ? v.#t : undefined);
  }

  constructor(transformer = undefined, writableStrategy = undefined, readableStrategy = undefined) {
    if (transformer === OURS) {
      this.#t = new Transform();
      return;
    }
    const place = making("TransformStream");
    const given = toObject(place, transformer);
    const writing = strategyOf(place, writableStrategy);
    const reads = strategyOf(place, readableStrategy);
    if (given.writableType !== undefined) throw new RangeError(`${place}Invalid writableType was specified`);
    const writingSize = writing.checked();
    const writingMark = writing.mark(1);
    if (given.readableType !== undefined) throw new RangeError(`${place}Invalid readableType was specified`);
    const readsSize = reads.checked();
    const readsMark = reads.mark(0);
    this.#t = new Transform();
    const begun = promise();
    this.#t.setUp(begun, writingMark, writingSize, readsMark, readsSize);
    const transform = method(place, given, "transformer", "transform");
    const flush = method(place, given, "transformer", "flush");
    const start = method(place, given, "transformer", "start");
    const object = this.#t.object;
    this.#t.transform = transform ? (chunk) => promised(transform, given, [chunk, object]) : undefined;
    this.#t.flush = flush ? () => promised(flush, given, [object]) : undefined;
    resolve(begun, start ? Reflect.apply(start, given, [object]) : undefined);
  }

  get readable() {
    const t = transformOf(this);
    if (!t) throw illegal();
    return t.readable.object;
  }

  get writable() {
    const t = transformOf(this);
    if (!t) throw illegal();
    return t.writable.object;
  }
}

class TransformStreamDefaultController {
  #t;

  static {
    controllerOf = (v) => (typeof v === "object" && v !== null && #t in v ? v.#t : undefined);
  }

  constructor(token, transform) {
    if (token !== OURS) throw new TypeError(`${making("TransformStreamDefaultController")}Illegal constructor`);
    this.#t = transform;
  }

  get desiredSize() {
    const t = controllerOf(this);
    if (!t) throw illegal();
    return t.readable.controller.desiredSize();
  }

  enqueue(chunk = undefined) {
    const t = controllerOf(this);
    if (!t) throw illegal();
    t.enqueue(chunk, calling("enqueue", "TransformStreamDefaultController"));
  }

  error(reason = undefined) {
    const t = controllerOf(this);
    if (!t) throw illegal();
    t.error(reason);
  }

  terminate() {
    const t = controllerOf(this);
    if (!t) throw illegal();
    t.terminate();
  }
}

// Both ends and what is between them. `transform` and `flush` give promises; without `transform` the chunks go through as they are.
class Transform {
  object = new TransformStreamDefaultController(OURS, this);
  readable;
  writable;
  backpressure;
  // Settled whenever the backpressure turns.
  turned;
  transform;
  flush;

  setUp(begun, writingMark, writingSize, readsMark, readsSize) {
    this.writable = createWritable(
      () => begun,
      (chunk) => this.write(chunk),
      () => this.close(),
      (reason) => {
        this.error(reason);
        return resolved(undefined);
      },
      writingMark,
      writingSize,
    );
    this.readable = createStream(
      () => begun,
      () => {
        this.setBackpressure(false);
        return this.turned;
      },
      (reason) => {
        this.failWriting(reason);
        return resolved(undefined);
      },
      readsMark,
      readsSize,
    );
    this.setBackpressure(true);
  }

  setBackpressure(backpressure) {
    if (this.turned) resolve(this.turned, undefined);
    this.turned = promise();
    this.backpressure = backpressure;
  }

  write(chunk) {
    if (!this.backpressure) return this.perform(chunk);
    return then(this.turned, () => {
      if (this.writable.state === "erroring") throw this.writable.error;
      return this.perform(chunk);
    }, undefined);
  }

  perform(chunk) {
    let done;
    if (this.transform) {
      done = this.transform(chunk);
    } else {
      try {
        this.enqueue(chunk, "");
        done = resolved(undefined);
      } catch (error) {
        done = rejected(error);
      }
    }
    return then(done, undefined, (reason) => {
      this.error(reason);
      throw reason;
    });
  }

  close() {
    const { readable } = this;
    const flushed = this.flush ? this.flush() : resolved(undefined);
    this.transform = this.flush = nothing;
    return then(flushed, () => {
      if (readable.state === "errored") throw readable.error;
      readable.controller.close();
    }, (reason) => {
      this.error(reason);
      throw readable.error;
    });
  }

  enqueue(chunk, place) {
    const { controller } = this.readable;
    controller.checkEnqueue(place);
    try {
      controller.enqueue(chunk, place);
    } catch (error) {
      this.failWriting(error);
      throw this.readable.error;
    }
    if (!controller.shouldPull() !== this.backpressure) this.setBackpressure(true);
  }

  error(reason) {
    this.readable.controller.error(reason);
    this.failWriting(reason);
  }

  failWriting(reason) {
    this.transform = this.flush = nothing;
    this.writable.controller.errorIfNeeded(reason);
    // A write that waits for room must hear of it.
    if (this.backpressure) this.setBackpressure(false);
  }

  terminate() {
    this.readable.controller.close();
    this.failWriting(new TypeError("The transform stream has been terminated"));
  }
}

// Both ends of a transform of ours: `transform(chunk, enqueue)` and `flush(enqueue)` may throw or give promises.
function createTransform(transform, flush) {
  const t = transformOf(new TransformStream(OURS));
  const enqueue = (chunk) => t.enqueue(chunk, "");
  t.setUp(resolved(undefined), 1, undefined, 0, undefined);
  t.transform = (chunk) => promised(transform, undefined, [chunk, enqueue]);
  t.flush = () => promised(flush, undefined, [enqueue]);
  return { readable: t.readable.object, writable: t.writable.object };
}

// A `TransformStream` of two streams that are there already.
function joined(readable, writable) {
  const object = new TransformStream(OURS);
  const t = transformOf(object);
  t.readable = readable;
  t.writable = writable;
  return object;
}

// ---- strategies --------------------------------------------------------------------------------------------------------------------

const { size: countSize } = { size: () => 1 };
const { size: byteSize } = {
  size: (chunk) => {
    if (chunk === undefined || chunk === null) throw new TypeError("Cannot convert undefined or null to object");
    return chunk.byteLength;
  },
};
Object.defineProperty(byteSize, "length", { value: 1, configurable: true });

function markOf(name, count, init) {
  const place = making(name);
  need(place, 1, count);
  if (init !== undefined && init !== null && !isObject(init)) throw new TypeError(`${place}The provided value is not of type 'QueuingStrategyInit'.`);
  const mark = init?.highWaterMark;
  if (mark === undefined) throw new TypeError(`${place}${reading("highWaterMark", "QueuingStrategyInit")}Required member is undefined.`);
  return Number(mark);
}

class CountQueuingStrategy {
  #mark;

  constructor(init) {
    this.#mark = markOf("CountQueuingStrategy", arguments.length, init);
  }

  get highWaterMark() {
    if (!(#mark in this)) throw illegal();
    return this.#mark;
  }

  get size() {
    if (!(#mark in this)) throw illegal();
    return countSize;
  }
}

class ByteLengthQueuingStrategy {
  #mark;

  constructor(init) {
    this.#mark = markOf("ByteLengthQueuingStrategy", arguments.length, init);
  }

  get highWaterMark() {
    if (!(#mark in this)) throw illegal();
    return this.#mark;
  }

  get size() {
    if (!(#mark in this)) throw illegal();
    return byteSize;
  }
}

expose(TransformStream, TransformStreamDefaultController, CountQueuingStrategy, ByteLengthQueuingStrategy);

return {
  TransformStream, TransformStreamDefaultController, CountQueuingStrategy, ByteLengthQueuingStrategy, transformOf, createTransform, joined,
};
