// `navigator.registerProtocolHandler`: which schemes and addresses it takes, and what it says of the others.
(async () => {
  const out = {}, here = location.href.split('#')[0], tell = (name, f) => { try { out[name] = String(f()); } catch (e) { out[name] = e.name + ': ' + e.message; } };
  for (const f of ['registerProtocolHandler', 'unregisterProtocolHandler']) {
    for (const url of ['%s', 'x/%s', '#%s', '', '%S', 'http://%s.com', here, 'http://example.com', 'http://[v8.:::]//url=%s', 'https://test:test/', 'https://test:test/%s', 'http://example.com/%s', 'mailto:%s', 'foo://a/%s', 'data:,%s', 'blob:x%s'])
      tell(f + ' ' + url.replace(here, 'HERE'), () => navigator[f]('mailto', url));
    for (const scheme of ['tel', 'TEL', 'web+a', 'WEB+aB', 'ethereum', 'ipfs', 'ssb', 'cabal', 'http', 'about', 'foo', '', 'web+', 'web+1', 'web+a b', 'mailto:', 'web+é', 'fweb+oo', 'ext+a', 'smsto', 'matrix', 'ftps', 'wtai', 'gemini', 'nostr', 'payto', 'openpgp4fpr', 'pay', 'paytm', 'dat', 'did', 'doi', 'dweb', 'hyper', 'ipns', 'im', 'news'])
      tell(f + ' ' + scheme, () => navigator[f](scheme, here + '?%s'));
    tell(f + ' nothing', () => navigator[f]());
    tell(f + ' one', () => navigator[f]('tel'));
    tell(f + ' wrong receiver', () => navigator[f].call({}, 'tel', '%s'));
  }
  return out;
})()
