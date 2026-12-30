const url = globalThis.__blinkrun.url;
export const toASCII = (domain: string) => url.domainToASCII(domain) || domain, toUnicode = (domain: string) => url.domainToUnicode(domain) || domain;
export const encode = (text: string) => toASCII(text).replace(/^xn--/, ''), decode = (text: string) => toUnicode('xn--' + text);
export const ucs2 = { decode: (text: string) => Array.from(text, c => c.codePointAt(0)), encode: (codes: number[]) => String.fromCodePoint(...codes) }, version = '2.1.0';
export default { toASCII, toUnicode, encode, decode, ucs2, version };
