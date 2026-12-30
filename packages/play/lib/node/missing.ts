/** A module of Node that nothing here stands in for: it can be imported, and says so when it is used. */
export const missing = (name: string): any => new Proxy({}, {
  get(_, key) {
    if (typeof key === 'symbol' || key === '__esModule' || key === 'then') return undefined;
    throw new Error(`node:${name} is not there in Blinkrun (asked for ${key})`);
  },
});
