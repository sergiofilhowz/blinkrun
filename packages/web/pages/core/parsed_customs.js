(async () => {
  // Elements of classes that are known before the parser meets them are made at their start tags.
  const out = {}, said = [];
  const frame = (markup, script) => new Promise((done) => {
    const f = document.createElement('iframe'); window.say = (...a) => said.push(a.join(' '));
    f.src = URL.createObjectURL(new Blob([`<!doctype html><script>const say = parent.say; onerror = (m) => { say('error', m); return true; }; onunhandledrejection = (e) => say('rejected', e.reason);\n${script}</` + `script>${markup}`], { type: 'text/html' }));
    setTimeout(() => { f.remove(); done(said.splice(0).join(' | ') + ' => no load'); }, 1000);
    f.onload = () => { const d = f.contentDocument; const tree = d.body.innerHTML.replace(/\n/g, ''); f.remove(); done(said.splice(0).join(' | ') + ' => ' + tree); };
    document.body.append(f);
  });
  const look = `const look = (e) => [e.attributes.length, e.childNodes.length, e.parentNode && e.parentNode.localName, e.nextSibling && e.nextSibling.nodeName, e.isConnected, e.ownerDocument === document, document.body && document.body.childNodes.length].map(String).join();`;
  const plain = `${look} class A extends HTMLElement { static observedAttributes = ['a', 'b']; constructor() { super(); say('made', look(this)); Promise.resolve().then(() => say('job', look(this))); } attributeChangedCallback(n, o, v) { say('attribute', n, o, v, look(this)); } connectedCallback() { say('in', look(this)); } disconnectedCallback() { say('out', look(this)); } } customElements.define('x-a', A);`;
  out.plain = await frame('<p>1</p><x-a a=1 c=2 b=3><b>2</b></x-a><i>3</i>', plain);
  out.nested = await frame('<x-a a=1><x-a b=2>t</x-a></x-a>', plain);
  out.table = await frame('<table><x-a a=1>t</x-a><tr><td><x-a></x-a></table>', plain);
  out.template = await frame('<template><x-a a=1></x-a></template><div><template shadowrootmode=open><x-a b=1></x-a></template></div>', plain);
  out.formatting = await frame('<p><b><x-a></p><p>x</b></x-a>', plain);
  out.known_later = await frame('<x-l a=1><b></b></x-l><script>class L extends HTMLElement { static observedAttributes = ["a"]; constructor() { super(); say("made", look(this)); } attributeChangedCallback() { say("attribute", look(this)); } connectedCallback() { say("in", look(this)); } } customElements.define("x-l", L);</' + 'script><x-l a=2><i></i></x-l>', look);
  out.built_in = await frame('0<p is=x-p id=q title=t>1<b></b></p><p is=x-none>2</p><p>3</p><div is=x-p>4</div>', `${look} customElements.define('x-p', class extends HTMLParagraphElement { static observedAttributes = ['title', 'is']; constructor() { super(); say('made', look(this), this.getAttribute('is')); } attributeChangedCallback(n, o, v) { say('attribute', n, v, look(this)); } connectedCallback() { say('in', look(this)); } }, { extends: 'p' });`);
  // What a constructor may not do, and what stands there then.
  const wrong = (body, more = '') => `${look} customElements.define('x-w', class extends HTMLElement { constructor() { ${body} } connectedCallback() { say('in', look(this)); } }); ${more}`;
  const tag = '<x-w a=1><b></b></x-w><script>{ const w = document.querySelector("x-w"); say(w instanceof HTMLUnknownElement, Object.prototype.toString.call(w), w.matches(":defined"), w.childNodes.length); }</' + 'script>';
  out.throws = await frame(tag, wrong('super(); throw new Error("no")'));
  out.throws_early = await frame(tag, wrong('throw 5'));
  out.no_super = await frame(tag, wrong(''));
  out.returns_other = await frame(tag, wrong('super(); return document.createElement("b")'));
  out.returns_own = await frame(tag, wrong('super(); const e = document.createElement("x-v"); return e', ''));
  out.returns_object = await frame(tag, wrong('return {}'));
  out.adds_attribute = await frame(tag, wrong('super(); this.id = "i"'));
  out.adds_child = await frame(tag, wrong('super(); this.append("c")'));
  out.goes_in = await frame(tag, wrong('super(); document.body.append(this)'));
  out.goes_elsewhere = await frame(tag, wrong('super(); document.implementation.createHTMLDocument("").adoptNode(this)'));
  // What scripts do to the page while the parser waits.
  out.parent_leaves = await frame('<div id=d>1<x-w>2</x-w>3</div><p>4', `${look} customElements.define('x-w', class extends HTMLElement { constructor() { super(); document.getElementById('d').remove(); } connectedCallback() { say('in', look(this)); } });`);
  out.leaves_at_once = await frame('<x-w>2<x-w>5</x-w></x-w>3', `${look} customElements.define('x-w', class extends HTMLElement { connectedCallback() { say('in', look(this)); this.remove(); } });`);
  out.shadow = await frame('<x-w><template shadowrootmode=open><b></b></template>2</x-w>', `customElements.define('x-w', class extends HTMLElement { constructor() { super(); say('made', this.shadowRoot); try { this.attachShadow({ mode: 'open' }).innerHTML = '<u></u>'; } catch (e) { say(e.name); } } connectedCallback() { say('in', this.shadowRoot.innerHTML); } });`);
  out.watched = await frame('<x-w a=1>2</x-w>3', `new MutationObserver((l) => say('seen', l.map((r) => r.type + ' ' + [...r.addedNodes].map((n) => n.nodeName).join('+')).join())).observe(document, { subtree: true, childList: true, attributes: true }); customElements.define('x-w', class extends HTMLElement { constructor() { super(); say('made'); } connectedCallback() { say('in'); } });`);
  out.new_in_new = await frame('<x-w>2</x-w>', `customElements.define('x-w', class W extends HTMLElement { constructor(deep) { super(); say('made', deep); if (!deep) { const e = new W(1); say(e === this); } } connectedCallback() { say('in'); } });`);
  out.written = await frame('<script>document.write("<x-a a=1><b></b></x-a>"); say("after write");</' + 'script>', plain);
  return out;
})()
