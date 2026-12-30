(async () => {
  const out = {};
  const say = (it) => it === null ? 'null' : typeof it;
  // Which of those that no event of that name wakes have a value all the same.
  for (const name of ['ontransitionend', 'ontransitionstart', 'onfullscreenchange', 'onbeforematch', 'onencrypted', 'onfoo', 'onunhandledrejection', 'onreadystatechange', 'onsearch', 'onorientationchange'])
    for (const kind of ['div', 'body', 'video']) {
      const it = document.createElement(kind);
      it.setAttribute(name, 'window.ran = 1');
      out[`${kind} ${name}`] = `${say(it[name])} window ${say(window[name])} document ${say(document[name])}`;
    }
  const div = document.createElement('div');
  div.setAttribute('ontransitionend', 'window.ran = "yes"');
  for (const type of ['transitionend', 'webkitTransitionEnd']) { window.ran = 'no'; div.dispatchEvent(new Event(type)); out['transition ' + type] = window.ran; }
  // The body's selectionchange is the document's.
  const body = document.createElement('body');
  body.setAttribute('onselectionchange', 'window.ran = this === document ? "document" : this === window ? "window" : this.nodeName');
  out['selectionchange'] = `${say(body.onselectionchange)} document ${say(document.onselectionchange)} window ${say(window.onselectionchange)}`;
  window.ran = 'no'; document.dispatchEvent(new Event('selectionchange')); out['selectionchange ran'] = String(window.ran);
  body.onselectionchange = null;
  out['selectionchange gone'] = `${say(body.onselectionchange)} document ${say(document.onselectionchange)}`;
  body.onselectionchange = () => {};
  out['selectionchange property'] = `${say(body.onselectionchange)} document ${say(document.onselectionchange)}`;
  body.onselectionchange = null;
  // An element that is in no document still names the window's handler.
  for (const kind of ['body', 'frameset']) {
    const it = document.createElement(kind);
    it.setAttribute('onblur', 'window.ran = this === window ? "window" : this.nodeName; window.scope = typeof title2');
    it.title2 = kind + ' scope';
    out[kind + ' blur'] = `${say(window.onblur)} same ${window.onblur === it.onblur}`;
    window.ran = 'no'; window.dispatchEvent(new Event('blur')); out[kind + ' blur ran'] = `${window.ran} ${window.scope}`;
    it.removeAttribute('onblur');
    out[kind + ' blur removed'] = `${say(window.onblur)}`;
    window.onblur = null;
  }
  // The one that spoke last counts, and taking away the other's attribute takes it too.
  const one = document.createElement('body'), two = document.createElement('body');
  one.setAttribute('onblur', 'window.ran = "one"'); two.setAttribute('onblur', 'window.ran = "two"');
  window.ran = 'no'; window.dispatchEvent(new Event('blur')); out['two bodies'] = window.ran;
  one.removeAttribute('onblur'); out['two bodies after'] = say(window.onblur);
  // Elsewhere than in the page.
  const loose = document.implementation.createHTMLDocument('');
  const parsed = new DOMParser().parseFromString('<div onclick="window.ran = 1"></div>', 'text/html').querySelector('div');
  const inert = document.createElement('template'); inert.innerHTML = '<div onclick="window.ran = 1"></div>';
  const made = loose.createElement('div'); made.setAttribute('onclick', 'window.ran = 1');
  const looseBody = loose.createElement('body'); looseBody.setAttribute('onblur', 'window.ran = 1');
  for (const [name, it] of Object.entries({ parsed, inert: inert.content.firstChild, made })) {
    window.ran = 'no'; it.dispatchEvent(new Event('click'));
    out[name] = `${say(it.onclick)} ${window.ran}`;
    document.body.append(it); window.ran = 'no'; it.dispatchEvent(new Event('click'));
    out[name + ' moved'] = `${say(it.onclick)} ${window.ran}`;
    it.setAttribute('onclick', 'window.ran = 2'); window.ran = 'no'; it.dispatchEvent(new Event('click'));
    out[name + ' set again'] = `${say(it.onclick)} ${window.ran}`;
  }
  out['loose body'] = `${say(looseBody.onblur)} window ${say(window.onblur)}`;
  const f = () => { window.ran = 'property'; };
  const other = loose.createElement('div'); other.onclick = f; window.ran = 'no'; other.dispatchEvent(new Event('click'));
  out['loose property'] = `${say(other.onclick)} ${window.ran}`;
  // A handler that was compiled here goes on there, one that wasn't does not.
  for (const compiled of [true, false]) {
    const it = document.createElement('div'); it.setAttribute('onclick', 'window.ran = "here"');
    if (compiled) it.onclick;
    loose.body.append(it); window.ran = 'no'; it.dispatchEvent(new Event('click'));
    out['leaves ' + (compiled ? 'compiled' : 'raw')] = `${say(it.onclick)} ${window.ran}`;
    document.body.append(it); window.ran = 'no'; it.dispatchEvent(new Event('click'));
    out['comes back ' + (compiled ? 'compiled' : 'raw')] = `${say(it.onclick)} ${window.ran}`;
  }
  // With a namespace it is another attribute.
  const spaced = document.createElement('div'); spaced.onclick = f; spaced.setAttributeNS('urn:x', 'onclick', 'window.ran = "spaced"');
  window.ran = 'no'; spaced.dispatchEvent(new Event('click')); out['namespace'] = window.ran;
  spaced.removeAttributeNS('urn:x', 'onclick'); out.namespace_removed = say(spaced.onclick);
  // The words of an event of a window's `onerror`.
  const erring = document.createElement('body'); erring.setAttribute('onerror', 'return 1'); out['error text'] = String(window.onerror); window.onerror = null;
  const plain = document.createElement('div'); plain.setAttribute('onerror', 'return 1'); out['error text div'] = String(plain.onerror);
  // V8 keeps compiled texts without their scopes, so each says another. The names of the body and of the document around the window's handler.
  document.body.title3 = 'body'; document.title4 = 'document';
  for (const name of ['title3', 'title4', 'tagName', 'createElement']) {
    document.body.setAttribute('onblur', `/* blur */ window.ran = ${name} ? "found" : 0`);
    window.onerror = () => { window.ran = 'missing'; return true; };
    window.ran = 'no'; window.dispatchEvent(new Event('blur')); out['scope ' + name] = window.ran;
    document.body.setAttribute('onclick', `/* click */ window.ran = ${name} ? "found" : 0`);
    window.onerror = () => { window.ran = 'missing'; return true; };
    window.ran = 'no'; document.body.dispatchEvent(new Event('click')); out['scope click ' + name] = window.ran;
    document.body.setAttribute('onselectionchange', `/* selectionchange */ window.ran = ${name} ? "found" : 0`);
    window.ran = 'no'; document.dispatchEvent(new Event('selectionchange')); out['scope selectionchange ' + name] = window.ran;
  }
  window.onerror = null;
  document.body.removeAttribute('onblur'); document.body.removeAttribute('onclick'); document.body.removeAttribute('onselectionchange');
  // What the attribute says when the handler is first looked at doesn't matter, only what it said when it was set.
  const late = document.createElement('div'); late.setAttribute('onclick', 'return 1');
  late.setAttributeNS(null, 'onclick', 'return 2'); out['late'] = String(late.onclick);
  return out;
})()
