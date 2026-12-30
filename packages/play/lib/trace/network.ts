/** Requests as entries of a HAR, as Playwright's traces have them. (See NOTICE.) */
import { endingOf } from '../client/strings.ts';
import type { Header, HttpRequest, HttpResponse, RequestInfo, ResponseInfo } from '../native.d.ts';

const N = globalThis.__blinkrun;
type Keep = (content: Uint8Array, extension: string) => string;

const headerOf = (headers: Header[], name: string) => headers.find(header => header.name.toLowerCase() === name)?.value;
const rounded = (ms: number) => Math.round(ms * 1000) / 1000;
const between = (from: number | undefined, to: number | undefined) => (to === undefined || to < 0 || from === undefined || from < 0 ? -1 : rounded(to - from));

function cookie(text: string) {
  const [first, ...rest] = text.split(';'), at = first.indexOf('='), made: any = { name: first.slice(0, Math.max(at, 0)).trim(), value: first.slice(at + 1).trim() };
  for (const part of rest) {
    const [name, value = ''] = part.trim().split(/=(.*)/s);
    switch (name.toLowerCase()) {
      case 'path': made.path = value; break;
      case 'domain': made.domain = value; break;
      case 'expires': { const date = new Date(value); if (!Number.isNaN(date.getTime())) made.expires = date.toISOString(); break; }
      case 'max-age': if (Number.isFinite(+value)) made.expires = new Date(Date.now() + +value * 1000).toISOString(); break;
      case 'httponly': made.httpOnly = true; break;
      case 'secure': made.secure = true; break;
      case 'samesite': made.sameSite = value;
    }
  }
  return made;
}
const sentCookies = (headers: Header[]) => headers.filter(h => h.name.toLowerCase() === 'cookie').flatMap(h => h.value.split(';').map(cookie));
function postData(body: Uint8Array | undefined, type: string | undefined, keep: Keep) {
  if (!body?.length) return;
  const mimeType = type ?? 'application/octet-stream', params: any[] = [];
  if (mimeType === 'application/x-www-form-urlencoded') for (const [name, value] of new URLSearchParams(N.text.decode(body, 'utf8')) as any) params.push({ name, value });
  return { mimeType, text: '', params, _sha1: keep(body, endingOf(mimeType)) };
}

function entry(url: string, method: string, headers: Header[], body: Uint8Array | undefined, time: number, keep: Keep): any {
  const queryString = [...(N.url.parse(url) ? new URL(url).searchParams : []) as any].map(([name, value]) => ({ name, value }));
  return {
    startedDateTime: new Date(N.timeOrigin + time).toISOString(), time: -1,
    request: { method, url, httpVersion: 'HTTP/1.1', cookies: sentCookies(headers), headers, queryString, headersSize: -1, bodySize: body?.length ?? 0, postData: postData(body, headerOf(headers, 'content-type'), keep) },
    response: { status: -1, statusText: '', httpVersion: 'HTTP/1.1', cookies: [], headers: [], content: { size: -1, mimeType: 'x-unknown' }, headersSize: -1, bodySize: -1, redirectURL: '', _transferSize: -1 },
    cache: {}, timings: { send: -1, wait: -1, receive: -1 }, _monotonicTime: time,
  };
}
function answered(made: any, answer: { status: number; statusText: string; headers: Header[]; httpVersion?: string; timing?: Record<string, number>; serverAddr?: { ipAddress: string; port: number } }) {
  const { status, statusText, headers, httpVersion = 'HTTP/1.1', timing = {}, serverAddr } = answer, { response } = made;
  made.request.httpVersion = httpVersion;
  Object.assign(response, { status, statusText, httpVersion, headers, cookies: headers.filter(h => h.name.toLowerCase() === 'set-cookie').map(h => cookie(h.value)) });
  response.content.mimeType = headerOf(headers, 'content-type') ?? 'x-unknown';
  made.timings = {
    dns: between(timing.domainLookupStart, timing.domainLookupEnd), connect: between(timing.connectStart, timing.connectEnd), ssl: between(timing.secureConnectionStart, timing.connectEnd),
    send: 0, wait: between(timing.requestStart, timing.responseStart), receive: between(timing.responseStart, timing.responseEnd),
  };
  made.time = Object.values(made.timings as Record<string, number>).reduce((sum, ms) => (ms > 0 ? sum + ms : sum), 0);
  if (serverAddr) { made.serverIPAddress = serverAddr.ipAddress; made._serverPort = serverAddr.port; }
  made._securityDetails = {};
}

/** A request of a page. A script's body is left out unless `scripts`: the viewer runs none. */
export async function pageEntry(info: RequestInfo, answer: ResponseInfo | null, redirect: string | undefined, keep: Keep, scripts = false): Promise<any> {
  const time = info.time ?? 0, made = entry(info.url, info.method, info.rawHeaders ?? info.headers, info.body, time, keep);
  if (info.page) made.pageref = `page@${info.page}`;
  if (info.frame) made._frameref = `frame@${info.frame}`;
  if (answer) {
    answered(made, { ...answer, headers: answer.rawHeaders ?? answer.headers });
    const { response, request } = made, { sizes } = answer;
    response.redirectURL = redirect ?? '';
    request.headersSize = sizes.requestHeadersSize ?? -1;
    response.headersSize = sizes.responseHeadersSize ?? -1;
    response.bodySize = sizes.responseBodySize ?? -1;
    response._transferSize = response.bodySize < 0 ? -1 : response.bodySize + Math.max(0, response.headersSize);
    if (!info.errorText) {
      let body: Uint8Array | undefined;
      if (scripts || info.resourceType !== 'script') try { body = await N.responseBody(info.request); } catch {}
      if (body) Object.assign(response.content, { size: body.length, _sha1: keep(body, endingOf(response.content.mimeType)) });
      response.content.compression = Math.max(0, (body?.length ?? 0) - Math.max(0, response.bodySize));
    }
  }
  if (info.errorText) made.response._failureText = info.errorText;
  if (info.outcome) made[`_was${info.outcome[0].toUpperCase()}${info.outcome.slice(1)}`] = true;
  return made;
}
/** A request of `request`, `context.request` or `page.request`. */
export function directEntry(sent: HttpRequest, answer: HttpResponse, time: number, keep: Keep): any {
  const made = entry(sent.url, sent.method, sent.headers, sent.body, time, keep);
  answered(made, answer);
  made._apiRequest = true;
  made.response.redirectURL = headerOf(answer.headers, 'location') ?? '';
  made.response.bodySize = answer.body.length;
  Object.assign(made.response.content, { size: answer.body.length, _sha1: keep(answer.body, endingOf(made.response.content.mimeType)) });
  return made;
}
