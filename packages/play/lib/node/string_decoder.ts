import { Buffer } from './buffer.ts';

/** Gives whole characters only; the bytes of a cut one wait for the next call. */
export function StringDecoder(this: any, encoding?: string) {
  const name = String(encoding ?? 'utf8').toLowerCase().replace('-', '');
  if (!Buffer.isEncoding(name) && !Buffer.isEncoding(encoding)) throw Object.assign(new TypeError(`Unknown encoding: ${encoding}`), { code: 'ERR_UNKNOWN_ENCODING' });
  this.encoding = name === 'ucs2' || name === 'utf16le' ? 'utf16le' : name === 'binary' ? 'latin1' : name;
  this.rest = Buffer.alloc(0);
}
/** How many bytes at the end belong to a character that isn't whole. */
function unfinished(data: any, encoding: string): number {
  if (encoding === 'utf8') {
    for (let back = 1; back <= Math.min(3, data.length); back++) {
      const byte = data[data.length - back];
      if ((byte & 0xc0) === 0x80) continue;
      const need = byte >= 0xf0 && byte < 0xf8 ? 4 : byte >= 0xe0 ? (byte < 0xf0 ? 3 : 1) : byte >= 0xc2 ? 2 : 1;
      return need > back ? back : 0;
    }
    return 0;
  }
  if (encoding === 'utf16le') {
    const odd = data.length % 2;
    return data.length - odd >= 2 && (data[data.length - odd - 1] & 0xfc) === 0xd8 ? odd + 2 : odd;
  }
  return encoding === 'base64' || encoding === 'base64url' ? data.length % 3 : 0;
}
StringDecoder.prototype.write = function (this: any, data: any): string {
  if (typeof data === 'string') return data;
  let bytes = Buffer.from(data.buffer, data.byteOffset, data.byteLength);
  if (this.rest.length) bytes = Buffer.concat([this.rest, bytes]);
  const keep = unfinished(bytes, this.encoding);
  this.rest = keep ? Buffer.from(bytes.subarray(bytes.length - keep)) : bytes.subarray(0, 0);
  return bytes.toString(this.encoding, 0, bytes.length - keep);
};
StringDecoder.prototype.end = function (this: any, data?: any): string {
  const out = (data === undefined ? '' : this.write(data)) + this.rest.toString(this.encoding);
  this.rest = Buffer.alloc(0);
  return out;
};
export default { StringDecoder };
