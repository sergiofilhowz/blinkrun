// The files of an origin, `navigator.storage.getDirectory()`: handles are names of places, and what stands there is in the page's
// `shared.files`, which `internals.file…` reads and changes at once. What Chromium asks another process for is told in a task.

const {
  expose, isObject, calling, making, reading, illegal, need, dictionary, whole, choice, resolved, rejected,
} = library("common.js");
const { DOMException } = window;
const OURS = Symbol();

const TEXTS = {
  NotFoundError: "A requested file or directory could not be found at the time an operation was processed.",
  TypeMismatchError: "The path supplied exists, but was not an entry of requested type.",
  InvalidModificationError: "The object can not be modified in this way.",
  NoModificationAllowedError: "An attempt was made to modify an object where modifications are not allowed.",
  NotReadableError: "The requested file could not be read, typically due to permission problems that have occurred after a reference to a file was acquired.",
  QuotaExceededError: "The operation failed because it would cause the application to exceed its storage quota.",
};

// What a native said went wrong, by the name of the error. Only the locks are found out where the call is still known.
function failure(place, name) {
  return new DOMException((name === "NoModificationAllowedError" ? place : "") + TEXTS[name], name);
}

const isFault = (answer) => typeof answer === "string";

// A promise of what a native gave.
function told(place, answer, make = undefined) {
  if (isFault(answer)) return internals.soon(failure(place, answer), true);
  return internals.soon(make ? make(answer) : undefined, false);
}

// The start of a method that gives a promise: whatever it throws rejects.
function answering(work) {
  try {
    return work();
  } catch (error) {
    return rejected(error);
  }
}

const joined = (folder, name) => (folder === "" ? name : `${folder}/${name}`);
const nameOf = (path) => path.slice(path.lastIndexOf("/") + 1);
const folderOf = (path) => path.slice(0, Math.max(path.lastIndexOf("/"), 0));
const isName = (name) => name !== "" && name !== "." && name !== ".." && !/[/\\\0]/.test(name);

// ---- handles ------------------------------------------------------------------------------------------------------------

let pathOf, movedTo;

class FileSystemHandle {
  #path;
  #folder;

  static {
    pathOf = (v) => (isObject(v) && #path in v ? v.#path : undefined);
    movedTo = (v, path) => { v.#path = path; };
  }

  constructor(given = undefined, path = undefined, folder = false) {
    if (given !== OURS) throw new TypeError(`${making("FileSystemHandle")}Illegal constructor`);
    this.#path = path;
    this.#folder = folder;
  }

  get kind() {
    if (!(isObject(this) && #path in this)) throw illegal();
    return this.#folder ? "directory" : "file";
  }

  get name() {
    if (!(isObject(this) && #path in this)) throw illegal();
    return nameOf(this.#path);
  }

  isSameEntry(other) {
    const place = calling("isSameEntry", "FileSystemHandle");
    return answering(() => {
      const path = ours(place, this);
      need(place, 1, arguments.length);
      const theirs = handleOf(place, other);
      return internals.soon(path === theirs && this.#folder === other.#folder, false);
    });
  }

  queryPermission(descriptor = undefined) {
    return permission(calling("queryPermission", "FileSystemHandle"), this, descriptor);
  }

  remove(options = undefined) {
    const place = calling("remove", "FileSystemHandle");
    return answering(() => {
      const path = ours(place, this);
      const { recursive } = dictionary(place, "FileSystemRemoveOptions", options);
      return told(place, internals.fileRemove(path, !!recursive));
    });
  }

  requestPermission(descriptor = undefined) {
    return permission(calling("requestPermission", "FileSystemHandle"), this, descriptor);
  }
}

function permission(place, handle, descriptor) {
  return answering(() => {
    ours(place, handle);
    const { mode } = dictionary(place, "FileSystemHandlePermissionDescriptor", descriptor);
    if (mode !== undefined) {
      choice(place + reading("mode", "FileSystemHandlePermissionDescriptor"), "FileSystemPermissionMode", ["read", "readwrite"], mode);
    }
    return internals.soon("granted", false);
  });
}

// The path of the object a method was called on.
function ours(place, handle, Class = FileSystemHandle) {
  const path = pathOf(handle);
  if (path === undefined || !classOf(handle, Class)) throw new TypeError(`${place}Illegal invocation`);
  return path;
}

// Files and folders are told apart by what they are, not by a prototype that scripts may have changed.
const folders = new WeakSet();
const isFolder = (handle) => folders.has(handle);
const classOf = (handle, Class) => Class === FileSystemHandle || isFolder(handle) === (Class === FileSystemDirectoryHandle);

function handleOf(place, value) {
  const path = pathOf(value);
  if (path === undefined) throw new TypeError(`${place}parameter 1 is not of type 'FileSystemHandle'.`);
  return path;
}

class FileSystemFileHandle extends FileSystemHandle {
  constructor(given = undefined, path = undefined) {
    if (given !== OURS) throw new TypeError(`${making("FileSystemFileHandle")}Illegal constructor`);
    super(given, path, false);
  }

  createWritable(options = undefined) {
    const place = calling("createWritable", "FileSystemFileHandle");
    return answering(() => {
      const path = ours(place, this, FileSystemFileHandle);
      const { keepExistingData, mode: given } = dictionary(place, "FileSystemCreateWritableOptions", options);
      const mode = given === undefined ? "siloed" : choice(
        place + reading("mode", "FileSystemCreateWritableOptions"), "FileSystemWritableFileStreamMode", ["exclusive", "siloed"], given,
      );
      const open = internals.fileOpen(path, mode, !!keepExistingData);
      return told(place, open, () => library("files_open.js").writable(open, mode));
    });
  }

  getFile() {
    const place = calling("getFile", "FileSystemFileHandle");
    return answering(() => told(place, internals.fileSnapshot(ours(place, this, FileSystemFileHandle)), (file) => file));
  }

  // `move(name)`, `move(folder)` and `move(folder, name)`.
  move(first, name = undefined) {
    const place = calling("move", "FileSystemFileHandle");
    return answering(() => {
      const path = ours(place, this, FileSystemFileHandle);
      need(place, 1, arguments.length);
      const isPlace = isObject(first) && pathOf(first) !== undefined && isFolder(first);
      let next = nameOf(path);
      if (!isPlace) next = `${first}`.toWellFormed();
      else if (name !== undefined) next = `${name}`.toWellFormed();
      if (!isName(next)) throw new TypeError(place.slice(0, -2));
      const to = joined(isPlace ? pathOf(first) : folderOf(path), next);
      const answer = internals.fileMove(path, to);
      if (answer === "NoModificationAllowedError") {
        const text = `${place}Failed to move ${nameOf(path)}. A FileSystemHandle cannot be moved while it is locked.`;
        return internals.soon(new DOMException(text, answer), true);
      }
      if (!isFault(answer)) movedTo(this, to);
      return told(place, answer);
    });
  }
}

// Only dedicated workers may wait for a file.
if (typeof window.DedicatedWorkerGlobalScope === "function") {
  const { createSyncAccessHandle } = {
    createSyncAccessHandle(options = undefined) {
      const place = calling("createSyncAccessHandle", "FileSystemFileHandle");
      return answering(() => {
        const path = ours(place, this, FileSystemFileHandle);
        const { mode: given } = dictionary(place, "FileSystemCreateSyncAccessHandleOptions", options);
        const mode = given === undefined ? "readwrite" : choice(
          place + reading("mode", "FileSystemCreateSyncAccessHandleOptions"), "FileSystemSyncAccessHandleMode",
          ["readwrite", "read-only", "readwrite-unsafe"], given,
        );
        const open = internals.fileOpen(path, mode, true);
        if (open === "NoModificationAllowedError") {
          const why = "Access Handles cannot be created if there is another open Access Handle or Writable stream associated with the same file.";
          return internals.soon(new DOMException(place + why, open), true);
        }
        return told(place, open, () => library("files_open.js").synchronous(open, mode));
      });
    },
  };
  Object.defineProperty(FileSystemFileHandle.prototype, "createSyncAccessHandle", {
    value: createSyncAccessHandle, writable: true, enumerable: true, configurable: true,
  });
}

class FileSystemDirectoryHandle extends FileSystemHandle {
  constructor(given = undefined, path = undefined) {
    if (given !== OURS) throw new TypeError(`${making("FileSystemDirectoryHandle")}Illegal constructor`);
    super(given, path, true);
    folders.add(this);
  }

  getDirectoryHandle(name, options = undefined) {
    const place = calling("getDirectoryHandle", "FileSystemDirectoryHandle");
    return answering(() => found(place, this, arguments.length, name, options, "FileSystemGetDirectoryOptions", true));
  }

  getFileHandle(name, options = undefined) {
    const place = calling("getFileHandle", "FileSystemDirectoryHandle");
    return answering(() => found(place, this, arguments.length, name, options, "FileSystemGetFileOptions", false));
  }

  removeEntry(name, options = undefined) {
    const place = calling("removeEntry", "FileSystemDirectoryHandle");
    return answering(() => {
      const folder = ours(place, this, FileSystemDirectoryHandle);
      need(place, 1, arguments.length);
      const text = `${name}`.toWellFormed();
      const { recursive } = dictionary(place, "FileSystemRemoveOptions", options);
      if (!isName(text)) throw new TypeError(`${place}Name is not allowed.`);
      return told(place, internals.fileRemove(joined(folder, text), !!recursive));
    });
  }

  resolve(possibleDescendant) {
    const place = calling("resolve", "FileSystemDirectoryHandle");
    return answering(() => {
      const folder = ours(place, this, FileSystemDirectoryHandle);
      need(place, 1, arguments.length);
      const path = handleOf(place, possibleDescendant);
      return internals.soon(steps(folder, path, isFolder(possibleDescendant)), false);
    });
  }

  entries() {
    return walk(calling("entries", "FileSystemDirectoryHandle"), this, "entries");
  }

  keys() {
    return walk(calling("keys", "FileSystemDirectoryHandle"), this, "keys");
  }

  values() {
    return walk(calling("values", "FileSystemDirectoryHandle"), this, "values");
  }
}

// The names on the way from a folder to what is in it, or null.
function steps(folder, path, given) {
  if (folder === path && given) return [];
  if (folder !== "" && !path.startsWith(`${folder}/`)) return null;
  return (folder === "" ? path : path.slice(folder.length + 1)).split("/");
}

function found(place, handle, given, name, options, dictionaryName, folder) {
  const parent = ours(place, handle, FileSystemDirectoryHandle);
  need(place, 1, given);
  const text = `${name}`.toWellFormed();
  const { create } = dictionary(place, dictionaryName, options);
  if (!isName(text)) throw new TypeError(`${place}Name is not allowed.`);
  const path = joined(parent, text);
  return told(place, internals.fileFind(path, folder, !!create), () => handleAt(folder, path));
}

const handleAt = (folder, path) => (folder ? new FileSystemDirectoryHandle(OURS, path) : new FileSystemFileHandle(OURS, path));

// ---- what a folder holds --------------------------------------------------------------------------------------------------

const walks = new WeakMap();

function walk(place, handle, kind) {
  if (pathOf(handle) === undefined || !isFolder(handle)) throw illegal();
  const iterator = Object.create(iteratorPrototype);
  const folder = pathOf(handle);
  walks.set(iterator, { folder, kind, at: 0, names: internals.fileNames(folder) });
  return iterator;
}

const { next } = {
  next() {
    const it = isObject(this) ? walks.get(this) : undefined;
    if (!it) return rejected(new TypeError(`${calling("next", "AsyncIterator_FileSystemDirectoryHandle")}Illegal invocation`));
    if (isFault(it.names)) return told("", it.names);
    if (it.at === it.names.length) return internals.soon({ done: true, value: undefined }, false);
    const name = it.names[it.at];
    const handle = it.kind === "keys" ? undefined : handleAt(it.names[it.at + 1], joined(it.folder, name));
    it.at += 2;
    const value = { entries: [name, handle], keys: name, values: handle }[it.kind];
    return internals.soon({ done: false, value }, false);
  },
};

const iteratorPrototype = Object.create(Object.getPrototypeOf(Object.getPrototypeOf(async function* () {}.prototype)), {
  next: { value: next, writable: true, enumerable: true, configurable: true },
  [Symbol.toStringTag]: { value: "FileSystemDirectoryHandle AsyncIterator", configurable: true },
});

// ---- watching --------------------------------------------------------------------------------------------------------------

// By their numbers: they live as long as they watch.
const watches = new Map();

let observerOf;

class FileSystemObserver {
  #callback;
  #watches = [];

  static {
    observerOf = (v) => (isObject(v) && #callback in v ? { callback: v.#callback, watches: v.#watches } : undefined);
  }

  constructor(callback) {
    const place = making("FileSystemObserver");
    need(place, 1, arguments.length);
    if (typeof callback !== "function") throw new TypeError(`${place}parameter 1 is not of type 'Function'.`);
    this.#callback = callback;
  }

  disconnect() {
    const it = observerOf(this);
    if (!it) throw illegal();
    for (const id of it.watches.splice(0)) {
      watches.delete(id);
      internals.fileUnwatch(id);
    }
  }

  observe(handle, options = undefined) {
    const place = calling("observe", "FileSystemObserver");
    return answering(() => {
      const it = observerOf(this);
      if (!it) throw new TypeError(`${place}Illegal invocation`);
      need(place, 1, arguments.length);
      const path = handleOf(place, handle);
      const { recursive } = dictionary(place, "FileSystemObserverObserveOptions", options);
      const id = internals.fileWatch(path, isFolder(handle), !!recursive);
      return told(place, id, () => {
        watches.set(id, { observer: this, root: handleAt(isFolder(handle), path), path });
        it.watches.push(id);
      });
    });
  }
}

// What happened to a file that somebody watches: called by the page. `from` is null unless it was moved.
function heard(id, type, path, from, folder) {
  const watch = watches.get(id);
  if (!watch) return;
  const { observer, root, path: start } = watch;
  if (type === "errored") watches.delete(id);
  const gone = type === "disappeared" || type === "errored";
  const record = {
    changedHandle: gone ? null : handleAt(folder, path),
    relativePathComponents: path === start ? [] : steps(start, path, true),
    relativePathMovedFrom: from === null ? null : steps(start, from, true),
    root,
    type,
  };
  observerOf(observer).callback([record], observer);
}

expose(FileSystemHandle, FileSystemFileHandle, FileSystemDirectoryHandle, FileSystemObserver);
Object.defineProperty(FileSystemDirectoryHandle.prototype, Symbol.asyncIterator, {
  value: FileSystemDirectoryHandle.prototype.entries, writable: true, enumerable: false, configurable: true,
});

// ---- for the page and the other file ---------------------------------------------------------------------------------------

return {
  FileSystemHandle, FileSystemFileHandle, FileSystemDirectoryHandle, FileSystemObserver,
  root: () => handleAt(true, ""),
  // Whether a value is a handle, and which: for cloning.
  partsOf: (value) => (pathOf(value) === undefined ? null : [isFolder(value), pathOf(value)]),
  handleAt, heard, failure, isFault, answering, told, OURS,
};
