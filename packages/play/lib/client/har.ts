/** Archives of the network: `routeFromHAR` answers from one, or writes one with `update`; `recordHar` of a context writes one too.
 *  What answers a request, and what an archive holds, is as Playwright's harBackend.js and harTracer.js have it. (See NOTICE.) */
import * as fs from '../node/fs.ts';
import * as path from '../node/path.ts';
import type { Header } from '../native.d.ts';
import { pageEntry } from '../trace/network.ts';
import { Zip } from '../trace/zip.ts';
import type { Request, Route } from './network.ts';
import { urlMatches } from './strings.ts';

const N = globalThis.__blinkrun;
const utf8 = (bytes: Uint8Array): string => N.text.decode(bytes, 'utf8');

/** The files in a zip, each unpacked when it is read. */
function unzip(bytes: Uint8Array): Map<string, () => Uint8Array> {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.length), files = new Map<string, () => Uint8Array>();
  let end = bytes.length - 22;
  while (end >= 0 && view.getUint32(end, true) !== 0x06054b50) end--;
  if (end < 0) throw new Error('End of central directory record signature not found. Either not a zip file, or file is truncated.');
  for (let left = view.getUint16(end + 10, true), at = view.getUint32(end + 16, true); left > 0; left--) {
    const [method, size, name, extra, comment, local] = [view.getUint16(at + 10, true), view.getUint32(at + 20, true), ...[28, 30, 32].map(where => view.getUint16(at + where, true)), view.getUint32(at + 42, true)];
    files.set(utf8(bytes.subarray(at + 46, at + 46 + name)), () => {
      const from = local + 30 + view.getUint16(local + 26, true) + view.getUint16(local + 28, true), packed = bytes.subarray(from, from + size);
      return method ? N.zlib.run('inflateRaw', packed, {}) : packed;
    });
    at += 46 + name + extra + comment;
  }
  return files;
}

const redirects = [301, 302, 303, 307, 308];
const headerOf = (headers: Header[], name: string) => headers.find(header => header.name.toLowerCase() === name)?.value;
const lines = (headers: Header[]) => headers.map(({ name, value }) => `${name.toLowerCase()}:${value}`);
function boundaryOf(headers: Header[]): string | undefined {
  const type = headerOf(headers, 'content-type');
  return type?.includes('multipart/form-data') ? /boundary=(\S+)/.exec(type)?.[1] : undefined;
}

export class Archive {
  _entries: any[];
  _read: (name: string) => Uint8Array;
  constructor(file: string) {
    const bytes = fs.readFileSync(file);
    if (file.endsWith('.zip')) {
      const files = unzip(bytes), name = [...files.keys()].find(each => each.endsWith('.har'));
      if (!name) throw new Error('Specified archive does not have a .har file');
      this._read = each => { const read = files.get(each); if (!read) throw new Error(`${each} not found in file ${file}`); return read(); };
      this._entries = JSON.parse(utf8(this._read(name))).log.entries;
    } else {
      this._read = each => fs.readFileSync(path.resolve(path.dirname(file), each));
      this._entries = JSON.parse(utf8(bytes)).log.entries;
    }
  }
  _content({ _file: file, text = '', encoding }: any): Uint8Array { return file ? this._read(file) : N.text.encode(text, encoding === 'base64' ? 'base64' : 'utf8'); }
  /** The boundary of a form is another one each time. */
  _hasBody(entry: any, body: Uint8Array | null, headers: Header[]): boolean {
    if (!body || !entry.request.postData) return true;
    const known = utf8(this._content(entry.request.postData)), sent = utf8(body);
    if (known === sent) return true;
    const boundary = boundaryOf(headers), itsBoundary = boundaryOf(entry.request.headers);
    return !!boundary && !!itsBoundary && sent.replaceAll(boundary, '') === known.replaceAll(itsBoundary, '');
  }
  /** Redirects are followed in the archive. */
  _find(url: string, method: string, headers: Header[], body: Uint8Array | null): any {
    const sent = new Set(lines(headers)), visited = new Set<any>();
    for (;;) {
      const alike = (entry: any) => lines(entry.request.headers).filter(line => sent.has(line)).length;
      const found = this._entries.filter(({ request }) => request.url === url && request.method === method).filter(entry => method !== 'POST' || this._hasBody(entry, body, headers));
      const entry = found.length > 1 ? found.map(each => ({ each, count: alike(each) })).sort((a, b) => b.count - a.count)[0].each : found[0];
      if (!entry) return;
      if (visited.has(entry)) throw new Error(`Found redirect cycle for ${url}`);
      visited.add(entry);
      const { status, headers: answered } = entry.response, location = headerOf(answered, 'location');
      if (!redirects.includes(status) || !location) return entry;
      url = new URL(location, url).toString();
      if ((status < 303 && method === 'POST') || (status === 303 && method !== 'GET' && method !== 'HEAD')) method = 'GET';
    }
  }
  async answer(route: Route, notFound: string): Promise<void> {
    const request = route.request(), url = request.url();
    let answer: any;
    try {
      const entry = this._find(url, request.method(), await request.headersArray(), request.postDataBuffer());
      if (entry && entry.request.url !== url && request.isNavigationRequest()) return await route._redirect(entry.request.url);
      if (entry) answer = { status: entry.response.status, headers: Object.fromEntries(entry.response.headers.map(({ name, value }: Header) => [name, value])), body: this._content(entry.response.content) };
    } catch {} // An archive that is broken there has no answer.
    if (!answer) return notFound === 'abort' ? route.abort() : route.fallback();
    // Its request never had an answer: neither has this one.
    if (answer.status !== -1) await route.fulfill(answer);
  }
}

const isText = (type: string) => /^(text\/.*?|application\/(json|(x-)?javascript|xml.*?|ecmascript|graphql|x-www-form-urlencoded)|image\/svg(\+xml)?|application\/.*?(\+json|\+xml))(;\s*charset=.*)?$/.test(type);
interface Options { url?: string | RegExp; updateContent?: 'embed' | 'attach' | 'omit'; updateMode?: 'full' | 'minimal' }
class Recorder {
  _file: string;
  _options: Options;
  _context: any;
  _seen = new Map<Request, Promise<any> | undefined>();
  _bodies = new Map<string, Uint8Array>();
  constructor(owner: any, context: any, file: string, options: Options) {
    this._file = path.resolve(file);
    this._context = context;
    this._options = options;
    const entry = (request: Request) => { if (this._seen.has(request)) this._seen.set(request, this._entry(request)); };
    owner.on('request', (request: Request) => { if (urlMatches(context._baseURL, request.url(), options.url)) this._seen.set(request, undefined); });
    owner.on('requestfinished', entry);
    owner.on('requestfailed', entry);
  }
  _keep(content: Uint8Array, extension: string) {
    const name = `${N.text.decode(N.crypto.hash('sha1', content), 'hex')}.${extension}`;
    this._bodies.set(name, content);
    return name;
  }
  /** A body as the archive shall have it: a file of its own, a text, or nothing. */
  _place(part: any, asBase64: boolean) {
    const { _sha1: name } = part, { updateContent } = this._options;
    if (!name) return;
    delete part._sha1;
    if (updateContent === 'attach') { part._file = name; return; }
    if (updateContent === 'embed') {
      part.text = N.text.decode(this._bodies.get(name)!, asBase64 ? 'base64' : 'utf8');
      if (asBase64) part.encoding = 'base64';
    }
    this._bodies.delete(name);
  }
  async _entry(request: Request): Promise<any> {
    const info = N.requestInfo(request._id), made = await pageEntry(info, N.responseInfo(request._id), undefined, this._keep.bind(this), true), { response, request: sent } = made;
    this._place(response.content, info.resourceType === 'font' || !isText(response.content.mimeType));
    if (sent.postData) this._place(sent.postData, false);
    for (const name of ['_frameref', '_monotonicTime', 'pageref']) delete made[name];
    if (this._options.updateMode === 'minimal') {
      for (const name of ['serverIPAddress', '_serverPort', '_securityDetails']) delete made[name];
      made.timings = { send: -1, wait: -1, receive: made.timings.receive };
      made.time = Math.max(0, made.timings.receive);
      sent.cookies = []; response.cookies = [];
      sent.headersSize = sent.bodySize = response.headersSize = response.bodySize = response.content.size = -1;
      delete response._transferSize; delete response.content.compression;
    }
    return made;
  }
  async write() {
    const entries: any[] = [];
    for (const [request, entry] of this._seen) {
      const made = await (entry ?? this._entry(request));
      made.response.redirectURL = request.redirectedTo()?.url() ?? '';
      entries.push(made);
    }
    const browser = this._context.browser(), about = { version: '1.2', creator: { name: 'Playwright', version: '1.58.2' }, browser: { name: browser?.browserType().name() ?? '', version: browser?.version() ?? '' } };
    const har = JSON.stringify({ log: { ...about, entries } }, null, 2), folder = path.dirname(this._file);
    fs.mkdirSync(folder, { recursive: true });
    if (this._file.endsWith('.zip')) {
      const zip = new Zip(this._file);
      for (const [name, content] of this._bodies) zip.add(name, content);
      zip.add('har.har', har);
      zip.end();
      return;
    }
    for (const [name, content] of this._bodies) fs.writeFileSync(path.join(folder, name), content);
    fs.writeFileSync(this._file, har);
  }
}
/** Written when the context is closed. `page`: only its requests. */
export function record(context: any, page: any, file: string, { url, updateContent = 'attach', updateMode = 'minimal' }: Options) {
  (context._recorders ??= []).push(new Recorder(page ?? context, context, file, { url, updateContent, updateMode }));
}
export const recordFromOptions = (context: any, { path: file, urlFilter, content, omitContent, mode = 'full' }: any) =>
  record(context, null, file, { url: urlFilter, updateContent: content ?? (omitContent ? 'omit' : file.endsWith('.zip') ? 'attach' : 'embed'), updateMode: mode });
export async function writeAll(context: any) { for (const recorder of context._recorders.splice(0)) await recorder.write(); }
