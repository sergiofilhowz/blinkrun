(async () => {
  // A parser makes documents of the window it is of, whoever's method is called on it.
  const frame = document.body.appendChild(document.createElement('iframe'));
  await new Promise((done) => { frame.onload = done; frame.srcdoc = '<p>in'; });
  const there = frame.contentWindow;
  const of = (d) => `${d.URL === document.URL ? 'page' : d.URL} ${d.baseURI === document.baseURI ? 'page' : d.baseURI} ${d instanceof Document} ${d instanceof there.Document} ${d.contentType} ${d.defaultView}`;
  const out = {};
  for (const kind of ['text/html', 'text/xml']) {
    const ours = DOMParser.prototype.parseFromString, theirs = there.DOMParser.prototype.parseFromString;
    out[`${kind} ours`] = of(new DOMParser().parseFromString('<a/>', kind));
    out[`${kind} theirs`] = of(new there.DOMParser().parseFromString('<a/>', kind));
    out[`${kind} our parser, their method`] = of(theirs.call(new DOMParser(), '<a/>', kind));
    out[`${kind} their parser, our method`] = of(ours.call(new there.DOMParser(), '<a/>', kind));
  }
  out.written = of(there.document.implementation.createHTMLDocument('x'));
  out.serializer = new there.XMLSerializer().serializeToString(document.createElement('b'));
  out.serializer_far = XMLSerializer.prototype.serializeToString.call(new there.XMLSerializer(), document.createElement('b'));
  for (const [name, call] of Object.entries({
    stranger: () => DOMParser.prototype.parseFromString.call({}, '', 'text/html'),
    kind: () => DOMParser.prototype.parseFromString.call(new there.DOMParser(), '', 'text/plain'),
    kind_theirs: () => new there.DOMParser().parseFromString('', 'text/plain'),
  })) {
    try { out[name] = String(call()); } catch (e) { out[name] = `${e.name} ${e instanceof TypeError} ${e instanceof there.TypeError} ${e.message}`; }
  }
  frame.remove();
  return out;
})()
