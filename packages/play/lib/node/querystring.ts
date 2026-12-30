const plain = /[A-Za-z0-9\-_.!~*'()]/;
export const escape = (value: any): string => encodeURIComponent(typeof value === 'object' ? String(value) : value);
export function unescape(value: string): string {
  try { return decodeURIComponent(value); } catch { return value.replace(/%([0-9a-f]{2})/gi, (_, hex) => String.fromCharCode(parseInt(hex, 16))); }
}
const print = (value: any): string => typeof value === 'string' ? value : typeof value === 'number' && isFinite(value) ? String(value) : typeof value === 'bigint' || typeof value === 'boolean' ? String(value) : '';
export function stringify(object: any, separator = '&', equals = '=', options?: any): string {
  if (object === null || typeof object !== 'object') return '';
  const encode = options?.encodeURIComponent ?? querystring.escape;
  const out: string[] = [];
  for (const [key, value] of Object.entries(object)) {
    if (Array.isArray(value)) for (const item of value) out.push(encode(print(key)) + equals + encode(print(item)));
    else out.push(encode(print(key)) + equals + encode(print(value)));
  }
  return out.join(separator);
}
export function parse(text: string, separator = '&', equals = '=', options?: any): any {
  const result: any = Object.create(null);
  if (typeof text !== 'string' || !text) return result;
  const decode = options?.decodeURIComponent ?? querystring.unescape;
  let parts = text.split(separator);
  const max = options?.maxKeys ?? 1000;
  if (max > 0) parts = parts.slice(0, max);
  for (const part of parts) {
    if (!part) continue;
    const at = part.indexOf(equals);
    const key = decode((at < 0 ? part : part.slice(0, at)).replace(/\+/g, ' ')), value = at < 0 ? '' : decode(part.slice(at + equals.length).replace(/\+/g, ' '));
    if (!(key in result)) result[key] = value;
    else if (Array.isArray(result[key])) result[key].push(value);
    else result[key] = [result[key], value];
  }
  return result;
}
void plain;
export const encode = stringify, decode = parse;
const querystring = { stringify, parse, escape, unescape, encode, decode };
export default querystring;
