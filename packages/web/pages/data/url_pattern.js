(async () => {
  // Each question is an expression or a body; its text is its name.
  const show = (v) => {
    try {
      if (v instanceof DOMException) return `DOM ${v.name}: ${v.message}`;
      if (v instanceof Error) return `${v.name}: ${v.message}`;
      if (typeof v === "function") return `function ${v.name}`;
      if (v && typeof v === "object") return Object.prototype.toString.call(v) + JSON.stringify(v);
      return typeof v === "string" ? JSON.stringify(v) : typeof v === "bigint" ? `${v}n` : Object.is(v, -0) ? "-0" : String(v);
    } catch { return "unshowable"; }
  };
  const out = {};
  let count = 0;
  const ask = async (f) => {
    const name = `${++count} ${String(f).replace(/^async \(\) => \(?/, "").replace(/\s+/g, " ").slice(0, 70)}`;
    let timer;
    const late = new Promise((_, no) => { timer = setTimeout(() => no(new Error("TIMEOUT")), 4000); });
    try { out[name] = show(await Promise.race([f(), late])); } catch (e) { out[name] = "THROWS " + show(e); }
    clearTimeout(timer);
  };
  await ask(async () => ([URLPattern.length, Object.getOwnPropertyNames(URLPattern.prototype).sort().join(), Object.getOwnPropertyNames(URLPattern).sort().join(), String(new URLPattern()), URLPattern.prototype.test.length, URLPattern.prototype.exec.length]));
  await ask(async () => { const p = new URLPattern(); return [p.protocol, p.username, p.password, p.hostname, p.port, p.pathname, p.search, p.hash, p.hasRegExpGroups] });
  await ask(async () => { const p = new URLPattern('https://*.example.com:8080/a/:id{/x}?/(b|c)+?q=:q#h*'); return [p.protocol, p.username, p.password, p.hostname, p.port, p.pathname, p.search, p.hash, p.hasRegExpGroups] });
  await ask(async () => { const p = new URLPattern('/books/:id', 'https://a.test:8443/x/y?z#h'); return [p.protocol, p.username, p.password, p.hostname, p.port, p.pathname, p.search, p.hash] });
  await ask(async () => { const p = new URLPattern('books/:id', 'https://a.test/x/y?z#h'); return [p.pathname, p.test('https://a.test/x/books/2'), p.test('books/2', 'https://a.test/x/'), p.test('/books/2')] });
  await ask(async () => { const r = new URLPattern({ pathname: '/a/:id/:rest*' }).exec({ pathname: '/a/1/b/c' }); return [Object.keys(r), r] });
  await ask(async () => { const r = new URLPattern({ pathname: '/a/:id?' }).exec('https://u:p@h.test/a'); return [r, 'id' in r.pathname.groups, r.pathname.groups.id] });
  await ask(async () => { const r = new URLPattern({ pathname: '/a/:id?' }).exec('/a/2', 'https://u:p@h.test/a?x#y'); return r });
  await ask(async () => (Object.getOwnPropertyDescriptor(new URLPattern().exec('http://a.test/').pathname, 'groups')));
  await ask(async () => (new URLPattern().exec('nope')));
  await ask(async () => (new URLPattern().test('nope')));
  await ask(async () => (new URLPattern('nope')));
  await ask(async () => (new URLPattern('/a')));
  await ask(async () => (new URLPattern('/a', 'bad')));
  await ask(async () => (new URLPattern({ baseURL: 'bad' })));
  await ask(async () => (new URLPattern({}, 'http://a.test')));
  await ask(async () => (new URLPattern({}, 5)));
  await ask(async () => (new URLPattern({}, { ignoreCase: 1 }, 1).protocol));
  await ask(async () => (new URLPattern(5)));
  await ask(async () => (new URLPattern(null).protocol));
  await ask(async () => (new URLPattern({ pathname: '(' })));
  await ask(async () => (new URLPattern({ pathname: '/(a' })));
  await ask(async () => (new URLPattern({ pathname: '/(?a)' })));
  await ask(async () => (new URLPattern({ pathname: '/((a))' })));
  await ask(async () => (new URLPattern({ pathname: '/()' })));
  await ask(async () => (new URLPattern({ pathname: '/(\\' })));
  await ask(async () => (new URLPattern({ pathname: '/(é)' })));
  await ask(async () => (new URLPattern({ pathname: '/\\' })));
  await ask(async () => (new URLPattern({ pathname: '/:' })));
  await ask(async () => (new URLPattern({ pathname: '/:a:a' })));
  await ask(async () => (new URLPattern({ pathname: '/:a/:a' })));
  await ask(async () => (new URLPattern({ pathname: '/{a' })));
  await ask(async () => (new URLPattern({ pathname: '/a}' })));
  await ask(async () => (new URLPattern({ pathname: '/{a{b}}' })));
  await ask(async () => (new URLPattern({ pathname: '/(*)' })));
  await ask(async () => (new URLPattern({ pathname: '/([)' })));
  await ask(async () => (new URLPattern({ pathname: '/**' }).pathname));
  await ask(async () => (new URLPattern({ pathname: '/a?*' }).pathname));
  await ask(async () => (new URLPattern({ pathname: '+' })));
  await ask(async () => (new URLPattern({ protocol: 'ht tp' })));
  await ask(async () => (new URLPattern({ protocol: 'café' })));
  await ask(async () => (new URLPattern({ hostname: 'a b' })));
  await ask(async () => (new URLPattern({ hostname: 'exa%mple.com' })));
  await ask(async () => (new URLPattern({ hostname: '[::zz]' })));
  await ask(async () => (new URLPattern({ port: 'x' })));
  await ask(async () => (new URLPattern({ port: '99999' })));
  await ask(async () => (new URLPattern({ protocol: 'https', port: '443' }).port));
  await ask(async () => (new URLPattern({ pathname: '/café/:naïve' }).pathname));
  await ask(async () => (new URLPattern('data\\:text/*').protocol));
  await ask(async () => (new URLPattern('https://a.test:x/')));
  await ask(async () => (new URLPattern({ pathname: '/A/:x' }, { ignoreCase: true }).test('http://h.test/a/B')));
  await ask(async () => (new URLPattern('https://a.test/A', { ignoreCase: true }).test('https://a.test/a')));
  await ask(async () => (new URLPattern('/A', 'https://a.test', { ignoreCase: true }).test('https://a.test/a')));
  await ask(async () => (new URLPattern({ pathname: '/a' }).test({ pathname: '/a' }, 'http://a.test')));
  await ask(async () => (new URLPattern({ pathname: '/a' }).exec({ pathname: '/a' }, 'http://a.test')));
  await ask(async () => (new URLPattern({ pathname: '/a' }).test({ pathname: '/a', baseURL: 'bad' })));
  await ask(async () => (new URLPattern({ pathname: '/a' }).exec(5)));
  await ask(async () => (new URLPattern({ pathname: 'a' }).pathname));
  await ask(async () => (new URLPattern({ pathname: 'a', baseURL: 'http://h.test/b/c' }).pathname));
  await ask(async () => (URLPattern('x')));
  await ask(async () => (URLPattern.prototype.test.call({})));
  await ask(async () => (Object.getOwnPropertyDescriptor(URLPattern.prototype, 'hash').get.call({})));
  await ask(async () => { const l = []; for (const p of ['/:a(\\d+)', '/{:a}?', '/{a}', '/{a}?', '/{a:b}*', '/{:a}b', '/:a{b}', '/:a.b', '/:a\\.b', '/:aé', '/(.*)', '/:a(.*)', '/{*}', '/*?', '/a*b', '/{a*}', '/:a-:b', '{/:a}+', '/:a([^\\/]+?)', '*:a', '*(b)', ':a(b)c', '/{:a}{b}', '/x{:a}', '/\\:a', '/a b', '/a%20b', '{a}{b}', '(a)(b)']) l.push(p + ' ' + new URLPattern({ pathname: p }).pathname); return l });
  await ask(async () => { const l = []; for (const p of ['{:a}.com', '*.a.com', ':sub.a.com', ':sub(x|y).com', 'ä.com', 'A.COM', '{a.}?b.com', '[\\:\\:1]', '[:x]', 'a.com:80', '(a).b']) { try { l.push(p + ' ' + new URLPattern({ hostname: p }).hostname) } catch (e) { l.push(p + ' ' + e.message) } } return l });
  await ask(async () => { const l = []; for (const p of ['http{s}?://a.b/c', 'http://a.b', 'http://a.b/?q', 'http://a.b?q', 'http://a.b#h', 'http://a.b/*?*', 'http://a.b/*\\?*', 'http://u:p@h.t/', 'http://u@h.t/', 'http://*:*@h.t/', 'http://a.b:80/', 'http://a.b:81/', 'http://[::1]/', 'http://[\\:\\:1]/', 'data:foobar', 'data\\:foobar', ':p://a.b', 'https://{a.}?b.c/d', 'https://(a|b).c/(d?)e', '*', '*://*', 'blob:x', 'http://a.b/c?d=e#f', '(http|https)://x.y']) { try { const q = new URLPattern(p); l.push([p, q.protocol, q.username, q.password, q.hostname, q.port, q.pathname, q.search, q.hash].join(' | ')) } catch (e) { l.push(p + ' ' + e.message) } } return l });
  await ask(async () => { const l = []; for (const [p, i] of [['/a/:x', '/a/é'], ['/a/:x', '/a/%C3%A9'], ['/a/é', '/a/%C3%A9'], ['/a/*', '/a/'], ['/a/*', '/a'], ['/a/:x+', '/a/b/c'], ['/a{/:x}*', '/a'], ['/a/(\\d+)', '/a/12'], ['/a/(\\d+)', '/a/1x'], ['/a/b', '/a/../a/b']]) { const r = new URLPattern({ pathname: p }).exec({ pathname: i }); l.push(r && r.pathname) } return l });
  return out;
})()
