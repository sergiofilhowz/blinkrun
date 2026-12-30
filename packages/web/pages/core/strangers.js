(async () => {
  // Members that are given things of another frame's realm.
  const out = {};
  const frame = document.body.appendChild(document.createElement("iframe"));
  frame.style.cssText = "width:300px;height:200px";
  const there = frame.contentDocument, far = frame.contentWindow;
  there.body.innerHTML = "<p id=p>one <b>two</b></p><input id=i><form id=f><input name=n value=v></form><canvas width=2 height=2></canvas><img>";
  const p = there.getElementById("p"), b = there.querySelector("b"), input = there.getElementById("i");
  const run = async (n, f) => { let r; try { r = await f(); } catch (e) { r = e.name + ": " + e.message; } out[n] = String(r); };
  await run("view", () => { const e = new MouseEvent("click", { view: far }); return [e.view === far]; });
  await run("view goes along", () => { const e = new MouseEvent("click", { view: far }); let seen; p.addEventListener("click", (e) => { seen = [e.view === far, e.view === window, e instanceof MouseEvent]; }, { once: true }); p.dispatchEvent(e); return [...seen, e.view === far]; });
  await run("unobserve", async () => { let n = 0; const o = new ResizeObserver(() => n++); o.observe(p); o.unobserve(p); await new Promise((r) => setTimeout(r, 60)); return n; });
  await run("take records", () => { const o = new MutationObserver(() => {}); o.observe(p, { attributes: true }); p.lang = "x"; const l = o.takeRecords(); o.disconnect(); p.lang = "y"; return [Array.isArray(l), l.length, l[0].attributeName, l[0].target === p, o.takeRecords().length]; });
  await run("ui view", () => new UIEvent("x", { view: far }).view === far);
  await run("mutation observer", async () => { const seen = []; const o = new MutationObserver((l) => l.forEach((r) => seen.push(r.type, r.target === p, r.addedNodes.length))); o.observe(p, { childList: true, attributes: true }); p.title = "x"; p.append("t"); await 0; await new Promise((r) => setTimeout(r, 0)); o.disconnect(); return seen; });
  await run("resize observer", async () => new Promise((r) => { const o = new ResizeObserver((l) => { o.disconnect(); r([l.length, l[0].target === p, l[0].contentRect.width]); }); o.observe(p); setTimeout(() => r("never"), 500); }));
  await run("intersection observer", async () => new Promise((r) => { const o = new IntersectionObserver((l) => { o.disconnect(); r([l.length, l[0].target === p, l[0].isIntersecting]); }); o.observe(p); setTimeout(() => r("never"), 500); }));
  await run("far selection", () => { const s = far.getSelection(); s.selectAllChildren(p); return [String(s), s.anchorNode === p, s.rangeCount]; });
  await run("draw image", () => { const c = document.createElement("canvas").getContext("2d"); c.drawImage(there.querySelector("canvas"), 0, 0); return "drawn"; });
  await run("contains", () => [document.contains(p), document.body.contains(p), p.contains(b)]);
  await run("compare", () => [p.compareDocumentPosition(b), (document.body.compareDocumentPosition(p) & 1), document.body.compareDocumentPosition(p) & 0x20]);
  await run("same", () => [p.isSameNode(p), document.body.isSameNode(p)]);
  await run("instanceof", () => [p instanceof HTMLElement, p instanceof far.HTMLElement, p instanceof Object, there instanceof Document, far instanceof Window, far.document === there]);
  await run("tostring", () => [Object.prototype.toString.call(p), Object.prototype.toString.call(far), String(p), p.constructor.name, p.nodeType]);
  await run("style", () => [getComputedStyle(p).display, getComputedStyle(b, "::before").content, far.getComputedStyle(document.body).display]);
  await run("abort signal", () => { const a = new AbortController(); let n = 0; p.addEventListener("x", () => n++, { signal: a.signal }); p.dispatchEvent(new Event("x")); a.abort(); p.dispatchEvent(new Event("x")); return n; });
  await run("abort any", () => { const a = new far.AbortController(); const s = AbortSignal.any([a.signal]); a.abort("why"); return [s.aborted, s.reason]; });
  await run("data transfer", () => { const d = new DataTransfer(); d.setData("text/plain", "x"); const e = new DragEvent("drop", { dataTransfer: d }); let got; p.addEventListener("drop", (e) => { got = [e.dataTransfer.getData("text/plain"), e.dataTransfer === d]; }); p.dispatchEvent(e); return got; });
  await run("slot", () => { const h = there.createElement("div"); const s = h.attachShadow({ mode: "open", slotAssignment: "manual" }); s.innerHTML = "<slot>"; const c = there.createElement("i"); h.append(c); s.firstChild.assign(c); return s.firstChild.assignedNodes()[0] === c; });
  await run("structured", () => { const m = far.eval("new Map([[1, {a: new Date(5)}]])"); const c = structuredClone(m); return [c instanceof Map, c.size, c.get(1).a.getTime(), c.get(1).a instanceof Date]; });
  await run("blob", async () => { const f = far.eval("new Blob(['hey'], {type: 'a/b'})"); const g = new Blob([f, "you"]); return [g.size, await g.text(), new Response(f).headers.get("content-type")]; });
  await run("typed", () => { const a = far.eval("new Uint8Array([1,2,3])"); return [new Uint8Array(a).join(), new TextDecoder().decode(a).length, Array.isArray(far.eval("[1]")), a instanceof Uint8Array]; });
  await run("promise", async () => { const q = far.eval("Promise.resolve(7)"); return [await q, q instanceof Promise, await Promise.all([q, q])]; });
  await run("json", () => JSON.stringify(far.eval("({a:[1,{b:2}],c:new Date(0)})")));
  await run("spread", () => { const o = far.eval("({a:1,b:[2]})"); return [Object.keys({ ...o }).join(), [...o.b].join(), Object.entries(o).join("|")]; });
  frame.remove();
  return out;
})()
