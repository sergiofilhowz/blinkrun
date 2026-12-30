// What frames of one origin see of each other: every object of another realm is itself, whoever holds it.
(async () => {
  const out = {}, wait = f => new Promise(k => f.onload = k), note = async (n, f) => { try { out[n] = JSON.parse(JSON.stringify(await f())) } catch (e) { out[n] = `${e.name}: ${e.message} ${e instanceof Error}` } }
  document.title = 't'
  const f = document.createElement('iframe'); document.body.append(f)
  const w = f.contentWindow, d = f.contentDocument
  await note('at once', () => [String(d), d === f.contentDocument, d.defaultView === w, d instanceof Document, d instanceof w.Document, d.body.outerHTML + d.readyState + d.URL + d.compatMode])
  await note('nodes', () => { d.body.innerHTML = '<p id=x class=k>one</p><i>two</i>'; const e = d.createElement('b'); e.textContent = 'made'; d.body.append(e); return [d.querySelector('#x').textContent, d.body.children.length, d.body.innerHTML, d.body.lastChild === e] })
  await note('globals', () => { w.foo = 5; w.eval('bar = foo + 1; function twice(a) { return a * 2 } var o = { a: [1, 2, 3], f() { return this.a.length } }'); return [w.foo, w.bar, w.twice(4), w.o.f(), w.o.a.length, w.o, typeof w.twice, w.o.a.map(x => x + 1), 'foo' in w, delete w.foo, 'foo' in w, Object.keys(w.o)] })
  await note('arrays', () => [Array.isArray(w.o.a), w.o.a instanceof Array, w.o.a instanceof w.Array, [...w.o.a].length, [].concat(w.o.a).length])
  await note('classes', () => { const D = new w.Date(5), E = new w.Error('x'); w.eval('window.A = class A { constructor(x) { this.x = x } get y() { return this.x * 2 } static s = 3 }'); class B extends w.A { z() { return this.y + 1 } } const b = new B(2); return [D.getTime(), D instanceof w.Date, E.message, String(E), new w.Map([[1, 2]]).get(1), b.x, b.y, b.z(), b instanceof B, b instanceof w.A, w.A.s] })
  await note('thrown', () => { try { w.eval('throw new TypeError("there")') } catch (e) { return [e.message, e instanceof TypeError, e instanceof w.TypeError] } })
  await note('back and forth', () => { w.eval('function call(g, ...a) { return g(...a) }'); const seen = []; const r = w.call((a, b) => { seen.push(a === d, b === w.o); return b }, d, w.o); return [...seen, r === w.o] })
  await note('windows', () => [w.parent === window, w.eval('parent.document.title'), w.top === window, w.frameElement === f, w.eval('frameElement.tagName'), window.frameElement, w.length, length, window[0] === w, frames[0] === w, String(w)])
  await note('symbols', () => { const s = Symbol('q'); w.o[s] = 1; return [w.o[s], Object.getOwnPropertySymbols(w.o)[0] === s, w.Symbol.iterator === Symbol.iterator, w.Symbol.for('z') === Symbol.for('z')] })
  await note('events', () => { let n = []; d.addEventListener('click', e => n.push(e.type, e.target.id, e.target.ownerDocument === d, e.view === w, e.isTrusted)); d.getElementById('x').click(); d.body.onclick = e => { d.title = e.type }; d.body.click(); return [n, d.title] })
  await note('style', () => { const s = d.createElement('style'); s.textContent = '#x { color: rgb(1, 2, 3); width: 50px }'; d.head.append(s); const x = d.getElementById('x'); return [w.getComputedStyle(x).color, x.offsetWidth, x.getBoundingClientRect(), w.innerWidth, w.innerHeight, d.documentElement.clientWidth] })
  await note('size', () => { f.style.width = '123px'; return [w.innerWidth, d.documentElement.clientWidth] })
  await note('jobs', async () => { const l = []; const a = w.Promise.resolve(3).then(v => l.push(v)); await a; await new w.Promise(k => w.setTimeout(function () { l.push(this === w); k() }, 1)); w.eval('async function later(v) { await null; return v + 1 }'); return [...l, await w.later(4)] })
  await note('natives', () => { const kind = Object.getOwnPropertyDescriptor(Node.prototype, 'nodeType').get; Element.prototype.setAttribute.call(d.body, 'id', 'bb'); const l = d.querySelectorAll('*'); return [kind.call(d), d.body.id, Node.prototype.contains.call(d, d.body), Array.prototype.slice.call(l).length, Array.from(l, e => e.localName), l instanceof w.NodeList] })
  await note('functions', () => { const g = w.eval('(function named(a, b) { return this })'); return [g.name, g.length, g.call(undefined) === w, String(g), 'aXb'.replace(w.eval('/x/i'), '-'), [...w.eval('new Map([["a", 1]])')]] })
  f.srcdoc = '<title>two</title><script>onmessage = e => parent.postMessage({ got: e.data, same: e.source === parent, origin: e.origin }, "*")</script>'; await wait(f)
  await note('another document', () => [f.contentWindow === w, f.contentDocument === d, w.document.title, typeof w.twice])
  await note('messages', () => new Promise(k => { onmessage = e => k([e.data, e.source === w, e.origin, e.isTrusted]); w.postMessage({ a: [1] }, '*') }))
  await note('frames in frames', () => { const g = w.document.createElement('iframe'); w.document.body.append(g); const x = g.contentWindow; return [x.parent === w, x.top === window, x.parent.parent === window, w[0] === x, x.frameElement === g, x.eval('top.document.title')] })
  f.remove()
  await note('gone', () => [f.contentWindow, f.contentDocument, w.closed, w.document.title, w.parent, w.length, length])
    const c = document.createElement('iframe'); c.sandbox = 'allow-scripts'; document.body.append(c)
  await note('closed windows', () => { const say = g => { try { return String(g()) } catch (e) { return `${e.name}: ${e.message}` } }; const z = c.contentWindow; return [c.contentDocument, say(() => z.document), say(() => z.foo), say(() => { z.foo = 1 }), say(() => 'foo' in z), say(() => delete z.foo), say(() => Object.keys(z)), say(() => Object.getOwnPropertyNames(z)), say(() => z.parent === window), say(() => z.length), say(() => z.closed), say(() => z.then), say(() => Object.getPrototypeOf(z)), say(() => z[Symbol.toStringTag]), say(() => z), say(() => z.location.href), say(() => typeof z.postMessage)] })
  return out
})()
