/** A zip file, written entry by entry: nothing of it stays in memory. */
const N = globalThis.__blinkrun;

const utf8 = (text: string): Uint8Array => N.text.encode(text, 'utf8');
/** 1 January 1980: the same content gives the same file. */
const date = 0x21;

export class Zip {
  _fd: number;
  _at = 0;
  _names = new Map<string, Uint8Array>();
  constructor(file: string) { this._fd = N.fs.open(file, 'w', 0o666); }
  has(name: string) { return this._names.has(name); }
  _write(bytes: Uint8Array) { for (let done = 0; done < bytes.length; ) done += N.fs.write(this._fd, done ? bytes.subarray(done) : bytes, -1); this._at += bytes.length; }
  /** The first of a name stays. `packed`: pictures and the like, that no packing makes smaller. */
  add(name: string, content: Uint8Array | string, packed = false) {
    if (this._names.has(name)) return;
    const data = typeof content === 'string' ? utf8(content) : content, bytes = utf8(name), stored = packed || data.length < 64;
    const body = stored ? data : N.zlib.run('deflateRaw', data, {});
    const about = new DataView(new ArrayBuffer(26));
    [20, 0x800, stored ? 0 : 8, 0, date].forEach((value, i) => about.setUint16(i * 2, value, true));
    [N.zlib.crc32(data, 0), body.length, data.length].forEach((value, i) => about.setUint32(10 + i * 4, value, true));
    about.setUint16(22, bytes.length, true);
    const common = new Uint8Array(about.buffer), local = new Uint8Array(30 + bytes.length), central = new Uint8Array(46 + bytes.length);
    local.set([0x50, 0x4b, 3, 4]); local.set(common, 4); local.set(bytes, 30);
    central.set([0x50, 0x4b, 1, 2, 20]); central.set(common, 6); new DataView(central.buffer).setUint32(42, this._at, true); central.set(bytes, 46);
    this._names.set(name, central);
    this._write(local);
    this._write(body);
  }
  end() {
    const start = this._at, count = this._names.size, last = new DataView(new ArrayBuffer(22));
    for (const central of this._names.values()) this._write(central);
    last.setUint32(0, 0x06054b50, true);
    last.setUint16(8, count, true); last.setUint16(10, count, true);
    last.setUint32(12, this._at - start, true); last.setUint32(16, start, true);
    this._write(new Uint8Array(last.buffer));
    N.fs.close(this._fd);
  }
}
