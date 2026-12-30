// The DOM of SVG: what `rect.x`, `path.getPointAtLength()` and the other members of its elements give (`memberOf`, asked by
// `Page->library_member` for the interfaces that idl/js.txt names).
//
// An attribute that scripts look at has a `Slot`: its value as last read. Nothing tells a slot of changes; it compares the text of
// the attribute when it is asked. What scripts change is written into the attribute at once, without a mutation record, as in Blink.
// Nothing animates here, so `animVal` is what `baseVal` is, only that it can't be changed.
const { expose, refuse, need, float } = library("shape.js");
const {
  OURS, view, argument, fail, setting, running, short, constants, plainTransform, fromMatrix, matrix, lengthOf, lengthText, angleOf,
  angleText, aspectOf, aspectText, SVGNumber, SVGRect, SVGPoint, SVGMatrix, SVGTransform, SVGLength, SVGAngle, SVGPreserveAspectRatio,
} = library("svg_values.js");
const { SVGPointList, SVGStringList, SVGTransformList, SVGLengthList, SVGNumberList, KINDS, numbersOf, makeList } = library("svg_lists.js");
const { document, Element, CSS, getSelection } = window;
const { getAttributeNS, hasAttributeNS, querySelector } = Element.prototype;
const { fround } = Math;
const XLINK = "http://www.w3.org/1999/xlink";

const textOf = (element, name) => getAttributeNS.call(element, null, name);

// ---- attributes ----------------------------------------------------------------------------------------------------------------

class Slot {
  value;
  // Not read yet.
  #text;
  constructor(element, name, kind) {
    this.element = element;
    this.name = name;
    this.kind = kind;
    this.along = ALONG[name] ?? "";
  }
  read() {
    const text = this.kind.text ? this.kind.text(this.element) : textOf(this.element, this.name);
    if (text !== this.#text || (text === null && this.kind.measure)) {
      this.#text = text;
      this.value = (text === null ? this.kind.first?.(this) : this.kind.parse(text, this)) ?? this.kind.none?.(this);
    }
    return this.value;
  }
  write() {
    let text = this.kind.write(this.value, this);
    if (text === "" && this.kind.isList) text = null;
    if (this.kind.put) this.kind.put(this.element, text);
    else internals.setSvgText(this.element, this.name, text);
    this.#text = text;
  }
  set(value) {
    this.read();
    this.value = value;
    this.write();
  }
}

// What a percentage of an attribute is a part of; of the diagonal where nothing stands here.
const ALONG = {
  x: "x", width: "x", cx: "x", rx: "x", x1: "x", x2: "x", fx: "x", dx: "x", refX: "x", markerWidth: "x", textLength: "x", startOffset: "x",
  y: "y", height: "y", cy: "y", ry: "y", y1: "y", y2: "y", fy: "y", dy: "y", refY: "y", markerHeight: "y",
};

// Lengths that aren't 0 without their attribute.
const around = { x: "-10%", y: "-10%", width: "120%", height: "120%" };
const LENGTHS = {
  svg: { width: "100%", height: "100%" }, mask: around, filter: around, marker: { markerWidth: "3", markerHeight: "3" }, linearGradient: { x2: "100%" },
  radialGradient: { cx: "50%", cy: "50%", r: "50%", fx: "50%", fy: "50%", fr: "0%" },
};
const primitive = { x: "0%", y: "0%", width: "100%", height: "100%" };
const firstLength = ({ element: { localName }, name }) => lengthOf((LENGTHS[localName] ?? (localName.startsWith("fe") ? primitive : {}))[name] ?? "0");

const LENGTH = { parse: lengthOf, none: firstLength, write: lengthText };
const TEXT_LENGTH = {
  ...LENGTH, measure: true,
  first: ({ element }) => ({ number: fround(widthOf(element)), unit: "", measured: true }),
};

// Numbers that aren't 0 without their attribute.
const NUMBERS = { surfaceScale: 1, diffuseConstant: 1, specularConstant: 1, specularExponent: 1, divisor: 1, amplitude: 1, exponent: 1, slope: 1 };
const PLAIN = /^[ \t\n\r\f]*([+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?)[ \t\n\r\f]*(%?)$/i;
const NUMBER = {
  parse(text, { name }) {
    const found = PLAIN.exec(text);
    // Only the place of a `stop` may be a percentage.
    return found && (!found[2] || name === "offset") ? fround(found[2] ? found[1] / 100 : found[1]) : undefined;
  },
  none: ({ name }) => NUMBERS[name] ?? 0,
  write: short,
};
const INTEGER = { parse: (text) => (/^[ \t\n\r\f]*[+-]?\d+[ \t\n\r\f]*$/.test(text) ? +text : undefined), none: ({ name }) => +(name === "numOctaves"), write: String };
const BOOLEAN = { parse: (text) => text === "true", none: () => false, write: String };
const STRING = { parse: (text) => text, none: () => "", write: String };
// `href` comes before `xlink:href`, which is written only where it already is.
const HREF = {
  ...STRING,
  text: (element) => textOf(element, "href") ?? getAttributeNS.call(element, XLINK, "href"),
  put(element, text) {
    const old = !hasAttributeNS.call(element, null, "href") && getAttributeNS.call(element, XLINK, "href") !== null;
    internals.setSvgText(element, old ? "xlink:href" : "href", text);
  },
};

// Two numbers in one attribute, of which the second may be missing.
const PAIRS = {
  baseFrequency: 0, kernelUnitLength: 0, radius: 0, stdDeviation: 0, order: 3,
};
const PAIR = {
  parse(text, { name }) { const [x = PAIRS[name], y = x] = numbersOf(text); return [x, y]; },
  none: ({ element, name }) => Array(2).fill(name === "stdDeviation" && element.localName === "feDropShadow" ? 2 : PAIRS[name]),
  write: (both) => both.map(short).join(" "),
};

const UNIT_TYPES = ["userSpaceOnUse", "objectBoundingBox"], CHANNELS = ["R", "G", "B", "A"], EDGES = ["duplicate", "wrap", "none"];
// The words of an attribute, counted from 1, and the number it has without one.
const WORDS = {
  gradientUnits: [UNIT_TYPES, 2], patternUnits: [UNIT_TYPES, 2], patternContentUnits: [UNIT_TYPES, 1], maskUnits: [UNIT_TYPES, 2], maskContentUnits: [UNIT_TYPES, 1],
  clipPathUnits: [UNIT_TYPES, 1], filterUnits: [UNIT_TYPES, 2], primitiveUnits: [UNIT_TYPES, 1], spreadMethod: [["pad", "reflect", "repeat"], 1],
  lengthAdjust: [["spacing", "spacingAndGlyphs"], 1], method: [["align", "stretch"], 1], spacing: [["auto", "exact"], 2], markerUnits: [["userSpaceOnUse", "strokeWidth"], 2],
  xChannelSelector: [CHANNELS, 4], yChannelSelector: [CHANNELS, 4], edgeMode: [EDGES, 1], stitchTiles: [["stitch", "noStitch"], 2],
  mode: [["normal", "multiply", "screen", "darken", "lighten", "overlay", "color-dodge", "color-burn", "hard-light", "soft-light", "difference", "exclusion", "hue", "saturation", "color", "luminosity"], 1],
};
const OPERATORS = { feComposite: [["over", "in", "out", "atop", "xor", "arithmetic"], 1], feMorphology: [["erode", "dilate"], 1] };
const TYPES = { feColorMatrix: [["matrix", "saturate", "hueRotate", "luminanceToAlpha"], 1], feTurbulence: [["fractalNoise", "turbulence"], 2] };
const FUNCTIONS = [["identity", "table", "discrete", "linear", "gamma"], 1];
const wordsFor = (element, name) => WORDS[name] ?? (name === "operator" ? OPERATORS[element.localName] : TYPES[element.localName] ?? FUNCTIONS);
const ENUMERATION = {
  parse(text, { element, name }) {
    const at = wordsFor(element, name)[0].indexOf(text) + 1;
    return at || (name === "operator" && text === "lighter" ? 0 : undefined);
  },
  none: ({ element, name }) => wordsFor(element, name)[1],
  write: (value, { element, name }) => wordsFor(element, name)[0][value - 1],
};
const ORIENT = { parse: angleOf, none: () => ({ number: 0, unit: 1, kind: 2 }), write: angleText };

const RECT = {
  parse(text) { const [x, y, width, height, more] = numbersOf(text); return height === undefined || more !== undefined ? undefined : { x, y, width, height }; },
  none: () => ({ x: 0, y: 0, width: 0, height: 0 }),
  write: ({ x, y, width, height }) => [x, y, width, height].map(short).join(" "),
};
const ASPECT = { parse: aspectOf, none: () => aspectOf(null), write: aspectText };
const listKind = (Class) => ({ isList: true, none: () => [], ...KINDS[Class.name] });

const slots = new WeakMap();

// The slot of an attribute, one for all members that are parts of it.
function slotOf(element, name, kind) {
  let its = slots.get(element);
  if (!its) slots.set(element, its = new Map());
  let slot = its.get(name);
  if (!slot) its.set(name, slot = new Slot(element, name, kind));
  return slot;
}

// ---- the classes with `baseVal` and `animVal` ----------------------------------------------------------------------------------

// Of each: { slot, base, still }, the last two for values that are objects.
const animated = new WeakMap();
function stateOf(Class, it) {
  const found = animated.get(it);
  if (!found || !(it instanceof Class)) throw new TypeError("Illegal invocation");
  return found;
}

function objectClass(name) {
  const Class = {
    [name]: class {
      constructor(ours) { if (ours !== OURS) refuse(new.target); }
      get baseVal() { return stateOf(Class, this).base; }
      get animVal() { return stateOf(Class, this).still; }
    },
  }[name];
  return Class;
}

// `given` turns what a script assigns into a value.
function plainClass(name, given) {
  const Class = {
    [name]: class {
      constructor(ours) { if (ours !== OURS) refuse(new.target); }
      get baseVal() { const { slot, part } = stateOf(Class, this), value = slot.read(); return part === undefined ? value : value[part]; }
      set baseVal(value) {
        const of = stateOf(Class, this), { slot, part } = of, it = given(setting(Class, "baseVal"), value, of);
        if (part === undefined) return slot.set(it);
        const both = [...slot.read()];
        both[part] = it;
        slot.set(both);
      }
      get animVal() { return this.baseVal; }
    },
  }[name];
  return Class;
}

function wordNumber(place, value, { slot }) {
  const n = value & 0xFFFF, most = wordsFor(slot.element, slot.name)[0].length;
  if (!n) throw new TypeError(`${place}The enumeration value provided is 0, which is not settable.`);
  if (n > most) throw new TypeError(`${place}The enumeration value provided (${n}) is larger than the largest allowed value (${most}).`);
  return n;
}

const SVGAnimatedLength = objectClass("SVGAnimatedLength"), SVGAnimatedAngle = objectClass("SVGAnimatedAngle"), SVGAnimatedRect = objectClass("SVGAnimatedRect");
const SVGAnimatedLengthList = objectClass("SVGAnimatedLengthList"), SVGAnimatedNumberList = objectClass("SVGAnimatedNumberList");
const SVGAnimatedTransformList = objectClass("SVGAnimatedTransformList"), SVGAnimatedPreserveAspectRatio = objectClass("SVGAnimatedPreserveAspectRatio");
const SVGAnimatedNumber = plainClass("SVGAnimatedNumber", float), SVGAnimatedInteger = plainClass("SVGAnimatedInteger", (place, value) => value | 0);
const SVGAnimatedBoolean = plainClass("SVGAnimatedBoolean", (place, value) => !!value), SVGAnimatedString = plainClass("SVGAnimatedString", (place, value) => `${value}`);

// `orientType` is a part of what `orient` says.
class SVGAnimatedEnumeration {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get baseVal() { const { slot } = stateOf(SVGAnimatedEnumeration, this), value = slot.read(); return slot.kind === ORIENT ? value.kind : value; }
  set baseVal(value) {
    const of = stateOf(SVGAnimatedEnumeration, this), { slot } = of, place = setting(SVGAnimatedEnumeration, "baseVal");
    if (slot.kind !== ORIENT) return slot.set(wordNumber(place, value, of));
    const n = value & 0xFFFF;
    if (!n) throw new TypeError(`${place}The enumeration value provided is 0, which is not settable.`);
    if (n > 2) throw new TypeError(`${place}The enumeration value provided (${n}) is larger than the largest allowed value (2).`);
    const old = slot.read();
    slot.set(n === 1 || old.kind !== 2 ? { number: 0, unit: 1, kind: n } : old);
  }
  get animVal() { return this.baseVal; }
}

const ANIMATED = {
  SVGAnimatedLength: [SVGAnimatedLength, LENGTH, SVGLength], SVGAnimatedAngle: [SVGAnimatedAngle, ORIENT, SVGAngle], SVGAnimatedRect: [SVGAnimatedRect, RECT, SVGRect],
  SVGAnimatedPreserveAspectRatio: [SVGAnimatedPreserveAspectRatio, ASPECT, SVGPreserveAspectRatio], SVGAnimatedNumber: [SVGAnimatedNumber, NUMBER],
  SVGAnimatedInteger: [SVGAnimatedInteger, INTEGER], SVGAnimatedBoolean: [SVGAnimatedBoolean, BOOLEAN], SVGAnimatedString: [SVGAnimatedString, STRING],
  SVGAnimatedEnumeration: [SVGAnimatedEnumeration, ENUMERATION], SVGAnimatedLengthList: [SVGAnimatedLengthList, listKind(SVGLengthList), SVGLengthList],
  SVGAnimatedNumberList: [SVGAnimatedNumberList, listKind(SVGNumberList), SVGNumberList],
  SVGAnimatedTransformList: [SVGAnimatedTransformList, listKind(SVGTransformList), SVGTransformList],
  SVGPointList: [null, listKind(SVGPointList), SVGPointList], SVGStringList: [null, listKind(SVGStringList), SVGStringList],
};

// Members that aren't called as their attribute.
const RENAMED = { className: "class", in1: "in", orientType: "orient", orientAngle: "orient", animatedPoints: "points" };

// What a member of an element is, always the same object for one element.
const made = new WeakMap();
function attributeOf(element, member, type) {
  let its = made.get(element);
  if (!its) made.set(element, its = new Map());
  let it = its.get(member);
  if (it) return it;
  let [Class, kind, Value] = ANIMATED[type], name = RENAMED[member] ?? member, part;
  const pair = /^(\w+)([XY])$/.exec(member);
  if (pair && pair[1] in PAIRS) {
    name = pair[1];
    kind = PAIR;
    part = +(pair[2] === "Y");
  } else if (member === "textLength") kind = TEXT_LENGTH;
  else if (member === "href") kind = HREF;
  else if (name === "orient") kind = ORIENT;
  const slot = slotOf(element, name, kind);
  const valueView = (still) => (kind.isList ? makeList(Value, slot, still) : view(Value, null, slot, still));
  if (!Class) it = valueView(member === "animatedPoints");
  else animated.set(it = new Class(OURS), { slot, part, base: Value && valueView(false), still: Value && valueView(true) });
  its.set(member, it);
  return it;
}

// ---- geometry ------------------------------------------------------------------------------------------------------------------

const rect = ([x, y, width, height]) => view(SVGRect, { x: fround(x), y: fround(y), width: fround(width), height: fround(height) });
const point = (x, y) => view(SVGPoint, { x: fround(x), y: fround(y) });

const geometry = {
  getBBox() { return rect(internals.svgBox(this) ?? [0, 0, 0, 0]); },
  getCTM() { return matrix(internals.svgMatrix(this, false)); },
  getScreenCTM() { return matrix(internals.svgMatrix(this, true)); },
  getTotalLength() { return totalLength(this, "getTotalLength"); },
  getPointAtLength(distance) {
    const place = "Failed to execute 'getPointAtLength' on 'SVGGeometryElement': ";
    const at = float(place, distance);
    totalLength(this, "getPointAtLength");
    const found = internals.svgPointAt(this, at);
    if (!found) fail("InvalidStateError", `${place}The element's path is empty.`);
    return point(...found);
  },
  isPointInFill(given) { return internals.svgHolds(this, ...pointOf("isPointInFill", given), false); },
  isPointInStroke(given) { return internals.svgHolds(this, ...pointOf("isPointInStroke", given), true); },
};

function totalLength(element, method) {
  const length = internals.svgLengthOf(element);
  if (length === null) fail("InvalidStateError", `Failed to execute '${method}' on 'SVGGeometryElement': This element is non-rendered element.`);
  return length;
}

function pointOf(method, given, type = "SVGGeometryElement") {
  if (given === undefined || given === null) return [0, 0];
  const place = `Failed to execute '${method}' on '${type}': `;
  if (typeof given !== "object" && typeof given !== "function") throw new TypeError(`${place}The provided value is not of type 'DOMPointInit'.`);
  const { x = 0, y = 0 } = given;
  return [+x, +y];
}

// ---- texts ---------------------------------------------------------------------------------------------------------------------

// The numbers of a character: internals.svgCharacters.
const SIZE = 12;
const widthOf = (element) => { const all = internals.svgCharacters(element); return all.length ? lengthOfPart(all, 0, all.length / SIZE) : 0; };

// Characters that follow each other in a piece are measured together: their ends are rounded, so the sum would be too long.
function lengthOfPart(all, from, to) {
  let sum = 0;
  for (let i = from, next; i < to; i = next) {
    next = i + 1;
    while (next < to && all[next * SIZE + 9] === all[i * SIZE + 9]) next++;
    sum += all[(next - 1) * SIZE + 11] - all[i * SIZE + 10];
  }
  return sum;
}

function character(element, method, given) {
  const all = internals.svgCharacters(element), i = given >>> 0;
  inText(method, i, all.length / SIZE);
  return all.slice(i * SIZE, i * SIZE + SIZE);
}

function inText(method, index, count) {
  if (index < count) return;
  fail("IndexSizeError", `Failed to execute '${method}' on 'SVGTextContentElement': The charnum provided (${index}) is greater than ${index === count ? "or equal to " : ""}the maximum bound (${count}).`);
}

const texts = {
  getNumberOfChars() { return internals.svgCharacters(this).length / SIZE; },
  getComputedTextLength() { return fround(widthOf(this)); },
  getSubStringLength(charnum, nchars) {
    const all = internals.svgCharacters(this), count = all.length / SIZE, from = charnum >>> 0;
    inText("getSubStringLength", from, count);
    return fround(lengthOfPart(all, from, Math.min(from + (nchars >>> 0), count)));
  },
  getStartPositionOfChar(charnum) { const [x, y] = character(this, "getStartPositionOfChar", charnum); return point(x, y); },
  getEndPositionOfChar(charnum) { const [, , x, y] = character(this, "getEndPositionOfChar", charnum); return point(x, y); },
  getExtentOfChar(charnum) { return rect(character(this, "getExtentOfChar", charnum).slice(4, 8)); },
  getRotationOfChar(charnum) { return character(this, "getRotationOfChar", charnum)[8]; },
  getCharNumAtPosition(given) {
    const [x, y] = pointOf("getCharNumAtPosition", given, "SVGTextContentElement"), all = internals.svgCharacters(this);
    for (let i = all.length - SIZE; i >= 0; i -= SIZE) {
      const [left, top, width, height] = all.slice(i + 4, i + 8);
      if (x >= left && y >= top && x <= left + width && y <= top + height) return i / SIZE;
    }
    return -1;
  },
  selectSubString(charnum, nchars) {
    const from = charnum >>> 0;
    inText("selectSubString", from, internals.svgCharacters(this).length / SIZE);
    internals.svgSelect(this, from, nchars >>> 0);
  },
};

// ---- the root ------------------------------------------------------------------------------------------------------------------

// What scripts set and nobody shows: zoom and place of a drawing, and its clock.
const roots = new WeakMap();
function rootOf(element) {
  let its = roots.get(element);
  if (!its) roots.set(element, its = { scale: 1, moved: view(SVGPoint, { x: 0, y: 0 }), zoomAndPan: 2, paused: null, from: 0 });
  return its;
}

// What the lists tell of; asked for by itself, a group counts too.
const SHOWN = new Set(["path", "rect", "circle", "ellipse", "line", "polyline", "polygon", "image", "text", "use", "foreignObject"]);

// Whether an element reaches into an area, or is all in it. The area is one of the svg's own box, not of its `viewBox`.
function compare(root, element, area, whole) {
  const box = internals.svgBox(element);
  if (!box) return false;
  const [x, y, width, height] = box, inner = matrixOf(internals.svgMatrix(root, false));
  const at = inner.multiply(matrixOf(internals.svgMatrix(root, true)).inverse()).multiply(matrixOf(internals.svgMatrix(element, true)));
  const xs = [], ys = [];
  for (const [px, py] of [[x, y], [x + width, y], [x, y + height], [x + width, y + height]]) {
    xs.push(at.a * px + at.c * py + at.e);
    ys.push(at.b * px + at.d * py + at.f);
  }
  const left = Math.min(...xs), right = Math.max(...xs), top = Math.min(...ys), bottom = Math.max(...ys);
  if (whole) return left >= area.x && top >= area.y && right <= area.x + area.width && bottom <= area.y + area.height;
  return left < area.x + area.width && right > area.x && top < area.y + area.height && bottom > area.y;
}
const matrixOf = (values) => new window.DOMMatrix(values);

function areaOf(method, at, given) {
  if (!(given instanceof SVGRect)) throw new TypeError(`Failed to execute '${method}' on 'SVGSVGElement': parameter ${at} is not of type 'SVGRect'.`);
  const { x, y, width, height } = given;
  return { x, y, width, height };
}

function within(root, method, given, reference, whole) {
  const area = areaOf(method, 1, given), out = [];
  for (const element of root.querySelectorAll("*")) {
    if (reference && !(reference !== element && reference.contains(element))) continue;
    if (SHOWN.has(element.localName) && compare(root, element, area, whole)) out.push(element);
  }
  return internals.nodeList(...out);
}

function elementOf(method, given) {
  if (!(given instanceof window.SVGElement)) throw new TypeError(`Failed to execute '${method}' on 'SVGSVGElement': parameter 1 is not of type 'SVGElement'.`);
  return given;
}

const root = {
  get currentScale() { return rootOf(this).scale; },
  set currentScale(value) { rootOf(this).scale = float("Failed to set the 'currentScale' property on 'SVGSVGElement': ", value); },
  get currentTranslate() { return rootOf(this).moved; },
  get zoomAndPan() { return rootOf(this).zoomAndPan; },
  set zoomAndPan(value) { const n = value & 0xFFFF; if (n === 1 || n === 2) rootOf(this).zoomAndPan = n; },
  getIntersectionList(area, reference) { return within(this, "getIntersectionList", area, reference, false); },
  getEnclosureList(area, reference) { return within(this, "getEnclosureList", area, reference, true); },
  checkIntersection(element, area) { return compare(this, elementOf("checkIntersection", element), areaOf("checkIntersection", 2, area), false); },
  checkEnclosure(element, area) { return compare(this, elementOf("checkEnclosure", element), areaOf("checkEnclosure", 2, area), true); },
  deselectAll() { getSelection()?.removeAllRanges(); },
  createSVGNumber: () => view(SVGNumber, { value: 0 }),
  createSVGLength: () => view(SVGLength, { number: 0, unit: "" }),
  createSVGAngle: () => view(SVGAngle, { number: 0, unit: 1, kind: 2 }),
  createSVGPoint: () => view(SVGPoint, { x: 0, y: 0 }),
  createSVGMatrix: () => matrix([1, 0, 0, 1, 0, 0]),
  createSVGRect: () => view(SVGRect, { x: 0, y: 0, width: 0, height: 0 }),
  createSVGTransform: () => view(SVGTransform, plainTransform()),
  createSVGTransformFromMatrix(given) {
    const place = "Failed to execute 'createSVGTransformFromMatrix' on 'SVGSVGElement': ";
    need(place, 1, arguments.length);
    return view(SVGTransform, fromMatrix(place, given));
  },
  getElementById(id) { return querySelector.call(this, `#${CSS.escape(`${id}`)}`); },
  suspendRedraw: () => 1,
  unsuspendRedraw() {},
  unsuspendRedrawAll() {},
  forceRedraw() {},
  animationsPaused() { return rootOf(this).paused !== null; },
  pauseAnimations() { const its = rootOf(this); its.paused ??= root.getCurrentTime.call(this); },
  unpauseAnimations() { const its = rootOf(this), at = its.paused; if (at !== null) { its.paused = null; its.from = internals.now() / 1000 - at; } },
  getCurrentTime() { const { paused, from } = rootOf(this); return fround(paused ?? internals.now() / 1000 - from); },
  setCurrentTime(seconds) {
    const its = rootOf(this), at = float("Failed to execute 'setCurrentTime' on 'SVGSVGElement': ", seconds);
    if (its.paused === null) its.from = internals.now() / 1000 - at;
    else its.paused = at;
  },
};

// What gives percentages a size.
const VIEWPORTS = new Set(["svg", "symbol", "foreignObject", "image"]);
function viewportOf(element, farthest) {
  let found = null;
  for (let at = element.parentElement; at instanceof window.SVGElement && (farthest || !found); at = at.parentElement) if (VIEWPORTS.has(at.localName)) found = at;
  return found;
}
const inside = {
  get ownerSVGElement() {
    let at = this.parentElement;
    while (at && !(at instanceof window.SVGSVGElement)) at = at.parentElement;
    return at;
  },
  get viewportElement() { return viewportOf(this); },
  get nearestViewportElement() { return viewportOf(this); },
  get farthestViewportElement() { return viewportOf(this, true); },
};
Object.defineProperties(geometry, Object.getOwnPropertyDescriptors(inside));

const marker = {
  setOrientToAuto() { slotOf(this, "orient", ORIENT).set({ number: 0, unit: 1, kind: 1 }); },
  setOrientToAngle(angle) {
    const given = argument(SVGAngle, "Failed to execute 'setOrientToAngle' on 'SVGMarkerElement': ", angle);
    const { unitType: unit, valueInSpecifiedUnits: number } = given;
    slotOf(this, "orient", ORIENT).set({ number, unit, kind: 2 });
  },
};

// Nothing animates: no animation has begun.
const animations = {
  get targetElement() {
    const id = (textOf(this, "href") ?? getAttributeNS.call(this, XLINK, "href"))?.replace(/^#/, "");
    return id ? document.getElementById(id) : this.parentElement;
  },
  getStartTime() { fail("InvalidStateError", "Failed to execute 'getStartTime' on 'SVGAnimationElement': No current interval."); },
  getCurrentTime() { const { ownerSVGElement: its } = this; return its ? its.getCurrentTime() : 0; },
  getSimpleDuration() { fail("NotSupportedError", "Failed to execute 'getSimpleDuration' on 'SVGAnimationElement': No simple duration defined."); },
  beginElement() {}, beginElementAt() {}, endElement() {}, endElementAt() {},
};

const METHODS = {
  SVGElement: inside,
  SVGGraphicsElement: geometry, SVGGeometryElement: geometry, SVGTextContentElement: texts, SVGSVGElement: root, SVGViewElement: root, SVGMarkerElement: marker,
  SVGAnimationElement: animations,
};

// `rect.x` is asked as `SVGRectElement.x SVGAnimatedLength`, a setter as `set SVGSVGElement.currentScale float`.
const members = new Map();
function memberOf(asked) {
  let its = members.get(asked);
  if (its) return its;
  const [, set, holder, name, type] = /^(set )?(\w+)\.(\w+) ?(.*)$/.exec(asked);
  if (type in ANIMATED) its = function () { return attributeOf(this, name, type); };
  else {
    const found = Object.getOwnPropertyDescriptor(METHODS[holder] ?? {}, name);
    its = found && (set ? found.set : found.get ?? found.value);
    if (!its) throw new TypeError(`blinkrun: lib/svg.js has no ${asked}`);
  }
  members.set(asked, its);
  return its;
}

class SVGUnitTypes {
  constructor() { refuse(new.target); }
}

const classes = Object.values(ANIMATED).map(([Class]) => Class).filter(Boolean);
expose(...classes, SVGUnitTypes);
constants(SVGUnitTypes, "SVG_UNIT_TYPE_", "UNKNOWN", "USERSPACEONUSE", "OBJECTBOUNDINGBOX");

return {
  memberOf, SVGUnitTypes, SVGNumber, SVGRect, SVGPoint, SVGMatrix, SVGTransform, SVGLength, SVGAngle, SVGPreserveAspectRatio,
  ...Object.fromEntries(classes.map((Class) => [Class.name, Class])), SVGPointList, SVGStringList, SVGTransformList, SVGLengthList, SVGNumberList,
};
