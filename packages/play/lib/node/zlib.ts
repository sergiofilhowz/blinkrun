import { Buffer, wrap } from './buffer.ts';
import { plainError } from './errors.ts';
import { toBytes } from './fs.ts';
import { Transform } from './stream.ts';
import { nextTick } from './timers.ts';

const native = globalThis.__blinkrun.zlib;
export const constants: any = {
  Z_NO_FLUSH: 0, Z_PARTIAL_FLUSH: 1, Z_SYNC_FLUSH: 2, Z_FULL_FLUSH: 3, Z_FINISH: 4, Z_BLOCK: 5, Z_OK: 0, Z_STREAM_END: 1, Z_NEED_DICT: 2, Z_ERRNO: -1, Z_STREAM_ERROR: -2, Z_DATA_ERROR: -3, Z_MEM_ERROR: -4, Z_BUF_ERROR: -5, Z_VERSION_ERROR: -6,
  Z_NO_COMPRESSION: 0, Z_BEST_SPEED: 1, Z_BEST_COMPRESSION: 9, Z_DEFAULT_COMPRESSION: -1, Z_FILTERED: 1, Z_HUFFMAN_ONLY: 2, Z_RLE: 3, Z_FIXED: 4, Z_DEFAULT_STRATEGY: 0, Z_MIN_WINDOWBITS: 8, Z_MAX_WINDOWBITS: 15, Z_DEFAULT_WINDOWBITS: 15,
  BROTLI_OPERATION_PROCESS: 0, BROTLI_OPERATION_FLUSH: 1, BROTLI_OPERATION_FINISH: 2, BROTLI_PARAM_MODE: 0, BROTLI_PARAM_QUALITY: 1, BROTLI_PARAM_LGWIN: 2, BROTLI_PARAM_SIZE_HINT: 5, BROTLI_MIN_QUALITY: 0, BROTLI_MAX_QUALITY: 11, BROTLI_DEFAULT_QUALITY: 11, ZSTD_c_compressionLevel: 100,
};
function run(mode: any, data: any, options: any = {}) {
  const params = options.params ?? {}, flush = options.finishFlush ?? options.flush;
  const opts = { level: mode.startsWith('zstd') ? params[100] : options.level, windowBits: options.windowBits, quality: params[1], finish: flush === undefined || flush === 0 || flush === 4 };
  try { return wrap(native.run(mode, typeof data === 'string' ? Buffer.from(data) : toBytes(data), opts)); } catch (failure: any) {
    const error = plainError(failure);
    error.errno = constants[failure.code] ?? -3;
    throw error;
  }
}
class Codec extends (Transform as any) {
  _parts: any[] = []; _mode: string; _codecOptions: any; bytesWritten = 0;
  constructor(mode: string, options?: any) { super(options); this._mode = mode; this._codecOptions = options; }
  _transform(chunk: any, _: any, callback: any) { this.bytesWritten += chunk.length; this._parts.push(chunk); callback(); }
  _flush(callback: any) { let out: any; try { out = run(this._mode, Buffer.concat(this._parts), this._codecOptions); } catch (error) { return callback(error); } callback(null, out); }
  flush(_kind?: any, callback?: any) { if (typeof _kind === 'function') callback = _kind; if (callback) nextTick(callback); }
  close(callback?: any) { if (callback) nextTick(callback); this.destroy(); }
}
const zlib: any = { constants, codes: {}, crc32: (data: any, value = 0) => native.crc32(typeof data === 'string' ? Buffer.from(data) : toBytes(data), value) };
for (const [name, mode] of [['Gzip', 'gzip'], ['Gunzip', 'gunzip'], ['Deflate', 'deflate'], ['Inflate', 'inflate'], ['DeflateRaw', 'deflateRaw'], ['InflateRaw', 'inflateRaw'], ['Unzip', 'unzip'], ['BrotliCompress', 'brotliCompress'], ['BrotliDecompress', 'brotliDecompress'], ['ZstdCompress', 'zstdCompress'], ['ZstdDecompress', 'zstdDecompress']]) {
  zlib[name] = class extends Codec { constructor(options?: any) { super(mode, options); } };
  zlib['create' + name] = (options?: any) => new Codec(mode, options);
  zlib[mode + 'Sync'] = (data: any, options?: any) => run(mode, data, options);
  zlib[mode] = (data: any, options: any, callback?: any) => {
    if (typeof options === 'function') { callback = options; options = {}; }
    let error: any = null, value: any;
    try { value = run(mode, data, options); } catch (e) { error = e; }
    nextTick(() => (error ? callback(error) : callback(null, value)));
  };
}
export default zlib;
export const { crc32, gzip, gzipSync, gunzip, gunzipSync, deflate, deflateSync, inflate, inflateSync, deflateRaw, deflateRawSync, inflateRaw, inflateRawSync, unzip, unzipSync, brotliCompress, brotliCompressSync, brotliDecompress, brotliDecompressSync, zstdCompressSync, zstdDecompressSync,
  createGzip, createGunzip, createDeflate, createInflate, createDeflateRaw, createInflateRaw, createUnzip, createBrotliCompress, createBrotliDecompress, Gzip, Gunzip, Deflate, Inflate, DeflateRaw, InflateRaw, Unzip, BrotliCompress, BrotliDecompress, codes } = zlib;
