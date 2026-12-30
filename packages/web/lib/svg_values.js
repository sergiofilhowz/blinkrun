// The values of SVG's DOM: numbers, points, rects, matrices, transforms, lengths, angles. An object of these classes is a view of a
// value (`target`), of which several may exist. A value that belongs to an attribute has a `slot`, which writes the attribute again
// after a change (lib/svg.js).
const { expose, refuse, need, float, double } = library("shape.js");
const { DOMException } = window;
const { fround, PI, sin, cos, tan, atan2 } = Math;

const OURS = Symbol();
// Of every view: { target, slot, still }; `still` for what scripts can't change.
const views = new WeakMap();

const fail = (name, message) => { throw new DOMException(message, name); };
const setting = (Class, name) => `Failed to set the '${name}' property on '${Class.name}': `;
const running = (Class, name) => `Failed to execute '${name}' on '${Class.name}': `;

function view(Class, target, slot = null, still = false) {
  const it = new Class(OURS);
  views.set(it, { target, slot, still });
  return it;
}

function viewOf(Class, it) {
  const found = views.get(it);
  if (!found || !(it instanceof Class)) throw new TypeError("Illegal invocation");
  return found;
}

// The value of a view. The one value of an attribute is read again when the attribute has changed.
const read = (Class, it) => { const of = viewOf(Class, it); return of.target ?? of.slot.read(); };

// Before a change.
function open(Class, it, place) {
  const of = viewOf(Class, it);
  if (of.still) fail("NoModificationAllowedError", `${place}This object is read-only.`);
  of.slot?.read();
  return of;
}

function argument(Class, place, value) {
  if (!(value instanceof Class) || !views.has(value)) throw new TypeError(`${place}parameter 1 is not of type '${Class.name}'.`);
  return value;
}

// Attributes with six digits, as Blink writes them for all but lengths.
function short(n) {
  n = fround(n) + 0;
  const text = n.toPrecision(6);
  if (text.includes("e")) return text;
  return text.includes(".") ? text.replace(/\.?0+$/, "") : text;
}

// As CSS writes them: like `%g`.
function cssNumber(n) {
  n = fround(n) + 0;
  if (n === 0) return "0";
  const [digits, power] = n.toExponential(5).split("e");
  if (power >= -4 && power < 6) return short(n);
  return `${digits.replace(/\.?0+$/, "")}e${power[0]}${power.slice(1).padStart(2, "0")}`;
}

// Defines plain numbers of a value as attributes of its class.
function numbers(Class, ...names) {
  for (const name of names) {
    const { get, set } = Object.getOwnPropertyDescriptor({
      get [name]() { return read(Class, this)[name]; },
      set [name](value) {
        const place = setting(Class, name);
        const n = float(place, value), of = open(Class, this, place);
        (of.target ?? of.slot.value)[name] = n;
        of.slot?.write();
      },
    }, name);
    Object.defineProperty(Class.prototype, name, { get, set, enumerable: true, configurable: true });
  }
}

class SVGNumber {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
}
numbers(SVGNumber, "value");

class SVGRect {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
}
numbers(SVGRect, "x", "y", "width", "height");

class SVGPoint {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  matrixTransform(matrix) {
    const place = running(SVGPoint, "matrixTransform");
    need(place, 1, arguments.length);
    const [a, b, c, d, e, f] = matrixOf(argument(SVGMatrix, place, matrix)), { x, y } = read(SVGPoint, this);
    return view(SVGPoint, { x: fround(x * a + y * c + e), y: fround(x * b + y * d + f) });
  }
}
numbers(SVGPoint, "x", "y");

// ---- matrices ----------------------------------------------------------------------------------------------------------------

// First `n`, then `m`.
const times = (m, n) => [
  m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3],
  m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5],
];
const spun = (degrees) => { const a = degrees * PI / 180; return [cos(a), sin(a), -sin(a), cos(a), 0, 0]; };
const slope = (degrees) => tan(degrees * PI / 180);

// The matrix of a transform is the transform's own list of numbers: to change it makes the transform a plain matrix.
class SVGMatrix {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  flipX() { return matrix(times(matrixOf(this), [-1, 0, 0, 1, 0, 0])); }
  flipY() { return matrix(times(matrixOf(this), [1, 0, 0, -1, 0, 0])); }
  inverse() {
    const [a, b, c, d, e, f] = matrixOf(this), size = a * d - b * c;
    if (!size) fail("InvalidStateError", `${running(SVGMatrix, "inverse")}The matrix is not invertible.`);
    return matrix([d / size, -b / size, -c / size, a / size, (c * f - d * e) / size, (b * e - a * f) / size].map((n) => n + 0));
  }
  multiply(secondMatrix) {
    const place = running(SVGMatrix, "multiply");
    need(place, 1, arguments.length);
    return matrix(times(matrixOf(this), matrixOf(argument(SVGMatrix, place, secondMatrix))));
  }
  rotate(angle) {
    const place = running(SVGMatrix, "rotate");
    need(place, 1, arguments.length);
    return matrix(times(matrixOf(this), spun(float(place, angle))));
  }
  rotateFromVector(x, y) {
    const place = running(SVGMatrix, "rotateFromVector");
    need(place, 2, arguments.length);
    const to = float(place, x), down = float(place, y);
    if (!to || !down) fail("InvalidAccessError", `${place}Arguments cannot be zero.`);
    return matrix(times(matrixOf(this), spun(atan2(down, to) * 180 / PI)));
  }
  scale(scaleFactor) {
    const place = running(SVGMatrix, "scale");
    need(place, 1, arguments.length);
    const by = float(place, scaleFactor);
    return matrix(times(matrixOf(this), [by, 0, 0, by, 0, 0]));
  }
  scaleNonUniform(scaleFactorX, scaleFactorY) {
    const place = running(SVGMatrix, "scaleNonUniform");
    need(place, 2, arguments.length);
    return matrix(times(matrixOf(this), [float(place, scaleFactorX), 0, 0, float(place, scaleFactorY), 0, 0]));
  }
  skewX(angle) {
    const place = running(SVGMatrix, "skewX");
    need(place, 1, arguments.length);
    return matrix(times(matrixOf(this), [1, 0, slope(float(place, angle)), 1, 0, 0]));
  }
  skewY(angle) {
    const place = running(SVGMatrix, "skewY");
    need(place, 1, arguments.length);
    return matrix(times(matrixOf(this), [1, slope(float(place, angle)), 0, 1, 0, 0]));
  }
  translate(x, y) {
    const place = running(SVGMatrix, "translate");
    need(place, 2, arguments.length);
    return matrix(times(matrixOf(this), [1, 0, 0, 1, float(place, x), float(place, y)]));
  }
}
["a", "b", "c", "d", "e", "f"].forEach((name, i) => {
  const { get, set } = Object.getOwnPropertyDescriptor({
    get [name]() { return matrixOf(this)[i]; },
    set [name](value) {
      const place = setting(SVGMatrix, name);
      const n = double(place, value), of = open(SVGMatrix, this, place);
      of.target.m[i] = n;
      of.target.type = 1;
      of.target.angle = 0;
      of.slot?.write();
    },
  }, name);
  Object.defineProperty(SVGMatrix.prototype, name, { get, set, enumerable: true, configurable: true });
});

const matrixOf = (it) => viewOf(SVGMatrix, it).target.m;
const matrix = (m) => view(SVGMatrix, { m });

// ---- transforms --------------------------------------------------------------------------------------------------------------

const plainTransform = () => ({ type: 1, angle: 0, m: [1, 0, 0, 1, 0, 0] });

// What each kind of transform makes of its numbers, by its name in attributes.
const TRANSFORMS = {
  matrix: { counts: [6], make: (m) => ({ type: 1, angle: 0, m }) },
  translate: { counts: [1, 2], make: ([x, y = 0]) => ({ type: 2, angle: 0, m: [1, 0, 0, 1, x, y] }) },
  scale: { counts: [1, 2], make: ([x, y = x]) => ({ type: 3, angle: 0, m: [x, 0, 0, y, 0, 0] }) },
  rotate: { counts: [1, 3], make: ([angle, x = 0, y = 0]) => ({ type: 4, angle, m: times(times([1, 0, 0, 1, x, y], spun(angle)), [1, 0, 0, 1, -x, -y]) }) },
  skewX: { counts: [1], make: ([angle]) => ({ type: 5, angle, m: [1, 0, slope(angle), 1, 0, 0] }) },
  skewY: { counts: [1], make: ([angle]) => ({ type: 6, angle, m: [1, slope(angle), 0, 1, 0, 0] }) },
};

// Blink finds the centre again from the matrix, with what that costs in digits.
function centre({ angle, m: [, , , , e, f] }) {
  const a = angle * PI / 180, s = sin(a), left = 1 - cos(a);
  if (!left) return [e, f];
  return [(e * left - f * s) / left / 2, (f * left / s + e) * s / left / 2];
}

function transformText(it) {
  const { type, angle, m } = it;
  const write = (name, ...numbers) => `${name}(${numbers.map(short).join(" ")})`;
  switch (type) {
    case 2: return write("translate", m[4], m[5]);
    case 3: return write("scale", m[0], m[3]);
    case 4: return m[4] || m[5] ? write("rotate", angle, ...centre(it)) : write("rotate", angle);
    case 5: return write("skewX", angle);
    case 6: return write("skewY", angle);
  }
  return write("matrix", ...m);
}

const NUMBER = /[ \t\n\r\f]*([+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?)[ \t\n\r\f]*(,?)/iy;
const NAME = /[ \t\n\r\f]*(matrix|translate|scale|rotate|skewX|skewY)[ \t\n\r\f]*\(/y;
const BETWEEN = /[ \t\n\r\f]*,?/y;

// A list of transforms as it is written; one that is wrong anywhere is empty.
function transformsOf(text) {
  const out = [];
  let at = 0;
  while (/[^ \t\n\r\f]/.test(text.slice(at))) {
    NAME.lastIndex = at;
    const name = NAME.exec(text);
    if (!name) return [];
    at = NAME.lastIndex;
    const numbers = [];
    let more = false;
    for (;;) {
      NUMBER.lastIndex = at;
      const n = NUMBER.exec(text);
      if (!n) break;
      numbers.push(fround(n[1]));
      more = n[2] === ",";
      at = NUMBER.lastIndex;
    }
    const { counts, make } = TRANSFORMS[name[1]];
    if (more || text[at] !== ")" || !counts.includes(numbers.length)) return [];
    out.push(make(numbers));
    BETWEEN.lastIndex = at + 1;
    const between = BETWEEN.exec(text);
    at = BETWEEN.lastIndex;
    if (between[0].includes(",") && !/[^ \t\n\r\f]/.test(text.slice(at))) return [];
  }
  return out;
}

const transformMatrices = new WeakMap();

function become(it, name, method, numbers) {
  const of = open(SVGTransform, it, running(SVGTransform, method));
  const { type, angle, m } = TRANSFORMS[name].make(numbers);
  // The matrix keeps its object.
  of.target.type = type;
  of.target.angle = angle;
  m.forEach((n, i) => { of.target.m[i] = n; });
  of.slot?.write();
}

class SVGTransform {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get type() { return read(SVGTransform, this).type; }
  get matrix() {
    let its = transformMatrices.get(this);
    const { target, slot, still } = viewOf(SVGTransform, this);
    if (!its) transformMatrices.set(this, its = view(SVGMatrix, target, slot, still));
    return its;
  }
  get angle() { return read(SVGTransform, this).angle; }
  setMatrix(matrix) {
    const place = running(SVGTransform, "setMatrix");
    need(place, 1, arguments.length);
    become(this, "matrix", "setMatrix", [...matrixOf(argument(SVGMatrix, place, matrix))]);
  }
  setTranslate(tx, ty) {
    const place = running(SVGTransform, "setTranslate");
    need(place, 2, arguments.length);
    become(this, "translate", "setTranslate", [float(place, tx), float(place, ty)]);
  }
  setScale(sx, sy) {
    const place = running(SVGTransform, "setScale");
    need(place, 2, arguments.length);
    become(this, "scale", "setScale", [float(place, sx), float(place, sy)]);
  }
  setRotate(angle, cx, cy) {
    const place = running(SVGTransform, "setRotate");
    need(place, 3, arguments.length);
    become(this, "rotate", "setRotate", [float(place, angle), float(place, cx), float(place, cy)]);
  }
  setSkewX(angle) {
    const place = running(SVGTransform, "setSkewX");
    need(place, 1, arguments.length);
    become(this, "skewX", "setSkewX", [float(place, angle)]);
  }
  setSkewY(angle) {
    const place = running(SVGTransform, "setSkewY");
    need(place, 1, arguments.length);
    become(this, "skewY", "setSkewY", [float(place, angle)]);
  }
}

const fromMatrix = (place, given) => ({ type: 1, angle: 0, m: [...matrixOf(argument(SVGMatrix, place, given))] });

// ---- lengths -----------------------------------------------------------------------------------------------------------------

// By the numbers that scripts know; other units of CSS have none.
const UNITS = ["", "", "%", "em", "ex", "px", "cm", "mm", "in", "pt", "pc"];
const PX = { "": 1, px: 1, cm: 96 / 2.54, mm: 96 / 25.4, in: 96, pt: 4 / 3, pc: 16 };
const LENGTH = /^[ \t\n\r\f]*([+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?)([a-z]*|%)[ \t\n\r\f]*$/i;

// A length is `{ number, unit }`, or `{ css }` for what has to be computed; `measured` is one that no attribute gives. Null for none.
function lengthOf(text) {
  const plain = LENGTH.exec(text);
  if (plain) {
    const unit = plain[2].toLowerCase();
    if (unit in PX || UNITS.includes(unit) || internals.lengthText(`1${unit}`)) return { number: fround(plain[1]), unit };
    return null;
  }
  const css = internals.lengthText(text);
  return css === null ? null : { css };
}

const lengthText = (it) => it.css ?? `${cssNumber(it.number)}${it.unit}`;

// How many px one of a unit is where the length stands.
function pxOf(text, of, place) {
  const px = of.slot ? internals.svgLength(of.slot.element, text, of.slot.along ?? "") : null;
  if (px === null) fail("NotSupportedError", `${place}Could not resolve relative length.`);
  return px;
}
const unitPx = (unit, of, place) => PX[unit] ?? pxOf(`1${unit}`, of, place);

// The longest that lengths of CSS get.
const MOST = 33554428;
function lengthPx({ css, unit, number }, of, place) {
  if (!css && !unit) return number;
  return fround(Math.max(-MOST, Math.min(MOST, css ? pxOf(css, of, place) : number * unitPx(unit, of, place))));
}

// Gives a length another number and unit, in place: views stay views of it.
function setLength(it, number, unit) {
  delete it.css;
  delete it.measured;
  it.number = fround(number);
  it.unit = unit;
}

class SVGLength {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get unitType() {
    const { css, unit, measured } = read(SVGLength, this);
    if (css || measured) return 0;
    return unit ? Math.max(UNITS.indexOf(unit), 0) : 1;
  }
  get value() {
    const it = read(SVGLength, this);
    return lengthPx(it, viewOf(SVGLength, this), `Failed to read the 'value' property from 'SVGLength': `);
  }
  set value(value) {
    const place = setting(SVGLength, "value");
    const px = float(place, value), of = open(SVGLength, this, place), it = of.target ?? of.slot.value;
    if (it.css) setLength(it, px, "");
    else setLength(it, px / unitPx(it.unit, of, place), it.unit);
    of.slot?.write();
  }
  get valueInSpecifiedUnits() { return read(SVGLength, this).number ?? 0; }
  set valueInSpecifiedUnits(value) {
    const place = setting(SVGLength, "valueInSpecifiedUnits");
    const n = float(place, value), of = open(SVGLength, this, place), it = of.target ?? of.slot.value;
    setLength(it, n, it.css ? "" : it.unit);
    of.slot?.write();
  }
  get valueAsString() { return lengthText(read(SVGLength, this)); }
  set valueAsString(value) {
    const place = setting(SVGLength, "valueAsString");
    const text = `${value}`, of = open(SVGLength, this, place), found = lengthOf(text);
    if (!found) fail("SyntaxError", `${place}The value provided ('${text}') is invalid.`);
    const it = of.target ?? of.slot.value;
    for (const key in it) delete it[key];
    Object.assign(it, found);
    of.slot?.write();
  }
  convertToSpecifiedUnits(unitType) {
    const place = running(SVGLength, "convertToSpecifiedUnits");
    need(place, 1, arguments.length);
    const unit = unitType & 0xFFFF, of = open(SVGLength, this, place);
    if (!unit || unit >= UNITS.length) fail("NotSupportedError", `${place}Cannot convert to unknown or invalid units (${unit}).`);
    const it = of.target ?? of.slot.value;
    setLength(it, lengthPx(it, of, place) / unitPx(UNITS[unit], of, place), UNITS[unit]);
    of.slot?.write();
  }
  newValueSpecifiedUnits(unitType, valueInSpecifiedUnits) {
    const place = running(SVGLength, "newValueSpecifiedUnits");
    need(place, 2, arguments.length);
    const unit = unitType & 0xFFFF, n = float(place, valueInSpecifiedUnits), of = open(SVGLength, this, place);
    if (!unit || unit >= UNITS.length) fail("NotSupportedError", `${place}Cannot set value with unknown or invalid units (${unit}).`);
    setLength(of.target ?? of.slot.value, n, UNITS[unit]);
    of.slot?.write();
  }
}

// ---- angles ------------------------------------------------------------------------------------------------------------------

const TURNS = [0, 1, 1, 180 / PI, 0.9];
const TURN_UNITS = ["", "", "deg", "rad", "grad"];
const ANGLE = /^([+-]?(?:\d+(?:\.\d+)?|\.\d+)(?:e[+-]?\d+)?)(deg|rad|grad)?$/;

// `{ number, unit, kind }`: the kinds are those of `orientType`, 0 for `auto-start-reverse`.
function angleOf(text) {
  if (text === "auto") return { number: 0, unit: 1, kind: 1 };
  if (text === "auto-start-reverse") return { number: 0, unit: 1, kind: 0 };
  const found = ANGLE.exec(text);
  return found && { number: fround(found[1]), unit: found[2] ? TURN_UNITS.indexOf(found[2]) : 1, kind: 2 };
}
const angleText = ({ number, unit, kind }) => (kind === 1 ? "auto" : kind ? `${short(number)}${TURN_UNITS[unit]}` : "auto-start-reverse");

function setAngle(it, number, unit) {
  it.number = fround(number);
  it.unit = unit;
  it.kind = 2;
}

class SVGAngle {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get unitType() { return read(SVGAngle, this).unit; }
  get value() { const { number, unit } = read(SVGAngle, this); return fround(number * TURNS[unit]); }
  set value(value) {
    const place = setting(SVGAngle, "value");
    const n = float(place, value), of = open(SVGAngle, this, place), it = of.target ?? of.slot.value;
    setAngle(it, n / TURNS[it.unit], it.unit);
    of.slot?.write();
  }
  get valueInSpecifiedUnits() { return read(SVGAngle, this).number; }
  set valueInSpecifiedUnits(value) {
    const place = setting(SVGAngle, "valueInSpecifiedUnits");
    const n = float(place, value), of = open(SVGAngle, this, place), it = of.target ?? of.slot.value;
    setAngle(it, n, it.unit);
    of.slot?.write();
  }
  get valueAsString() { const { number, unit } = read(SVGAngle, this); return `${short(number)}${TURN_UNITS[unit]}`; }
  set valueAsString(value) {
    const place = setting(SVGAngle, "valueAsString");
    const text = `${value}`, of = open(SVGAngle, this, place), found = text ? angleOf(text) : { number: 0, unit: 1, kind: 2 };
    if (!found) fail("SyntaxError", `${place}The value provided ('${text}') is invalid.`);
    Object.assign(of.target ?? of.slot.value, found);
    of.slot?.write();
  }
  convertToSpecifiedUnits(unitType) {
    const place = running(SVGAngle, "convertToSpecifiedUnits");
    need(place, 1, arguments.length);
    const unit = unitType & 0xFFFF, of = open(SVGAngle, this, place), it = of.target ?? of.slot.value;
    if (!unit || unit > 4) fail("NotSupportedError", `${place}Cannot convert to unknown or invalid units (${unit}).`);
    if (unit !== it.unit) setAngle(it, fround(it.number * TURNS[it.unit]) / TURNS[unit], unit);
    of.slot?.write();
  }
  newValueSpecifiedUnits(unitType, valueInSpecifiedUnits) {
    const place = running(SVGAngle, "newValueSpecifiedUnits");
    need(place, 2, arguments.length);
    const unit = unitType & 0xFFFF, n = float(place, valueInSpecifiedUnits), of = open(SVGAngle, this, place);
    if (!unit || unit > 4) fail("NotSupportedError", `${place}Cannot set value with unknown or invalid units (${unit}).`);
    setAngle(of.target ?? of.slot.value, n, unit);
    of.slot?.write();
  }
}

// ---- how a picture sits in its frame -------------------------------------------------------------------------------------------

const ALIGNS = ["", "none", "xMinYMin", "xMidYMin", "xMaxYMin", "xMinYMid", "xMidYMid", "xMaxYMid", "xMinYMax", "xMidYMax", "xMaxYMax"];
const ASPECT = /^[ \t\n\r\f]*(\w+)(?:[ \t\n\r\f]+(meet|slice))?[ \t\n\r\f]*$/;

function aspectOf(text) {
  const found = ASPECT.exec(text ?? ""), align = found ? ALIGNS.indexOf(found[1]) : 0;
  return align > 0 ? { align, slice: found[2] === "slice" ? 2 : 1 } : { align: 6, slice: 1 };
}
// A `none` that was read leaves out what it doesn't use, one that was set doesn't.
const aspectText = ({ align, slice }) => `${ALIGNS[align]} ${slice === 2 ? "slice" : "meet"}`;

class SVGPreserveAspectRatio {
  constructor(ours) { if (ours !== OURS) refuse(new.target); }
  get align() { return read(SVGPreserveAspectRatio, this).align; }
  set align(value) { setAspect(this, "align", "align", "alignment", 10, value); }
  get meetOrSlice() { return read(SVGPreserveAspectRatio, this).slice; }
  set meetOrSlice(value) { setAspect(this, "meetOrSlice", "slice", "meetOrSlice", 2, value); }
}

function setAspect(it, name, field, called, most, value) {
  const place = setting(SVGPreserveAspectRatio, name);
  const n = value & 0xFFFF, of = open(SVGPreserveAspectRatio, it, place);
  if (!n || n > most) fail("NotSupportedError", `${place}The ${called} provided is invalid.`);
  (of.target ?? of.slot.value)[field] = n;
  of.slot?.write();
}

// ---- constants -----------------------------------------------------------------------------------------------------------------

function constants(Class, start, ...names) {
  names.forEach((name, i) => {
    for (const holder of [Class, Class.prototype]) Object.defineProperty(holder, start + name, { value: i, enumerable: true });
  });
}

expose(SVGNumber, SVGRect, SVGPoint, SVGMatrix, SVGTransform, SVGLength, SVGAngle, SVGPreserveAspectRatio);
constants(SVGTransform, "SVG_TRANSFORM_", "UNKNOWN", "MATRIX", "TRANSLATE", "SCALE", "ROTATE", "SKEWX", "SKEWY");
constants(SVGLength, "SVG_LENGTHTYPE_", "UNKNOWN", "NUMBER", "PERCENTAGE", "EMS", "EXS", "PX", "CM", "MM", "IN", "PT", "PC");
constants(SVGAngle, "SVG_ANGLETYPE_", "UNKNOWN", "UNSPECIFIED", "DEG", "RAD", "GRAD");
constants(SVGPreserveAspectRatio, "SVG_PRESERVEASPECTRATIO_", "UNKNOWN", "NONE", "XMINYMIN", "XMIDYMIN", "XMAXYMIN", "XMINYMID", "XMIDYMID", "XMAXYMID", "XMINYMAX", "XMIDYMAX", "XMAXYMAX");
constants(SVGPreserveAspectRatio, "SVG_MEETORSLICE_", "UNKNOWN", "MEET", "SLICE");

return {
  OURS, views, view, viewOf, read, open, argument, fail, setting, running, short, constants, plainTransform, transformText, transformsOf, times, matrix, matrixOf,
  fromMatrix, lengthOf, lengthText, angleOf, angleText, aspectOf, aspectText,
  SVGNumber, SVGRect, SVGPoint, SVGMatrix, SVGTransform, SVGLength, SVGAngle, SVGPreserveAspectRatio,
};
