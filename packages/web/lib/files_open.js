// What writes to the files of an origin: `FileSystemWritableFileStream`, whose file changes when it closes, and
// `FileSystemSyncAccessHandle` of dedicated workers, whose file changes at once.

const { expose, isObject, calling, making, reading, illegal, need, dictionary, whole, choice, rejected } = library("common.js");
const { OURS: STREAM } = library("streams.js");
const { WritableStream, stateOf, fitWritable, isLocked, acquireWriter, releaseWriter, write, placeOfWrite } = library("streams_writable.js");
const { failure, isFault, answering, told, OURS } = library("files.js");
const { DOMException } = window;

// ---- the stream ---------------------------------------------------------------------------------------------------------------

const STREAM_NAME = "FileSystemWritableFileStream";

// One step of a stream, after its arguments were read. Those that don't go together are found out only when it is its turn.
class Order {
  constructor(place, what, at, data, fault) {
    Object.assign(this, { place, what, at, data, fault });
  }
}

let modeOf;

class FileSystemWritableFileStream extends WritableStream {
  #mode;

  static {
    modeOf = (v) => (isObject(v) && #mode in v ? v.#mode : undefined);
  }

  constructor(given = undefined, open = undefined, mode = undefined) {
    if (given !== OURS) throw new TypeError(`${making(STREAM_NAME)}Illegal constructor`);
    super(STREAM);
    this.#mode = mode;
    // Where the next bytes go.
    let at = 0;
    // Nothing more comes after a write that failed: others may have the file.
    const lost = (error) => {
      internals.fileClose(open, false);
      return error;
    };
    const put = (chunk) => {
      const order = chunk instanceof Order ? chunk : orderOf(placeOfWrite(), chunk);
      if (order.fault) throw lost(order.fault);
      if (order.what === "seek") {
        at = order.at;
      } else if (order.what === "truncate") {
        internals.fileTruncate(open, order.at);
        at = Math.min(at, order.at);
      } else {
        const from = order.at ?? at;
        const written = internals.fileWrite(open, from, order.data);
        if (isFault(written)) throw lost(failure(order.place, written));
        at = from + written;
      }
      return internals.soon(undefined, false);
    };
    fitWritable(
      this,
      () => undefined,
      (chunk) => answering(() => put(chunk)),
      () => told("", internals.fileClose(open, true)),
      () => told("", internals.fileClose(open, false)),
    );
  }

  seek(position) {
    return ordered("seek", this, arguments.length, (place) => new Order(place, "seek", offset(position)));
  }

  truncate(size) {
    return ordered("truncate", this, arguments.length, (place) => new Order(place, "truncate", offset(size)));
  }

  write(data) {
    return ordered("write", this, arguments.length, (place) => orderOf(place, data));
  }

  get mode() {
    const mode = modeOf(this);
    if (mode === undefined) throw illegal();
    return mode;
  }
}

// `unsigned long long`: what isn't one becomes one.
function offset(value) {
  const n = Math.trunc(Number(value));
  if (!Number.isFinite(n)) return 0;
  return n < 0 ? 2 ** 64 + n : n;
}

function ordered(method, stream, given, make) {
  const place = calling(method, STREAM_NAME);
  return answering(() => {
    if (modeOf(stream) === undefined) throw new TypeError(`${place}Illegal invocation`);
    need(place, 1, given);
    const order = make(place);
    const writer = acquireWriter(place, stateOf(stream));
    const done = write(writer, order);
    releaseWriter(writer);
    return done;
  });
}

// `(BufferSource or Blob or USVString or WriteParams)`. Without a place, in the middle of a pipe, errors tell only what is wrong.
function orderOf(place, chunk) {
  const at = place === "" ? "" : reading("type", "WriteParams");
  if (chunk === undefined || chunk === null) throw new TypeError(`${place}The provided value is not of type 'WriteParams'.`);
  if (!isObject(chunk) || isData(chunk)) return new Order(place, "write", undefined, dataOf(place, chunk));
  const { data, position, size, type } = chunk;
  const given = data === undefined || data === null ? data : dataOf(place, data);
  const start = position === undefined || position === null ? undefined : offset(position);
  const end = size === undefined || size === null ? undefined : offset(size);
  if (type === undefined) throw new TypeError(`${place}${at}Required member is undefined.`);
  const what = choice(place + at, "WriteCommandType", ["write", "seek", "truncate"], type);
  let why;
  if (what === "seek" && start === undefined) why = "seek requires a position argument";
  if (what === "truncate" && end === undefined) why = "truncate requires a size argument";
  if (what === "write" && given === undefined) why = "write requires a data argument";
  const intro = `${place}Invalid params passed. `;
  let fault = why && new DOMException(intro + why, "SyntaxError");
  if (what === "write" && given === null) fault = new TypeError(`${intro}write requires a non-null data`);
  return new Order(place, what, what === "truncate" ? end : start, given, fault);
}

const isBlob = (v) => internals.classOf(v) === "Blob" || internals.classOf(v) === "File";
const isData = (v) => internals.isBytes(v) || isBlob(v);

function dataOf(place, value) {
  if (isObject(value) && isData(value)) return value;
  if (typeof value === "symbol") throw new TypeError(`${place}Cannot convert a Symbol value to a string`);
  return `${value}`.toWellFormed();
}

// ---- the handle that waits --------------------------------------------------------------------------------------------------------

const HANDLE_NAME = "FileSystemSyncAccessHandle";

let handleOf;

class FileSystemSyncAccessHandle {
  // `open` is 0 once it was closed.
  #it;

  static {
    handleOf = (v) => {
      if (!(isObject(v) && #it in v)) throw illegal();
      return v.#it;
    };
  }

  constructor(given = undefined, open = undefined, mode = undefined) {
    if (given !== OURS) throw new TypeError(`${making(HANDLE_NAME)}Illegal constructor`);
    this.#it = { open, mode, at: 0 };
  }

  close() {
    const it = handleOf(this);
    if (it.open !== 0) internals.fileClose(it.open, true);
    it.open = 0;
  }

  flush() {
    const it = handleOf(this);
    const place = calling("flush", HANDLE_NAME);
    needOpen(place, it, "file");
    needWriting(place, it);
  }

  getSize() {
    const it = handleOf(this);
    needOpen(calling("getSize", HANDLE_NAME), it, "file");
    return internals.fileSize(it.open);
  }

  read(buffer, options = undefined) {
    const it = handleOf(this);
    const place = calling("read", HANDLE_NAME);
    need(place, 1, arguments.length);
    const from = placeIn(place, buffer, options) ?? it.at;
    needOpen(place, it, "access handle");
    const count = internals.fileRead(it.open, from, buffer);
    it.at = from + count;
    return count;
  }

  truncate(newSize) {
    const it = handleOf(this);
    const place = calling("truncate", HANDLE_NAME);
    need(place, 1, arguments.length);
    const size = whole(place, newSize);
    needOpen(place, it, "file");
    needWriting(place, it);
    const answer = internals.fileTruncate(it.open, size);
    if (isFault(answer)) throw failure(place, answer);
    it.at = Math.min(it.at, size);
  }

  write(buffer, options = undefined) {
    const it = handleOf(this);
    const place = calling("write", HANDLE_NAME);
    need(place, 1, arguments.length);
    const from = placeIn(place, buffer, options) ?? it.at;
    needOpen(place, it, "access handle");
    needWriting(place, it);
    const count = internals.fileWrite(it.open, from, buffer);
    if (isFault(count)) throw failure(place, count);
    it.at = from + count;
    return count;
  }

  get mode() {
    return handleOf(this).mode;
  }
}

function placeIn(place, buffer, options) {
  if (!isObject(buffer) && place.includes("'write'")) throw new TypeError(`${place}parameter 1 is not of type 'ArrayBuffer'.`);
  if (!internals.isBytes(buffer)) {
    throw new TypeError(`${place}The provided value is not of type '([AllowShared] ArrayBuffer or [AllowShared] ArrayBufferView)'.`);
  }
  const { at } = dictionary(place, "FileSystemReadWriteOptions", options);
  return at === undefined ? undefined : whole(place + reading("at", "FileSystemReadWriteOptions"), at);
}

function needOpen(place, it, what) {
  if (it.open === 0) throw new DOMException(`${place}The ${what} was already closed`, "InvalidStateError");
}

function needWriting(place, it) {
  if (it.mode !== "read-only") return;
  throw new DOMException(`${place}Cannot write to access handle in 'read-only' mode`, "NoModificationAllowedError");
}

expose(FileSystemWritableFileStream, FileSystemSyncAccessHandle);

return {
  FileSystemWritableFileStream, FileSystemSyncAccessHandle,
  writable: (open, mode) => new FileSystemWritableFileStream(OURS, open, mode),
  synchronous: (open, mode) => new FileSystemSyncAccessHandle(OURS, open, mode),
};
