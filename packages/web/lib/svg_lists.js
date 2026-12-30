// The lists of SVG's DOM: of numbers, lengths, points, transforms and words. A list is a proxy, for its items are properties by
// number. Each time an item is asked for it is another view of the same value.
const { expose, refuse, need } = library("shape.js");
const {
  OURS, views, view, viewOf, open, argument, fail, running, short, transformText, transformsOf, times, fromMatrix, lengthOf, lengthText,
  SVGNumber, SVGPoint, SVGTransform, SVGLength,
} = library("svg_values.js");
const { fround } = Math;
const { getOwnPropertyDescriptor, defineProperty } = Object;

const INDEX = /^(?:0|[1-9]\d{0,9})$/;
const indexOf = (key) => (typeof key === "string" && INDEX.test(key) && +key < 0xFFFFFFFF ? +key : -1);

const handler = {
  get(target, key, list) {
    const i = indexOf(key);
    return i < 0 ? Reflect.get(target, key, list) : at(list, i);
  },
  set(target, key, value, list) {
    const i = indexOf(key);
    if (i < 0) return Reflect.set(target, key, value, list);
    const Class = target.constructor, place = `Failed to set an indexed property [${i}] on '${Class.name}': `;
    const of = open(Class, list, place), item = taken(Class, of, place, value);
    if (i === of.slot.value.length) of.slot.value.push(item);
    else bound(place, of, i)[i] = item;
    of.slot.write();
    return true;
  },
  has(target, key) {
    const i = indexOf(key);
    return i < 0 ? Reflect.has(target, key) : i < views.get(target).slot.read().length;
  },
  deleteProperty(target, key) {
    const i = indexOf(key);
    if (i < 0) return Reflect.deleteProperty(target, key);
    if (i >= views.get(target).slot.read().length) return true;
    throw new TypeError(`Failed to delete an indexed property [${i}] from '${target.constructor.name}': Index property deleter is not supported.`);
  },
  ownKeys(target) { return [...views.get(target).slot.read().keys()].map(String).concat(Reflect.ownKeys(target)); },
  getOwnPropertyDescriptor(target, key) {
    const i = indexOf(key);
    if (i < 0) return getOwnPropertyDescriptor(target, key);
    const value = at(target, i);
    return value === undefined ? undefined : { value, writable: true, enumerable: true, configurable: true };
  },
};

function at(list, i) {
  const { slot, still } = views.get(list), items = slot.read();
  return i < items.length ? shown(list.constructor, items[i], slot, still) : undefined;
}

// What scripts get for a value.
const shown = (Class, target, slot, still) => { const { Item } = KINDS[Class.name]; return Item ? view(Item, target, slot, still) : target; };

// The value of an object that a script puts into a list: its own, or a copy when another list or attribute has it.
function taken(Class, of, place, given) {
  const { Item, copy } = KINDS[Class.name];
  if (!Item) return `${given}`;
  const item = views.get(argument(Item, place, given));
  if (item.slot || item.still) return copy(item.target ?? item.slot.read());
  item.slot = of.slot;
  return item.target;
}

function bound(place, { slot }, index) {
  const { length } = slot.value;
  if (index >= length) {
    fail("IndexSizeError", `${place}The index provided (${index}) is greater than ${index === length ? "or equal to " : ""}the maximum bound (${length}).`);
  }
  return slot.value;
}

function listClass(name) {
  const List = {
    [name]: class {
      constructor(ours) { if (ours !== OURS) refuse(new.target); }
      get length() { return viewOf(List, this).slot.read().length; }
      get numberOfItems() { return viewOf(List, this).slot.read().length; }
      appendItem(newItem) {
        const place = running(List, "appendItem");
        need(place, 1, arguments.length);
        const of = open(List, this, place), item = taken(List, of, place, newItem);
        of.slot.value.push(item);
        of.slot.write();
        return shown(List, item, of.slot, false);
      }
      clear() {
        const of = open(List, this, running(List, "clear"));
        of.slot.value.length = 0;
        of.slot.write();
      }
      getItem(index) {
        const place = running(List, "getItem");
        need(place, 1, arguments.length);
        const of = viewOf(List, this), i = index >>> 0;
        of.slot.read();
        return shown(List, bound(place, of, i)[i], of.slot, of.still);
      }
      initialize(newItem) {
        const place = running(List, "initialize");
        need(place, 1, arguments.length);
        const of = open(List, this, place), item = taken(List, of, place, newItem);
        of.slot.value.splice(0, Infinity, item);
        of.slot.write();
        return shown(List, item, of.slot, false);
      }
      insertItemBefore(newItem, index) {
        const place = running(List, "insertItemBefore");
        need(place, 2, arguments.length);
        const of = open(List, this, place), item = taken(List, of, place, newItem);
        of.slot.value.splice(Math.min(index >>> 0, of.slot.value.length), 0, item);
        of.slot.write();
        return shown(List, item, of.slot, false);
      }
      removeItem(index) {
        const place = running(List, "removeItem");
        need(place, 1, arguments.length);
        const of = open(List, this, place), i = index >>> 0;
        const [item] = bound(place, of, i).splice(i, 1);
        of.slot.write();
        return shown(List, item, of.slot, false);
      }
      replaceItem(newItem, index) {
        const place = running(List, "replaceItem");
        need(place, 2, arguments.length);
        const of = open(List, this, place), i = index >>> 0, items = bound(place, of, i);
        const item = taken(List, of, place, newItem);
        items[i] = item;
        of.slot.write();
        return shown(List, item, of.slot, false);
      }
    },
  }[name];
  return List;
}

const SVGNumberList = listClass("SVGNumberList");
const SVGLengthList = listClass("SVGLengthList");
const SVGPointList = listClass("SVGPointList");
const SVGStringList = listClass("SVGStringList");
const SVGTransformList = listClass("SVGTransformList");

Object.assign(SVGTransformList.prototype, {
  consolidate() {
    const of = open(SVGTransformList, this, running(SVGTransformList, "consolidate")), items = of.slot.value;
    if (!items.length) return null;
    const item = { type: 1, angle: 0, m: items.map((it) => it.m).reduce(times) };
    // Blink doesn't write the attribute here.
    items.splice(0, Infinity, item);
    return view(SVGTransform, item, of.slot);
  },
  createSVGTransformFromMatrix(matrix) {
    const place = running(SVGTransformList, "createSVGTransformFromMatrix");
    need(place, 1, arguments.length);
    return view(SVGTransform, fromMatrix(place, matrix));
  },
});

const classes = [SVGNumberList, SVGLengthList, SVGPointList, SVGStringList, SVGTransformList];
expose(...classes);
for (const Class of classes) defineProperty(Class.prototype, Symbol.iterator, { value: Array.prototype.values, writable: true, configurable: true });

// ---- how they are written ----------------------------------------------------------------------------------------------------

const NUMBER = /[ \t\n\r\f]*([+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?)[ \t\n\r\f]*,?/iy;

// The numbers of a list, up to what is none.
function numbersOf(text) {
  const out = [];
  NUMBER.lastIndex = 0;
  for (let found; (found = NUMBER.exec(text)); ) out.push(fround(found[1]));
  return out;
}

// A list of words; one that begins with nothing is over.
function wordsOf(text, comma) {
  const out = [], word = comma ? /[^, \t\n\r\f]+/y : /[^ \t\n\r\f]+/y, between = comma ? /[ \t\n\r\f]*,?[ \t\n\r\f]*/y : /[ \t\n\r\f]*/y;
  for (let found, start = 0; (word.lastIndex = start, found = word.exec(text)); start = between.lastIndex) {
    out.push(found[0]);
    between.lastIndex = word.lastIndex;
    between.exec(text);
  }
  return out;
}

const KINDS = {
  SVGNumberList: {
    Item: SVGNumber, copy: ({ value }) => ({ value }),
    parse: (text) => numbersOf(text).map((value) => ({ value })), write: (items) => items.map((it) => short(it.value)).join(" "),
  },
  SVGLengthList: {
    Item: SVGLength, copy: (it) => ({ ...it }),
    parse(text) {
      const out = [];
      for (const one of text.split(/[ \t\n\r\f]*,[ \t\n\r\f]*|[ \t\n\r\f]+/).filter(Boolean)) {
        const length = lengthOf(one);
        if (!length) break;
        out.push(length);
      }
      return out;
    },
    write: (items) => items.map(lengthText).join(" "),
  },
  SVGPointList: {
    Item: SVGPoint, copy: ({ x, y }) => ({ x, y }),
    parse(text) {
      const all = numbersOf(text), out = [];
      for (let i = 0; i + 1 < all.length; i += 2) out.push({ x: all[i], y: all[i + 1] });
      return out;
    },
    write: (items) => items.map((it) => `${short(it.x)} ${short(it.y)}`).join(" "),
  },
  SVGStringList: { parse: (text, slot) => wordsOf(text, slot.name === "systemLanguage"), write: (items, slot) => items.join(slot.name === "systemLanguage" ? "," : " ") },
  SVGTransformList: {
    Item: SVGTransform, copy: ({ type, angle, m }) => ({ type, angle, m: [...m] }),
    parse: transformsOf, write: (items) => items.map(transformText).join(" "),
  },
};

function makeList(Class, slot, still) {
  const list = new Class(OURS), it = new Proxy(list, handler), of = { target: null, slot, still };
  views.set(list, of);
  views.set(it, of);
  return it;
}

return { SVGNumberList, SVGLengthList, SVGPointList, SVGStringList, SVGTransformList, KINDS, numbersOf, makeList };
