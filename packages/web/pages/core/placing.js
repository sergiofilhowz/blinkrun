(async () => {
  // Where nodes may be put, whose they are then, and how they read as XML.
  const all = {};
  const add = (name, list) => list.forEach((it, i) => { all[name + i] = it; });

  // XML text of nodes.
  add("xml", await (async () => {
    const S = (n) => new XMLSerializer().serializeToString(n);
    const out = [];
    const X = "http://www.w3.org/1999/xlink", H = "http://www.w3.org/1999/xhtml", V = "http://www.w3.org/2000/svg";
    const parse = (t) => new DOMParser().parseFromString(t, "text/xml");
    const e = (ns, n) => document.implementation.createDocument(null, null).createElementNS(ns, n);
    const a = (el, ns, n, v) => { el.setAttributeNS(ns, n, v); return el; };
    out.push(S(a(e(V, "use"), X, "xlink:href", "#a")));
    out.push(S(a(e(V, "use"), X, "href", "#a")));
    out.push(S(a(e(null, "r"), "u:1", "p:a", "1")));
    out.push(S(a(a(e(null, "r"), "u:1", "p:a", "1"), "u:2", "p:b", "2")));
    out.push(S(a(a(e(null, "r"), "u:1", "a", "1"), "u:2", "b", "2")));
    out.push(S(a(e(null, "r"), "http://www.w3.org/XML/1998/namespace", "xml:lang", "pt")));
    out.push(S(a(e(null, "r"), "http://www.w3.org/2000/xmlns/", "xmlns:q", "u:3")));
    out.push(S(a(a(e(null, "r"), "http://www.w3.org/2000/xmlns/", "xmlns:q", "u:3"), "u:3", "a", "x")));
    out.push(S(a(e("u:9", "q:r"), "u:9", "q:a", "x")));
    out.push(S(e("u:9", "q:r")), S(e("u:9", "r")), S(e(H, "h:div")), S(e(H, "br")), S(e(H, "h:br")));
    out.push(S(parse('<r xmlns:x="u1"><x:a x:b="1"/><b xmlns="u2"><c xmlns=""/><x:d xmlns:x="u3" x:e="2"/></b></r>')));
    out.push(S(parse('<r xmlns="u1" xmlns:p="u1"><p:c/><d/></r>')));
    out.push(S(parse('<root xmlns:x="uri1"><table xmlns="uri1"></table></root>')));
    out.push(S(parse('<a>\n &lt;b&gt; &amp; "q" \t]]&gt;</a>')));
    const t = e(null, "r"); t.setAttribute("a", "<&\">'\n\t\r"); out.push(S(t));
    const d = document.createElement("div"); d.innerHTML = '<svg viewBox="0 0 1 1"><use xlink:href="#a"/><use xlink:href="#b" xml:lang="x"/></svg><math definitionurl="x"/>'; out.push(S(d));
    const f = parse("<r/>"); const r = f.documentElement; const c = r.appendChild(f.createElementNS("u", "p:c")); c.appendChild(f.createElementNS("u", "p:d")); c.appendChild(f.createElementNS("v", "p:e")); r.appendChild(f.createElementNS("u", "p:f")); out.push(S(f));
    out.push(S(parse('<?xml version="1.0"?><?pi a b?><!DOCTYPE r [<!ENTITY x "y">]><r><![CDATA[<x>]]><!--c--></r>')));
    out.push(S(document.implementation.createHTMLDocument("t")));
    out.push(S(document.implementation.createDocumentType("html", "p", "s")), S(document.implementation.createDocumentType("html", "", "s")), S(document.implementation.createDocumentType("html", "", "")));
    return out;
  })());

  // Which document a node is of.
  add("adopting", await (async () => {
    const out = [];
    const said = (n, f) => { try { out.push(n + ": " + f()); } catch (e) { out.push(n + ": " + e.name + ": " + e.message); } };
    const box = document.body.appendChild(document.createElement("div"));
    const mk = (mode = "open") => { const h = document.createElement("div"); const s = h.attachShadow({ mode }); s.innerHTML = "a<b>b</b>"; return s; };
    said("append shadow", () => { const s = mk(); box.appendChild(s); return box.innerHTML + "|" + s.childNodes.length + s.host.shadowRoot; });
    said("insertBefore shadow", () => { const s = mk(); box.insertBefore(s, box.firstChild); return box.innerHTML + "|" + s.childNodes.length; });
    said("append() shadow", () => { const s = mk(); box.append("t", s); return box.innerHTML + "|" + s.childNodes.length; });
    said("adopt shadow", () => document.adoptNode(mk()));
    said("import shadow", () => document.importNode(mk(), true));
    said("replace shadow", () => { box.textContent = ""; const s = mk(); box.replaceChildren(s); return box.innerHTML; });
    said("insertNode shadow", () => { const r = document.createRange(); r.selectNodeContents(box); r.insertNode(mk()); return box.innerHTML; });
    said("append self host", () => { const s = mk(); s.host.appendChild(s); return s.host.innerHTML; });
    said("document append shadow", () => { const d = document.implementation.createDocument(null, null); const h = document.createElement("div"); const s = h.attachShadow({ mode: "open" }); s.append(document.createElement("i")); d.appendChild(s); return d.documentElement.localName; });
    const doc = new Document();
    said("fragment", () => { const f = doc.createDocumentFragment(); f.append(new Text("hi"), doc.createElement("q")); const c = f.firstChild; box.appendChild(f); return [f.ownerDocument === doc, c.ownerDocument === document, f.childNodes.length]; });
    said("fragment adopt", () => { const f = doc.createDocumentFragment(); f.append(new Text("hi"), doc.createElement("q")); const c = f.firstChild; document.adoptNode(f); return [f.ownerDocument === document, c.ownerDocument === document, f.childNodes.length]; });
    said("attr", () => { const e = doc.createElement("q"); e.setAttribute("a", "b"); const a = e.getAttributeNode("a"); box.append(e); const free = doc.createAttribute("z"); const r = [a.ownerDocument === document, free.ownerDocument === doc]; e.setAttributeNode(free); r.push(free.ownerDocument === document); e.removeAttributeNode(a); r.push(a.ownerDocument === document); return r; });
    said("adopt attr", () => { const a = doc.createAttribute("z"); document.adoptNode(a); const r = [a.ownerDocument === document]; const e = document.createElement("i"); e.setAttributeNode(a); r.push(document.adoptNode(a) === a, a.ownerElement, e.attributes.length); return r; });
    const t = document.createElement("template"); t.innerHTML = "<i>x</i>";
    said("content", () => [t.content.ownerDocument === document, t.content.firstChild.ownerDocument === t.content.ownerDocument, t.content.ownerDocument.URL, t.content.ownerDocument.defaultView, t.content.ownerDocument.contentType, t.content.ownerDocument.compatMode, t.content.ownerDocument === document.createElement("template").content.ownerDocument, t.content.ownerDocument.childNodes.length, t.content.ownerDocument.readyState]);
    said("content adopt", () => { const c = t.content, d = c.ownerDocument, i = c.firstChild; box.append(c); return [i.ownerDocument === document, c.ownerDocument === d]; });
    said("content in", () => { const u = document.createElement("template"); const e = document.createElement("i"); u.content.append(e); return [e.ownerDocument === document, e.ownerDocument === u.content.ownerDocument]; });
    said("content nested", () => { const u = document.createElement("template"); u.innerHTML = "<template></template>"; const v = u.content.firstChild; return [v.content.ownerDocument === u.content.ownerDocument, v.ownerDocument === u.content.ownerDocument]; });
    return out;
  })());

  // What a document takes as children.
  add("documents", await (async () => {
    const out = [];
    const run = (n, f) => { let r; try { r = f(); } catch (e) { r = e.name + ": " + e.message; } out.push([n, String(r)]); };
    const mk = () => { const d = document.implementation.createHTMLDocument("t"); return d; };
    const kids = (d) => [...d.childNodes].map((n) => n.nodeName).join(" ");
    run("append root", () => { const d = mk(); d.appendChild(d.documentElement); return kids(d); });
    run("append doctype", () => { const d = mk(); d.appendChild(d.doctype); return kids(d); });
    run("insertBefore doctype itself", () => { const d = mk(); d.insertBefore(d.doctype, d.doctype); return kids(d); });
    run("insertBefore root itself", () => { const d = mk(); d.insertBefore(d.documentElement, d.documentElement); return kids(d); });
    run("insertBefore root doctype", () => { const d = mk(); d.insertBefore(d.documentElement, d.doctype); return kids(d); });
    run("replace root with root", () => { const d = mk(); d.replaceChild(d.documentElement, d.documentElement); return kids(d); });
    run("replace doctype with doctype", () => { const d = mk(); d.replaceChild(d.doctype, d.doctype); return kids(d); });
    run("replace doctype with root", () => { const d = mk(); d.replaceChild(d.documentElement, d.doctype); return kids(d); });
    run("replace root with doctype", () => { const d = mk(); d.replaceChild(d.doctype, d.documentElement); return kids(d); });
    run("replace root with element", () => { const d = mk(); d.replaceChild(d.createElement("a"), d.documentElement); return kids(d); });
    run("replace doctype with element", () => { const d = mk(); d.replaceChild(d.createElement("a"), d.doctype); return kids(d); });
    run("comment then doctype", () => { const d = mk(); d.documentElement.remove(); d.append(d.createElement("a")); d.appendChild(document.implementation.createDocumentType("x", "", "")); return kids(d); });
    run("root, then doctype", () => { const d = mk(); d.doctype.remove(); d.appendChild(document.implementation.createDocumentType("x", "", "")); return kids(d); });
    run("root, doctype before", () => { const d = mk(); d.doctype.remove(); d.insertBefore(document.implementation.createDocumentType("x", "", ""), d.documentElement); return kids(d); });
    run("element before doctype", () => { const d = mk(); d.documentElement.remove(); d.insertBefore(d.createElement("a"), d.doctype); return kids(d); });
    run("fragment two", () => { const d = mk(); d.documentElement.remove(); const f = d.createDocumentFragment(); f.append(d.createElement("a"), d.createElement("b")); d.append(f); return kids(d); });
    run("fragment text", () => { const d = mk(); d.documentElement.remove(); const f = d.createDocumentFragment(); f.append("t"); d.append(f); return kids(d); });
    run("append text", () => { const d = mk(); d.append("t"); return kids(d); });
    run("prepend", () => { const d = mk(); d.prepend(d.createComment("c")); return kids(d); });
    run("replaceChildren", () => { const d = mk(); d.replaceChildren(d.createElement("a")); return kids(d); });
    run("replaceChildren own", () => { const d = mk(); d.replaceChildren(d.documentElement); return kids(d); });
    run("replaceChildren two", () => { const d = mk(); d.replaceChildren(d.createElement("a"), d.createElement("b")); return kids(d); });
    run("replaceWith", () => { const d = mk(); d.documentElement.replaceWith(d.createElement("a")); return kids(d); });
    run("replaceWith two", () => { const d = mk(); d.documentElement.replaceWith(d.createElement("a"), d.createElement("b")); return kids(d); });
    run("before", () => { const d = mk(); d.documentElement.before(d.createComment("a")); return kids(d); });
    run("after el", () => { const d = mk(); d.documentElement.after(d.createElement("a")); return kids(d); });
    run("adjacent", () => { const d = mk(); d.documentElement.insertAdjacentElement("afterend", d.createElement("a")); return kids(d); });
    run("adjacentHTML", () => { const d = mk(); d.documentElement.insertAdjacentHTML("afterend", "<a>"); return kids(d); });
    return out;
  })());

  // Range.surroundContents.
  add("surrounding", await (async () => {
    const out = [];
    const run = (n, f) => { const box = document.body.appendChild(document.createElement("div")); box.innerHTML = "<p>one</p><p>two<b>x</b></p>"; let r; const range = document.createRange(); try { r = f(range, box); } catch (e) { r = e.name + ": " + e.message; } out.push([n, String(r), box.innerHTML, range.startContainer.nodeName, range.startOffset, range.endContainer.nodeName, range.endOffset]); box.remove(); };
    const T = (s) => document.createTextNode(s);
    run("text collapsed", (r, b) => { const t = b.firstChild.firstChild; r.setStart(t, 0); r.setEnd(t, 0); const n = T("abc"); try { r.surroundContents(n); } finally { out.push([n.data, n.parentNode && n.parentNode.nodeName]); } });
    run("text part", (r, b) => { const t = b.firstChild.firstChild; r.setStart(t, 1); r.setEnd(t, 2); r.surroundContents(T("abc")); });
    run("text of the tree", (r, b) => { const t = b.firstChild.firstChild; r.setStart(t, 0); r.setEnd(t, 1); r.surroundContents(b.lastChild.firstChild); });
    run("comment", (r, b) => { r.selectNodeContents(b.firstChild); r.surroundContents(document.createComment("c")); });
    run("comment in text", (r, b) => { const t = b.firstChild.firstChild; r.setStart(t, 1); r.setEnd(t, 2); r.surroundContents(document.createComment("c")); });
    run("element", (r, b) => { const t = b.firstChild.firstChild; r.setStart(t, 1); r.setEnd(t, 2); const e = document.createElement("i"); e.innerHTML = "old<u></u>"; r.surroundContents(e); });
    run("partly", (r, b) => { r.setStart(b.firstChild.firstChild, 1); r.setEnd(b.lastChild.firstChild, 2); r.surroundContents(document.createElement("i")); });
    run("document", (r, b) => { r.selectNodeContents(b); r.surroundContents(document); });
    run("in comment", (r, b) => { const c = b.appendChild(document.createComment("hello")); r.setStart(c, 1); r.setEnd(c, 2); r.surroundContents(document.createElement("i")); });
    run("in comment, text", (r, b) => { const c = b.appendChild(document.createComment("hello")); r.setStart(c, 1); r.setEnd(c, 2); r.surroundContents(T("x")); });
    run("ancestor", (r, b) => { r.selectNodeContents(b.firstChild); r.surroundContents(b); });
    run("shadow", (r, b) => { r.selectNodeContents(b.firstChild); r.surroundContents(b.attachShadow({ mode: "open" })); });
    return out;
  })());

  // Range.insertNode.
  add("inserting", await (async () => {
    const out = [];
    const run = (n, f) => { const box = document.body.appendChild(document.createElement("div")); box.innerHTML = "<p>one</p><!--c-->"; let r; const range = document.createRange(); try { r = f(range, box); } catch (e) { r = e.name + ": " + e.message; } out.push([n, String(r), box.innerHTML, range.startContainer.nodeName, range.startOffset, range.endContainer.nodeName, range.endOffset]); box.remove(); };
    const T = (s) => document.createTextNode(s);
    run("itself", (r, b) => { r.selectNodeContents(b); r.insertNode(b); });
    run("itself text", (r, b) => { r.selectNodeContents(b.firstChild.firstChild); r.insertNode(b.firstChild.firstChild); });
    run("in comment", (r, b) => { r.selectNodeContents(b.lastChild); r.insertNode(T("x")); });
    run("in comment itself", (r, b) => { r.selectNodeContents(b.lastChild); r.insertNode(b.lastChild); });
    run("loose text", (r, b) => { r.selectNodeContents(T("abc")); r.insertNode(T("x")); });
    run("loose comment", (r, b) => { r.selectNodeContents(document.createComment("abc")); r.insertNode(T("x")); });
    run("ancestor", (r, b) => { r.selectNodeContents(b.firstChild); r.insertNode(b); });
    run("document", (r, b) => { r.selectNodeContents(b.firstChild); r.insertNode(document); });
    run("doctype", (r, b) => { r.selectNodeContents(b.firstChild); r.insertNode(document.implementation.createDocumentType("a", "", "")); });
    run("attr", (r, b) => { r.selectNodeContents(b.firstChild); r.insertNode(document.createAttribute("a")); });
    run("into document", (r, b) => { r.setStart(document, 0); r.insertNode(T("x")); });
    run("into document 2", (r, b) => { r.setStart(document, 0); r.insertNode(document.doctype || document.implementation.createDocumentType("html", "", "")); return document.doctype; });
    run("text in its tree", (r, b) => { b.firstChild.append("two"); r.setStart(b.firstChild.firstChild, 1); r.insertNode(b.firstChild.lastChild); });
    run("next to itself", (r, b) => { r.setStart(b, 0); r.setEnd(b, 1); r.insertNode(b.firstChild); });
    run("text then failing", (r, b) => { r.setStart(b.firstChild.firstChild, 1); try { r.insertNode(b); } finally { out.push(b.firstChild.childNodes.length); } });
    return out;
  })());

  // The XML declaration.
  add("declared", await (async () => {
    const out = [];
    const P = (t) => new DOMParser().parseFromString(t, "application/xml");
    const S = (n) => new XMLSerializer().serializeToString(n);
    const said = (f) => { try { return f(); } catch (e) { return e.name + ": " + e.message; } };
    for (const t of ["<r/>", '<?xml version="1.0"?><r/>', '<?xml version="1.0" encoding="utf-8"?><r/>', "<?xml version='1.0' encoding='ISO-8859-1' standalone='yes'?>\n<r/>", '<?xml version="1.0" standalone="no" ?><r/>', '<?xml version="1.1"?><r/>', '<?xml version="2.0"?><r/>', '<?xml encoding="utf-8"?><r/>', '<?xml?><r/>']) {
      const dd = P(t);
      out.push([t, dd.xmlVersion, dd.xmlEncoding, dd.xmlStandalone, S(dd).slice(0, 120)]);
    }
    out.push([document.xmlVersion, document.xmlEncoding, document.xmlStandalone]);
    out.push(said(() => document.xmlVersion = "1.0"), said(() => document.xmlStandalone = true));
    const dd = P("<r/>");
    out.push(said(() => dd.xmlVersion = "1.1"), said(() => dd.xmlVersion = "3"), said(() => dd.xmlVersion = null), dd.xmlVersion, said(() => dd.xmlStandalone = true), dd.xmlStandalone, S(dd));
    const e = P('<?xml version="1.0"?><r/>'); e.xmlStandalone = true; out.push(S(e));
    const n = document.implementation.createDocument(null, "r"); out.push([n.xmlVersion, n.xmlEncoding, n.xmlStandalone, S(n)]);
    const c = e.cloneNode(true); out.push([c.xmlVersion, c.xmlStandalone, S(c)]);
    return out;
  })());

  // What is wrong with one.
  add("misdeclared", await (async () => {
    const P = (t) => new DOMParser().parseFromString(t, "application/xml");
    return ['<?xml version="2.0"?><r/>', '<?xml encoding="utf-8"?><r/>', '<?xml?><r/>', '<?xml version="1.0" standalone="x"?><r/>', '<?xml version="1.0" encoding=""?><r/>', '<?xml version="1.0" foo="x"?><r/>', '<?xml version=1.0?><r/>', ' <?xml version="1.0"?><r/>', '<r><?xml version="1.0"?></r>', '<?xml version="1.0"'].map((t) => { const d = P(t); return [t, d.querySelector("parsererror div")?.textContent, d.documentElement.localName]; });
  })());

  // `getHTML` with shadow roots that are named.
  add("gethtml", await (async () => {
    const said = (f) => { try { return f(); } catch (e) { return e.name + ": " + e.message; } };
    const w = document.createElement("div"), out = [];
    const a = document.createElement("div"), b = document.createElement("div");
    w.append(a, b);
    const ra = a.attachShadow({ mode: "open" }), rb = b.attachShadow({ mode: "closed", serializable: true, delegatesFocus: true, clonable: true });
    ra.innerHTML = "<b>1</b>"; rb.innerHTML = "<i>2</i>"; b.append("light");
    const inner = document.createElement("p"); ra.append(inner); const ri = inner.attachShadow({ mode: "open" }); ri.append("deep");
    out.push(w.getHTML(), w.getHTML({}), w.getHTML({ serializableShadowRoots: true }), w.getHTML({ shadowRoots: [ra] }), w.getHTML({ shadowRoots: [ra, ri, rb] }), w.getHTML({ shadowRoots: [ri] }), w.getHTML({ shadowRoots: new Set([rb]) }));
    out.push(ra.getHTML({ shadowRoots: [ri] }), a.getHTML({ shadowRoots: [ra] }), ra.getHTML({ shadowRoots: [ra] }));
    out.push(said(() => w.getHTML({ shadowRoots: [a] })), said(() => w.getHTML({ shadowRoots: 5 })), said(() => w.getHTML({ shadowRoots: {} })), said(() => w.getHTML({ shadowRoots: null })), said(() => w.getHTML({ shadowRoots: undefined })), said(() => w.getHTML(5)));
    return out;
  })());

  // The function of an attribute does not see its own name.
  add("attribute handler", await (async () => {
    const d = document.createElement("div"); document.body.append(d);
    d.innerHTML = `<form id=f><button id=b onclick="window.seen = [typeof onclick, onclick === b.onclick, this === b, typeof id, String(typeof getElementById), event.type]">x</button></form><p id=q onclick="onclick = null; window.after = q.onclick"></p>`;
    b.click(); q.click();
    return [seen, String(b.onclick), b.onclick.name, b.onclick.length, window.after === null, q.onclick === null];
  })());

  return all;
})()
