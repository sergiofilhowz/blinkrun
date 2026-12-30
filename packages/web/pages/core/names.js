// What may be a name, and what is said of what may not.
(() => {
  const out = {}, X = 'http://e.com/', make = document.implementation, p = () => document.createElement('p')
  const say = f => { try { const n = f(); return typeof n === 'string' ? n : [n.prefix, n.localName, n.nodeName, n.namespaceURI].join() } catch (e) { return e.name + ': ' + e.message } }
  const set = (space, name) => { const at = p(); at.setAttributeNS(space, name, '1'); return at.attributes[0] }
  for (const name of ['a:b', '0:a', 'a:0', 'n:`', 'a: b', 'a/b', 'a b:c', 'a=b:c', 'a:b=c', ':a', 'a:', 'a::b', '', '0', '_;', 'a;', 'é:é;', 'xml:a', 'xmlns', '-:a', 'a:-'])
    for (const space of [X, null]) out[name + ' ' + space] = [() => document.createElementNS(space, name), () => make.createDocument(space, name, null).documentElement ?? '', () => document.createAttributeNS(space, name), () => set(space, name)].map(say)
  for (const name of ['a', '0', 'a b', 'a>b', '', 'a:b', ':']) out['doctype ' + name] = say(() => make.createDocumentType(name, '', '').name)
  for (const name of ['a', '0', 'a b', '', '÷A', 'A÷', '·A', 'A·', 'ª', 'xml', 'é', '日本', '\u0300a', 'a\u0300', '←', ';', '\ufffe']) out['target ' + name] = say(() => document.createProcessingInstruction(name, 'x').target)
  out.plain = [() => document.createAttribute('a b'), () => p().setAttribute('a b', ''), () => p().toggleAttribute(''), () => document.createElement('a b'), () => document.createElement(':a:b')].map(f => say(() => f() ?? ''))
  const one = p(); one.setAttributeNS(X, 'C:d', 1)
  out.capitals = [one.getAttribute('C:d'), one.getAttribute('c:d'), one.hasAttribute('C:d'), one.attributes['C:d']?.name, Object.getOwnPropertyNames(one.attributes)]
  one.setAttribute('C:d', 2); out.capitals.push(one.outerHTML); one.toggleAttribute('C:d'); out.capitals.push(one.outerHTML); one.removeAttribute('C:d'); out.capitals.push(one.outerHTML)
  const attr = document.createAttribute('Foo'); attr.value = 'v'; out.attr = [attr.nodeValue, attr.textContent]; attr.nodeValue = 'w'; out.attr.push(attr.value); attr.nodeValue = null; out.attr.push(attr.value)
  document.body.innerHTML = '<i id=2147483645></i><i id=4294967294></i><i id=4294967295></i><i id=1000></i>'
  out.places = ['2147483645', '4294967294', '4294967295', '1000', '2'].map(k => [document.body.children[k]?.id, k in document.body.children])
  out.order = [Attr, NodeList, HTMLCollection, FormData, Animation, AbortSignal, CharacterData].map(c => Object.getOwnPropertyNames(c.prototype).join())
  return out
})()
