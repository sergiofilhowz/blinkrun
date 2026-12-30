// Streams that go to another realm: each end stays where it was and talks to a new one there through a pair of ports.

const { promise, resolve, resolved, rejected, handled, upon, then, nothing } = library("common.js");
const { streamOf, isLocked, createStream } = library("streams.js");
const { stateOf: writableOf, isLocked: isWritableLocked, createWritable } = library("streams_writable.js");
const { transformOf, joined } = library("streams_transform.js");
const { pipe } = library("streams_pipe.js");

const { MessageChannel, MessagePort, DOMException } = window;
const { apply } = Reflect;
const { getOwnPropertyDescriptor } = Object;
const post = MessagePort.prototype.postMessage;
const close = MessagePort.prototype.close;
const setMessage = getOwnPropertyDescriptor(MessagePort.prototype, "onmessage").set;
const setMessageError = getOwnPropertyDescriptor(MessagePort.prototype, "onmessageerror").set;

const NONE = 0, READABLE = 1, WRITABLE = 2, TRANSFORM = 3;

function kindOf(value) {
  if (streamOf(value)) return READABLE;
  if (writableOf(value)) return WRITABLE;
  return transformOf(value) ? TRANSFORM : NONE;
}

const say = (port, type, value) => apply(post, port, [{ type, value }]);
const end = (port) => apply(close, port, []);

// The other side hears of the error; what can't be sent itself is told in its place.
function sayError(port, type, value) {
  try {
    say(port, type, value);
    return undefined;
  } catch (error) {
    say(port, "error", error);
    return { error };
  }
}

function hear(port, message, fail) {
  apply(setMessage, port, [(event) => message(event.data.type, event.data.value)]);
  apply(setMessageError, port, [() => {
    const error = new DOMException("The message could not be cloned.", "DataCloneError");
    sayError(port, "error", error);
    fail(error);
    end(port);
  }]);
}

// A stream of the chunks that come through a port.
function readableFrom(port) {
  const stream = createStream(
    () => resolved(undefined),
    () => {
      say(port, "pull", undefined);
      return resolved(undefined);
    },
    (reason) => {
      const failed = sayError(port, "error", reason);
      end(port);
      return failed ? rejected(failed.error) : resolved(undefined);
    },
    0,
  );
  const { controller } = stream;
  hear(port, (type, value) => {
    if (type === "chunk") controller.enqueue(value);
    else if (type === "close") {
      controller.close();
      end(port);
    } else if (type === "error") {
      controller.error(value);
      end(port);
    }
  }, (error) => controller.error(error));
  return stream.object;
}

// A stream whose chunks go through a port.
function writableTo(port) {
  let pulled = promise();
  const goOn = () => {
    if (!pulled) return;
    resolve(pulled, undefined);
    pulled = undefined;
  };
  const stream = createWritable(
    () => resolved(undefined),
    (chunk) => then(pulled ?? resolved(undefined), () => {
      pulled = promise();
      const failed = sayError(port, "chunk", chunk);
      if (!failed) return undefined;
      end(port);
      throw failed.error;
    }, undefined),
    () => {
      say(port, "close", undefined);
      end(port);
      return resolved(undefined);
    },
    (reason) => {
      const failed = sayError(port, "error", reason);
      end(port);
      return failed ? rejected(failed.error) : resolved(undefined);
    },
  );
  const { controller } = stream;
  hear(port, (type, value) => {
    if (type === "error") controller.errorIfNeeded(value);
    if (type === "pull" || type === "error") goOn();
  }, (error) => {
    controller.errorIfNeeded(error);
    goOn();
  });
  return stream;
}

const PLAIN = { preventAbort: false, preventCancel: false, preventClose: false, signal: undefined };

function releaseReadable(stream) {
  const { port1, port2 } = new MessageChannel();
  handled(pipe(stream, writableTo(port1), PLAIN));
  return port2;
}

function releaseWritable(stream) {
  const { port1, port2 } = new MessageChannel();
  handled(pipe(streamOf(readableFrom(port1)), stream, PLAIN));
  return port2;
}

// The ports for the new ends, or null for a stream that is locked.
function release(value) {
  switch (kindOf(value)) {
    case READABLE: {
      const stream = streamOf(value);
      return isLocked(stream) ? null : [releaseReadable(stream)];
    }
    case WRITABLE: {
      const stream = writableOf(value);
      return isWritableLocked(stream) ? null : [releaseWritable(stream)];
    }
    default: {
      const { readable, writable } = transformOf(value);
      if (isLocked(readable) || isWritableLocked(writable)) return null;
      return [releaseReadable(readable), releaseWritable(writable)];
    }
  }
}

function adopt(kind, first, second) {
  if (kind === READABLE) return readableFrom(first);
  if (kind === WRITABLE) return writableTo(first).object;
  return joined(streamOf(readableFrom(first)), writableTo(second));
}

return { kindOf, release, adopt };
