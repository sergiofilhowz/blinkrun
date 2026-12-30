// `pipeTo`: reads from one stream and writes to another until either ends.

const { promise, resolve, reject, upon, then, resolved, handled, nothing } = library("common.js");
const { cancelStream, acquireReader, releaseReader, read } = library("streams.js");
const { isClosing, abortStream, acquireWriter, releaseWriter, write, closeAfterAll, desiredSize } = library("streams_writable.js");
const { addEventListener, removeEventListener } = EventTarget.prototype;

function pipe(source, target, { preventAbort, preventCancel, preventClose, signal }) {
  const reader = acquireReader("", source);
  const writer = acquireWriter("", target);
  source.disturbed = true;
  const result = promise();
  let isShuttingDown = false;
  let lastWrite = resolved(undefined);

  const finish = (fails, error) => {
    releaseWriter(writer);
    releaseReader(reader);
    if (signal) removeEventListener.call(signal, "abort", onAbort);
    if (fails) reject(result, error);
    else resolve(result, undefined);
  };
  // What was read must be written before the pipe ends, however it does.
  const whenWritten = (next) => {
    const last = lastWrite;
    upon(last, () => (last === lastWrite ? next() : whenWritten(next)), nothing);
  };
  const shutDown = (fails, error, action = undefined) => {
    if (isShuttingDown) return;
    isShuttingDown = true;
    const act = () => {
      if (action) upon(action(), () => finish(fails, error), (other) => finish(true, other));
      else finish(fails, error);
    };
    if (target.state === "writable" && !isClosing(target)) whenWritten(act);
    else act();
  };
  const onAbort = () => {
    const { reason } = signal;
    shutDown(true, reason, () => {
      const actions = [];
      if (!preventAbort) actions.push(target.state === "writable" ? abortStream(target, reason) : resolved(undefined));
      if (!preventCancel) actions.push(source.state === "readable" ? cancelStream(source, reason) : resolved(undefined));
      return all(actions);
    });
  };
  if (signal) {
    if (signal.aborted) {
      onAbort();
      return result;
    }
    addEventListener.call(signal, "abort", onAbort);
  }

  const whenErrored = (stream, closed, steps) => (stream.state === "errored" ? steps(stream.error) : upon(closed, nothing, steps));
  whenErrored(source, reader.closed, (error) => shutDown(true, error, preventAbort ? undefined : () => abortStream(target, error)));
  whenErrored(target, writer.closed, (error) => shutDown(true, error, preventCancel ? undefined : () => cancelStream(source, error)));
  const onEnd = () => shutDown(false, undefined, preventClose ? undefined : () => closeAfterAll(writer));
  if (source.state === "closed") onEnd();
  else upon(reader.closed, onEnd, nothing);
  if (isClosing(target) || target.state === "closed") {
    const error = new TypeError("Destination stream closed");
    shutDown(true, error, preventCancel ? undefined : () => cancelStream(source, error));
  }

  const take = () => {
    if (isShuttingDown) return;
    read(reader, {
      chunk: (chunk) => {
        // In a microtask of its own: the source may be in the middle of `enqueue`.
        lastWrite = then(resolved(undefined), () => then(write(writer, chunk), undefined, nothing), undefined);
        upon(resolved(undefined), step, nothing);
      },
      close: nothing,
      error: nothing,
    });
  };
  // Where there is room the source is asked at once, and hears of it as soon as it has started.
  const step = () => {
    if (isShuttingDown) return;
    if (desiredSize(target) > 0) take();
    else upon(writer.ready, take, nothing);
  };
  step();
  return result;
}

// Fulfilled when all of them are, rejected with the first that is.
function all(promises) {
  const p = promise();
  let left = promises.length;
  if (left === 0) resolve(p, undefined);
  for (const one of promises) upon(one, () => --left || resolve(p, undefined), (reason) => reject(p, reason));
  return p;
}

return { pipe };
