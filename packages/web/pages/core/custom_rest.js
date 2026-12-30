// Corners of custom elements: templates and documents without a window, ranges, classes that want no shadow tree, what a frame does to an
// element that comes to it.
(() => {
  const out = {};
  const t = (key, run) => { try { out[key] = run(); } catch (e) { out[key] = `${e.name}: ${e.message}`; } };
  const show = (v) => { const s = String(v); return s; };
  const errors = [];
  addEventListener("error", (e) => { errors.push(e.message); e.preventDefault(); });
  const caught = () => errors.splice(0).join(" / ");

  class A extends HTMLElement {
    static observedAttributes = ["title"];
    static log = [];
    static told() { return A.log.splice(0).join(" "); }
    constructor() { super(); A.log.push(`new:${this.id}`); }
    note(what) { A.log.push(`${what}:${this.id}:${this.isConnected}`); }
    connectedCallback() { this.note("in"); }
    disconnectedCallback() { this.note("out"); }
    adoptedCallback(from, to) { this.note(`adopted(${from === document},${to === this.ownerDocument})`); }
    attributeChangedCallback(name, before, after) { this.note(`${name}=${before},${after}`); }
    hello() { return `hello ${this.id}`; }
  }
  customElements.define("a-a", A);
  class P extends HTMLParagraphElement { connectedCallback() { A.log.push("p in"); } }
  customElements.define("p-p", P, { extends: "p" });

  t("xml namespace", () => {
    const d = document.implementation.createDocument("http://www.w3.org/1999/xhtml", "html", null);
    d.documentElement.innerHTML = "<a-a><b/></a-a>";
    const it = d.documentElement.firstChild;
    const e = d.createElementNS("http://www.w3.org/1999/xhtml", "div"); e.innerHTML = "<i/>";
    const none = document.implementation.createDocument("", "r", null); none.documentElement.innerHTML = "<i/>";
    const own = document.implementation.createDocument("urn:x", "q:r", null); own.documentElement.innerHTML = "<i/>";
    return [it.namespaceURI, it instanceof A, it.firstChild.namespaceURI, e.firstChild.namespaceURI, none.documentElement.firstChild.namespaceURI, own.documentElement.firstChild.namespaceURI, A.told()];
  });
  t("template", () => {
    const k = document.createElement("template"); k.innerHTML = "<a-a id=t></a-a>";
    customElements.upgrade(k.content); const it = k.content.firstChild;
    const before = it instanceof A; document.body.append(it);
    return [before, it instanceof A, A.told()];
  });
  t("other document", () => {
    const d = document.implementation.createHTMLDocument(""); const it = document.createElement("a-a"); it.id = "o";
    d.body.append(it); d.body.innerHTML += "<a-a id=n></a-a>";
    return [A.told(), d.body.lastChild instanceof A, d.body.firstChild instanceof A];
  });
  t("ranges", () => {
    const box = document.createElement("div"); document.body.append(box);
    const fill = () => { box.innerHTML = "<a-a id=r><a-a id=r0><a-a id=r00><a-a id=r000></a-a><i class=s></i></a-a></a-a><a-a id=r1></a-a><i class=e></i></a-a>"; A.told(); const r = new Range(); r.setStart(box.querySelector(".s"), 0); r.setEnd(box.querySelector(".e"), 0); return r; };
    const seen = [];
    fill().cloneContents(); seen.push(A.told()); fill().extractContents(); seen.push(A.told()); fill().deleteContents(); seen.push(A.told()); box.remove(); A.told();
    return seen;
  });
  t("no shadow", () => {
    const it = document.createElement("no-shadow"); it.attachShadow({ mode: "open" });
    class N extends HTMLElement { static disabledFeatures = ["shadow"]; constructor() { super(); A.log.push("ran"); } }
    customElements.define("no-shadow", N); customElements.upgrade(it);
    return [it instanceof N, caught(), A.told(), it.matches(":defined")];
  });
  t("itself", () => {
    customElements.define("it-self", HTMLElement); return new HTMLElement();
  });
  t("itself, made", () => { const it = document.createElement("it-self"); return [it.constructor.name, caught()]; });
  t("not an object", () => {
    let given = {};
    const C = new Proxy(function () { return Reflect.construct(HTMLElement, [], new.target); }, { get: (of, name) => (name === "prototype" ? given : of[name]) });
    customElements.define("not-object", C); given = 5;
    return Object.getPrototypeOf(new C()) === HTMLElement.prototype;
  });

  const frame = document.createElement("iframe"); document.body.append(frame);
  const w = frame.contentWindow, d = frame.contentDocument;
  t("into a frame", () => {
    const it = document.createElement("a-a"); it.id = "f"; document.body.append(it); A.told();
    d.body.append(it); const seen = [A.told()];
    seen.push(it instanceof A, it instanceof w.HTMLElement, it.ownerDocument === d, it.hello(), it.matches(":defined"), Object.getPrototypeOf(it) === A.prototype);
    it.title = "x"; seen.push(A.told()); it.remove(); seen.push(A.told()); d.body.append(it); seen.push(A.told());
    document.body.append(it); seen.push(A.told(), it instanceof A, it.hello(), it.ownerDocument === document); it.title = "y"; seen.push(A.told()); it.remove(); seen.push(A.told());
    return seen;
  });
  t("into a frame, within", () => {
    const box = document.createElement("div"); box.innerHTML = "<a-a id=u></a-a><p is=p-p></p>"; document.body.append(box); const seen = [A.told()];
    d.body.append(box); seen.push(A.told()); const root = d.createElement("div"); d.body.append(root); root.attachShadow({ mode: "open" }).append(box); seen.push(A.told()); box.remove(); seen.push(A.told());
    d.adoptNode(document.createElement("a-a")); seen.push(A.told());
    return seen;
  });
  t("its registry", () => {
    class B extends w.HTMLElement { connectedCallback() { A.log.push(`b in ${this instanceof B}`); } }
    w.customElements.define("a-a", B);
    const it = document.createElement("a-a"); it.id = "z"; d.body.append(it); const seen = [A.told(), w.customElements.get("a-a") === B, it instanceof A];
    d.body.insertAdjacentHTML("beforeend", "<a-a></a-a>"); seen.push(A.told(), d.body.lastChild instanceof B, w.customElements.getName(A));
    const made = d.createElement("a-a"); document.body.append(made); seen.push(A.told(), made instanceof B, document.createElement("a-a") instanceof A, customElements.getName(B)); A.told();
    return seen;
  });
  t("imported", () => {
    class Q extends w.HTMLParagraphElement {}
    w.customElements.define("p-p", Q, { extends: "p" });
    const it = d.importNode(document.createElement("p", { is: "p-p" }));
    return [it instanceof Q, it.outerHTML];
  });
  t("moved while made", () => {
    let how;
    class M extends HTMLElement { constructor() { super(); how(this); } }
    customElements.define("m-m", M);
    const seen = [];
    for (const one of [(it) => d.adoptNode(it), (it) => d.body.append(it), (it) => { d.adoptNode(it); document.adoptNode(it); }]) {
      how = one; const made = document.createElement("m-m"); seen.push(made instanceof M, made.constructor.name, caught());
    }
    return seen;
  });
  t("errors in their realms", () => {
    const seen = []; w.onerror = (m) => { seen.push(`frame ${m}`); return true; };
    class E extends HTMLElement {}
    E.prototype.connectedCallback = new w.Function("throw new Error('there')");
    customElements.define("e-e", E); document.body.append(document.createElement("e-e"));
    const f = new w.Function("throw new Error('heard')"); const it = document.createElement("i"); it.addEventListener("x", f); it.dispatchEvent(new Event("x"));
    seen.push(`here ${caught()}`);
    return seen;
  });
  return out;
})()
