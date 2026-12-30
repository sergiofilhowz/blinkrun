// `adoptedStyleSheets`: an array that the page hears of when it changes.
const roots = new WeakMap();

function adopted(root) {
  const sheets = [];
  const list = new Proxy(sheets, {
    set(target, key, value, receiver) {
      if (typeof key === "string" && /^\d+$/.test(key)) internals.checkSheet(root, value);
      const done = Reflect.set(target, key, value);
      internals.adoptSheets(root, target);
      return done;
    },
    defineProperty(target, key, change) {
      if (typeof key === "string" && /^\d+$/.test(key)) internals.checkSheet(root, change.value);
      const done = Reflect.defineProperty(target, key, change);
      internals.adoptSheets(root, target);
      return done;
    },
    deleteProperty(target, key) {
      const done = Reflect.deleteProperty(target, key);
      internals.adoptSheets(root, target);
      return done;
    },
  });
  roots.set(list, { root, sheets });
  return list;
}

function replace(list, value) {
  const { root, sheets } = roots.get(list);
  if (value === null || (typeof value !== "object" && typeof value !== "function") || typeof value[Symbol.iterator] !== "function") {
    throw new TypeError(
      `Failed to set the 'adoptedStyleSheets' property on '${root instanceof Document ? "Document" : "ShadowRoot"}': The provided value cannot be converted to a sequence.`,
    );
  }
  const next = [...value];
  for (const sheet of next) internals.checkSheet(root, sheet);
  sheets.length = 0;
  sheets.push(...next);
  internals.adoptSheets(root, sheets);
}

return { adopted, replace };
