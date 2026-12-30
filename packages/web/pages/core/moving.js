(async () => {
  // Nodes and events that go from the document of one frame into that of another.
  const out = {}, body = document.body;
  const frame = body.appendChild(document.createElement("iframe"));
  const there = frame.contentDocument, far = frame.contentWindow;
  const show = (node) => new XMLSerializer().serializeToString(node).replace(/ xmlns="[^"]*"/g, "");

  // A tree goes over: the objects stay what they were for whoever holds them.
  const top = document.createElement("div");
  top.innerHTML = '<p id="a" class="b c">one<!--two--></p><input value="v"><svg viewBox="0 0 1 1"><use xlink:href="#a"/></svg><template><i>in</i></template>';
  const p = top.firstChild, text = p.firstChild, input = top.children[1];
  input.value = "typed";
  p.mine = { deep: 1 };
  const heard = [];
  p.addEventListener("x", (e) => heard.push(e.type, e.target === p, e.currentTarget === p));
  p.onclick = () => heard.push("click");
  const given = there.body.appendChild(top);
  out.same = [given === top, there.body.firstChild === top, there.querySelector("p") === p, top.firstChild === p, p.firstChild === text];
  out.owner = [top.ownerDocument === there, text.ownerDocument === there, p.isConnected, top.parentNode === there.body];
  out.text = show(there.body);
  out.state = [input.value, input.getAttribute("value"), p.mine.deep, p.className, there.getElementById("a") === p, p instanceof HTMLElement];
  p.dispatchEvent(new Event("x"));
  p.click();
  out.heard = heard.slice();

  // Back again.
  body.append("(", p, ")");
  out.back = [p.ownerDocument === document, p instanceof Node, body.contains(p), there.querySelector("p"), p.mine.deep, text.data, p.childNodes.length];
  heard.length = 0;
  p.dispatchEvent(new Event("x"));
  out.heardAgain = heard.slice();
  p.remove();

  // The members that take nodes.
  const make = (n) => Object.assign(document.createElement("b"), { textContent: n });
  const box = there.body.appendChild(there.createElement("div"));
  const mark = box.appendChild(there.createElement("hr"));
  box.insertBefore(make("1"), mark);
  mark.before(make("2"), "t", make("3"));
  mark.after(make("4"));
  box.replaceChild(make("5"), mark);
  box.lastChild.replaceWith(make("6"));
  box.prepend(make("7"));
  box.insertAdjacentElement("beforeend", make("8"));
  const range = there.createRange();
  range.setStart(box, 1);
  range.insertNode(make("9"));
  const fragment = document.createDocumentFragment();
  fragment.append(make("10"), make("11"));
  box.append(fragment);
  out.members = [box.innerHTML, fragment.childNodes.length];
  box.replaceChildren(make("only"));
  out.replaced = box.innerHTML;

  const adopted = there.adoptNode(make("adopted"));
  out.adopted = [adopted.ownerDocument === there, adopted.parentNode];
  const source = make("copied");
  const copy = there.importNode(source, true);
  out.imported = [copy === source, copy.ownerDocument === there, source.ownerDocument === document, copy.outerHTML];
  out.compared = [there.body.contains(source), box.firstChild.isEqualNode(make("only")), box.firstChild.isEqualNode(make("no"))];

  // A shadow tree goes along.
  const host = document.createElement("section");
  host.attachShadow({ mode: "open" }).innerHTML = "<slot></slot><u>s</u>";
  const inner = host.shadowRoot.querySelector("u");
  box.append(host);
  out.shadow = [host.shadowRoot.innerHTML, host.shadowRoot.querySelector("u") === inner, inner.ownerDocument === there];

  // What was in a frame comes here.
  const child = there.body.appendChild(there.createElement("em"));
  body.append(child);
  out.taken = [child.ownerDocument === document, child.parentNode === body, there.querySelector("em")];
  child.remove();

  // An `Attr` goes with its element, and a document or a shadow root doesn't go at all.
  const owner = document.createElement("q");
  owner.setAttribute("a", "b");
  const attr = owner.getAttributeNode("a");
  box.append(owner);
  out.attr = [attr.ownerDocument === there, attr.ownerElement === owner, owner.getAttributeNode("a") === attr];
  const why = (f) => { try { return String(f()); } catch (e) { return e.name + ": " + e.message; } };
  out.stay = [why(() => body.append(there)), why(() => document.adoptNode(there)), why(() => document.importNode(there, true)), why(() => document.adoptNode(host.shadowRoot))];
  out.documents = [document.isEqualNode(there), document.implementation.createHTMLDocument("").isEqualNode(there)];

  // Styles are those of the element's window.
  const styled = there.body.appendChild(there.createElement("div"));
  styled.style.color = "rgb(1, 2, 3)";
  out.style = getComputedStyle(styled).color;
  const walker = document.createTreeWalker(there.body, NodeFilter.SHOW_ELEMENT);
  out.walker = [walker.root === there.body, walker.nextNode() === there.body.firstElementChild];

  // Events.
  const events = [];
  far.addEventListener("resize", (e) => { events.push(e.type, e.target === far); e.preventDefault(); });
  const event = new Event("resize", { cancelable: true });
  event.mine = 5;
  events.push(far.dispatchEvent(event), event.defaultPrevented, event.target === far, event.mine);
  there.body.addEventListener("custom", (e) => events.push(e.detail.a, e.bubbles, e.composedPath().length));
  const detail = { a: 1 }, custom = new CustomEvent("custom", { bubbles: true, detail });
  there.body.dispatchEvent(custom);
  events.push(custom.detail === detail);
  body.addEventListener("custom", (e) => events.push("here", e === custom), { once: true });
  body.dispatchEvent(custom);
  there.body.addEventListener("keydown", (e) => events.push(e.key, e.ctrlKey, e.code));
  there.body.dispatchEvent(new KeyboardEvent("keydown", { key: "a", code: "KeyA", ctrlKey: true }));
  out.events = events;

  // What the frame's document refuses.
  const said = (f) => { try { return String(f()); } catch (e) { return e.name + ": " + e.message; } };
  out.refused = [said(() => there.body.appendChild({})), said(() => there.body.appendChild(null)), said(() => there.body.dispatchEvent({}))];
  frame.remove();
  return out;
})()
