// What the native half runs in a page itself, in place of Playwright's injected script: what only script can tell.
(() => {
  const { Promise, Object, Array, String, Error, isNaN } = globalThis;
  const same = (a, b) => {
    if (a === b) return true;
    if (a && b && typeof a === 'object' && typeof b === 'object') {
      if (a.constructor !== b.constructor) return false;
      if (Array.isArray(a)) return a.length === b.length && a.every((v, i) => same(v, b[i]));
      if (a instanceof RegExp) return a.source === b.source && a.flags === b.flags;
      if (a.valueOf !== Object.prototype.valueOf) return a.valueOf() === b.valueOf();
      if (a.toString !== Object.prototype.toString) return a.toString() === b.toString();
      const keys = Object.keys(a);
      return keys.length === Object.keys(b).length && keys.every(k => Object.prototype.hasOwnProperty.call(b, k)) && keys.every(k => same(a[k], b[k]));
    }
    return typeof a === 'number' && typeof b === 'number' && isNaN(a) && isNaN(b);
  };
  const kinds = {
    MouseEvent: 'auxclick click dblclick mousedown mouseenter mouseleave mousemove mouseout mouseover mouseup',
    KeyboardEvent: 'keydown keyup keypress textInput',
    TouchEvent: 'touchstart touchmove touchend touchcancel',
    PointerEvent: 'pointerover pointerout pointerenter pointerleave pointerdown pointerup pointermove pointercancel gotpointercapture lostpointercapture',
    FocusEvent: 'focus blur',
    DragEvent: 'drag dragstart dragend dragover dragenter dragleave dragexit drop',
    WheelEvent: 'wheel',
  };
  const kindOf = type => Object.keys(kinds).find(kind => kinds[kind].split(' ').includes(type)) ?? 'Event';
  const short = v => {
    if (typeof v === 'string') return v;
    if (typeof v === 'bigint') return `${v}n`;
    if (Object.is(v, -0)) return '-0';
    return String(v);
  };
  const helper = {
    // An engine of `selectors.register`, kept under its name, and what it finds.
    remember: (name, engine) => { helper[name] = engine; },
    matches: (engine, root, body) => {
      const list = engine.queryAll(root, body);
      for (const element of list)
        if (!('nodeName' in element)) throw new Error(`Expected a Node but got ${Object.prototype.toString.call(element)}`);
      return Array.from(list);
    },
    css: (element, name) => getComputedStyle(element).getPropertyValue(name),
    property: (element, path, expected) => {
      let target = element;
      const names = path.split('.');
      for (const name of names.slice(0, -1)) {
        if (typeof target !== 'object' || !(name in target)) return { received: undefined, matches: false };
        target = target[name];
      }
      const received = target[names[names.length - 1]];
      return { received, matches: same(received, expected) };
    },
    ratio: element => new Promise(settle => {
      const observer = new IntersectionObserver(entries => { settle(entries[0].intersectionRatio); observer.disconnect(); });
      observer.observe(element);
      requestAnimationFrame(() => {});
    }),
    dispatch: (element, type, given) => {
      const init = { bubbles: true, cancelable: true, composed: true, ...given };
      const kind = kindOf(type);
      if (kind === 'TouchEvent') {
        init.target ??= element;
        for (const list of ['touches', 'targetTouches', 'changedTouches'])
          init[list] = init[list]?.map(t => t instanceof Touch ? t : new Touch({ ...t, target: t.target ?? element }));
      }
      element.dispatchEvent(new globalThis[kind](type, init));
    },
    caret: element => { try { element.setSelectionRange(0, 0); } catch {} },
    settled: value => Promise.resolve(value),
    // What V8 calls a value: one that was thrown and is no Error, or one that a handle holds.
    description: value => {
      if (value === null || (typeof value !== 'object' && typeof value !== 'function')) return short(value);
      if (typeof value === 'function') return Function.prototype.toString.call(value);
      if (value instanceof Element) return value.localName + (value.id && '#' + value.id) + Array.from(value.classList, name => '.' + name).join('');
      if (value instanceof Node) return value.nodeName.toLowerCase();
      const tag = Object.prototype.toString.call(value).slice(8, -1);
      if (value instanceof Error) return String(value.stack);
      if (value instanceof Date || value instanceof RegExp) return String(value);
      if (tag === 'Arguments') return `Arguments(${value.length})`;
      const name = value.constructor?.name ?? 'Object';
      const size = Array.isArray(value) || ArrayBuffer.isView(value) || value instanceof NodeList || value instanceof HTMLCollection ? value.length ?? value.byteLength
        : value instanceof Map || value instanceof Set ? value.size : value instanceof ArrayBuffer ? value.byteLength : null;
      return size === null ? name : `${name}(${size})`;
    },
    properties: value => {
      const names = [], values = [];
      for (let at = value; at && at !== Object.prototype; at = null)
        for (const name of Object.getOwnPropertyNames(at)) {
          const own = Object.getOwnPropertyDescriptor(at, name);
          if (own.enumerable) { names.push(name); values.push(value[name]); }
        }
      return { names, values };
    },
    thrown: error => {
      if (error instanceof Error || (error && typeof error === 'object' && typeof error.stack === 'string' && typeof error.message === 'string'))
        return { name: String(error.name), message: String(error.message), stack: String(error.stack ?? '') };
      return null;
    },
    error: (name, message, stack) => { const error = new Error(message); error.name = name; error.stack = stack; return error; },
    size: () => {
      const both = [document.body, document.documentElement].filter(Boolean);
      const most = (...names) => Math.max(...both.flatMap(element => names.map(name => element[name])));
      return { width: most('scrollWidth', 'offsetWidth', 'clientWidth'), height: most('scrollHeight', 'offsetHeight', 'clientHeight') };
    },
    title: () => document.title,
    // Every line of text and where it stands in the document, for a PDF: `x y width height text`.
    lines: () => {
      const out = [];
      const range = document.createRange();
      const walk = node => {
        if (node.nodeType !== 3) { for (const child of (node.shadowRoot ?? node).childNodes) walk(child); return; }
        if (!node.parentElement?.checkVisibility({ visibilityProperty: true })) return;
        let line = null;
        for (const word of node.data.matchAll(/\S+/g)) {
          range.setStart(node, word.index);
          range.setEnd(node, word.index + word[0].length);
          const box = range.getBoundingClientRect();
          if (!box.width) continue;
          if (line && Math.abs(line.y - box.y) < 1) { line.text += ' ' + word[0]; line.width = box.right - line.x; }
          else out.push(line = { x: box.x, y: box.y, width: box.width, height: box.height, text: word[0] });
        }
      };
      if (document.body) walk(document.body);
      return out.map(l => `${l.x + scrollX} ${l.y + scrollY} ${l.width} ${l.height} ${l.text}`).join('\n');
    },
    // About as many as Chromium's compositor would have: the page itself, and what is promoted to a layer of its own.
    layers: () => {
      let count = 1;
      for (const element of document.querySelectorAll('*')) {
        const style = getComputedStyle(element);
        if (style.display === 'none') continue;
        const promoted = /transform|opacity|filter|scroll-position/.test(style.willChange) || style.transform.startsWith('matrix3d') || style.backfaceVisibility === 'hidden'
          || element.localName === 'video' || element.localName === 'iframe' || (/auto|scroll/.test(style.overflowY) && element.scrollHeight > element.clientHeight);
        if (promoted) count++;
      }
      return count;
    },
    add: (tag, content, url, kind) => {
      const element = document.createElement(tag);
      const loaded = url ? new Promise((done, fail) => { element.onload = done; element.onerror = () => fail(new Error(`Failed to load ${tag === 'script' ? 'script' : 'stylesheet'} at ${url}`)); }) : null;
      if (tag === 'link') element.rel = 'stylesheet';
      if (url) element[tag === 'script' ? 'src' : 'href'] = url;
      if (kind || !url) element.type = kind || (tag === 'script' ? 'text/javascript' : 'text/css');
      if (content && tag === 'script') element.text = content;
      if (content && tag === 'style') element.appendChild(document.createTextNode(content));
      document.head.appendChild(element);
      return loaded ? loaded.then(() => element) : element;
    },
  };
  return helper;
})()
