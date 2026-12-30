// Node's error codes, and Failures of the native half as errors of Node.

const N = globalThis.__blinkrun;

export function codeError(Base: any, code: string, message: string): any {
  const error = new Base(message);
  error.code = code;
  // Node prints the code in the stack's first line and keeps `name` plain.
  const stack = error.stack;
  if (typeof stack === 'string') Object.defineProperty(error, 'stack', { value: stack.replace(error.name, `${error.name} [${code}]`), writable: true, configurable: true });
  return error;
}

export function describeValue(value: any): string {
  if (value == null) return ` Received ${value}`;
  if (typeof value === 'function') return ` Received function ${value.name}`;
  if (typeof value === 'object') return value.constructor?.name ? ` Received an instance of ${value.constructor.name}` : ' Received [Object: null prototype] {}';
  let text = typeof value === 'string' ? `'${value}'` : typeof value === 'bigint' ? `${value}n` : String(value);
  if (text.length > 28) text = text.slice(0, 25) + '...' + (typeof value === 'string' ? "'" : '');
  return ` Received type ${typeof value} (${text})`;
}

export function argumentError(name: string, expected: string, value: any): any {
  const what = name.includes('.') ? 'property' : 'argument';
  return codeError(TypeError, 'ERR_INVALID_ARG_TYPE', `The "${name}" ${what} must be ${expected}.${describeValue(value)}`);
}

export function rangeError(name: string, range: string, value: any): any {
  return codeError(RangeError, 'ERR_OUT_OF_RANGE', `The value of "${name}" is out of range. It must be ${range}. Received ${typeof value === 'bigint' ? value + 'n' : String(value)}`);
}

const errno: Record<string, [number, string]> = {
  EPERM: [1, 'operation not permitted'], ENOENT: [2, 'no such file or directory'], ESRCH: [3, 'no such process'],
  EINTR: [4, 'interrupted system call'], EIO: [5, 'i/o error'], EBADF: [9, 'bad file descriptor'], EAGAIN: [11, 'resource temporarily unavailable'],
  ENOMEM: [12, 'not enough memory'], EACCES: [13, 'permission denied'], EBUSY: [16, 'resource busy or locked'], EEXIST: [17, 'file already exists'],
  EXDEV: [18, 'cross-device link not permitted'], ENOTDIR: [20, 'not a directory'], EISDIR: [21, 'illegal operation on a directory'],
  EINVAL: [22, 'invalid argument'], EMFILE: [24, 'too many open files'], ETXTBSY: [26, 'text file is busy'], EFBIG: [27, 'file too large'],
  ENOSPC: [28, 'no space left on device'], EROFS: [30, 'read-only file system'], EPIPE: [32, 'broken pipe'], ENAMETOOLONG: [36, 'name too long'],
  ENOTEMPTY: [39, 'directory not empty'], ELOOP: [40, 'too many symbolic links encountered'], EADDRINUSE: [98, 'address already in use'],
  EADDRNOTAVAIL: [99, 'address not available'], ENETUNREACH: [101, 'network is unreachable'], ECONNABORTED: [103, 'software caused connection abort'],
  ECONNRESET: [104, 'connection reset by peer'], ENOTCONN: [107, 'socket is not connected'], ETIMEDOUT: [110, 'connection timed out'],
  ECONNREFUSED: [111, 'connection refused'], EHOSTUNREACH: [113, 'host is unreachable'], ENOTFOUND: [3008, 'name not known'],
};
export const errnoTable = errno;

/** `ENOENT: no such file or directory, open '/x'` */
export function systemError(failure: any, syscall: string, path?: string, dest?: string): any {
  const code = failure?.code ?? 'EIO';
  const known = errno[code];
  const where = (path === undefined ? '' : ` '${path}'`) + (dest === undefined ? '' : ` -> '${dest}'`);
  const error: any = new Error(`${code}: ${known?.[1] ?? failure?.message ?? 'unknown error'}, ${syscall}${where}`);
  if (known) error.errno = -known[0];
  error.code = code;
  error.syscall = syscall;
  if (path !== undefined) error.path = path;
  if (dest !== undefined) error.dest = dest;
  return error;
}

/** `connect ECONNREFUSED 127.0.0.1:5432` */
export function networkError(failure: any, syscall: string, address?: string, port?: number): any {
  const code = failure?.code ?? 'EIO';
  const where = address === undefined ? '' : ` ${address}` + (port === undefined ? '' : `:${port}`);
  const error: any = new Error(code === 'EIO' && failure?.message ? failure.message : `${syscall} ${code}${where}`);
  if (errno[code]) error.errno = -errno[code][0];
  error.code = code;
  error.syscall = syscall;
  if (address !== undefined) (syscall === 'getaddrinfo' ? (error.hostname = address) : (error.address = address));
  if (port !== undefined) error.port = port;
  return error;
}

/** A failure of a native that isn't about files or sockets. */
export function plainError(failure: any): any {
  if (failure instanceof Error) return failure;
  const Base: any = { TypeError, RangeError, SyntaxError }[failure?.name as string] ?? Error;
  const error: any = new Base(failure?.message ?? String(failure));
  if (failure?.code) error.code = failure.code;
  return error;
}

/** Loads a module of the library now. */
export const library = (path: string): any => N.requireModule('blinkrun:' + path);
