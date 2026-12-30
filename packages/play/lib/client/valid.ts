/** What Playwright's protocol checks of the arguments it is given, and its words for what is wrong. (See NOTICE.) */

/** 'string', 'float', 'integer', 'boolean', 'a|b' for one of these words, a list of one type, or an object; names with a `?` may be left out. */
export type Type = string | [Type] | { [name: string]: Type };
const size: Type = { width: 'integer', height: 'integer' }, point: Type = { x: 'float', y: 'float' }, MODIFIERS: Type = ['Alt|Control|ControlOrMeta|Meta|Shift'], BUTTON = 'left|right|middle';
const NAMED: Type = [{ name: 'string', value: 'string' }];
const COOKIES: Type = [{ name: 'string', value: 'string', 'url?': 'string', 'domain?': 'string', 'path?': 'string', 'expires?': 'float', 'httpOnly?': 'boolean', 'secure?': 'boolean', 'sameSite?': 'Strict|Lax|None', 'partitionKey?': 'string', '_crHasCrossSiteAncestor?': 'boolean' }];
const LOOKS: Type = { 'colorScheme?': 'dark|light|no-preference|no-override', 'reducedMotion?': 'reduce|no-preference|no-override', 'forcedColors?': 'active|none|no-override' }, CONTRAST = 'no-preference|more|no-override';
export const types = {
  /** What any call may have among its options. Checked in the order in which they were written. */
  options: {
    'strict?': 'boolean', 'force?': 'boolean', 'noWaitAfter?': 'boolean', 'trial?': 'boolean', 'modifiers?': MODIFIERS, 'position?': point, 'sourcePosition?': point, 'targetPosition?': point,
    'delay?': 'float', 'button?': BUTTON, 'clickCount?': 'integer', 'steps?': 'integer', 'state?': 'attached|detached|visible|hidden',
  },
  screenshot: {
    'type?': 'png|jpeg', 'quality?': 'integer', 'fullPage?': 'boolean', 'clip?': { x: 'float', y: 'float', width: 'float', height: 'float' }, 'omitBackground?': 'boolean', 'caret?': 'hide|initial', 'animations?': 'disabled|allow',
    'scale?': 'css|device', 'maskColor?': 'string', 'style?': 'string',
  },
  move: { ...point, 'steps?': 'integer' },
  press: { 'button?': BUTTON, 'clickCount?': 'integer' },
  click: { ...point, 'delay?': 'float', 'button?': BUTTON, 'clickCount?': 'integer' },
  wheel: { deltaX: 'float', deltaY: 'float' },
  point,
  viewport: { viewportSize: size },
  cookies: { cookies: COOKIES },
  headers: { extraHTTPHeaders: NAMED },
  choices: { options: [{ 'valueOrLabel?': 'string', 'value?': 'string', 'label?': 'string', 'index?': 'integer' }] },
  goto: { url: 'string', timeout: 'float', 'referer?': 'string' },
  geolocation: { 'geolocation?': { longitude: 'float', latitude: 'float', 'accuracy?': 'float' } },
  offline: { offline: 'boolean' },
  media: { 'media?': 'screen|print|no-override', ...LOOKS, 'contrast?': CONTRAST },
  context: {
    'viewport?': size, 'screen?': size, 'ignoreHTTPSErrors?': 'boolean', 'javaScriptEnabled?': 'boolean', 'bypassCSP?': 'boolean', 'userAgent?': 'string', 'locale?': 'string', 'timezoneId?': 'string',
    'geolocation?': { longitude: 'float', latitude: 'float', 'accuracy?': 'float' }, 'permissions?': ['string'], 'extraHTTPHeaders?': NAMED, 'offline?': 'boolean',
    'httpCredentials?': { username: 'string', password: 'string', 'origin?': 'string', 'send?': 'always|unauthorized' }, 'deviceScaleFactor?': 'float', 'isMobile?': 'boolean', 'hasTouch?': 'boolean', ...LOOKS, 'contrast?': CONTRAST,
    'baseURL?': 'string', 'recordVideo?': { dir: 'string', 'size?': size }, 'strictSelectors?': 'boolean', 'serviceWorkers?': 'allow|block', 'proxy?': { server: 'string', 'bypass?': 'string', 'username?': 'string', 'password?': 'string' },
    'storageState?': { 'cookies?': COOKIES, 'origins?': [{ origin: 'string', localStorage: NAMED }] },
  },
} satisfies Record<string, Type>;

/** Gives the value back, or throws where the protocol would. */
export function valid<T>(type: Type, value: T, path = ''): T {
  const given: any = value;
  const fail = (expected: string, got: string = typeof given): never => { throw new Error(`${path}: expected ${expected}, got ${got}`); };
  if (Array.isArray(type)) {
    if (!Array.isArray(given)) fail('array');
    given.forEach((item: any, i: number) => valid(type[0], item, `${path}[${i}]`));
  } else if (typeof type === 'object') {
    if (given === null) fail('object', 'null');
    if (typeof given !== 'object') fail('object');
    for (const name of Object.keys(type)) {
      const plain = name.replace('?', '');
      if (given[plain] !== undefined || plain === name) valid(type[name], given[plain], path ? `${path}.${plain}` : plain);
    }
  } else if (type.includes('|')) {
    if (!type.split('|').includes(given)) throw new Error(`${path}: expected one of (${type})`);
  } else if (typeof (given?.valueOf?.()) !== (type === 'float' || type === 'integer' ? 'number' : type)) fail(type);
  else if (type === 'integer' && !Number.isInteger(+given)) fail('integer', `float ${given}`);
  return value;
}
/** Chromium takes no other places. */
export function validPlace<T>(place: T): T {
  const { longitude, latitude, accuracy = 0 } = (place ?? { longitude: 0, latitude: 0 }) as any;
  if (longitude < -180 || longitude > 180) throw new Error('geolocation.longitude: precondition -180 <= LONGITUDE <= 180 failed.');
  if (latitude < -90 || latitude > 90) throw new Error('geolocation.latitude: precondition -90 <= LATITUDE <= 90 failed.');
  if (accuracy < 0) throw new Error('geolocation.accuracy: precondition 0 <= ACCURACY failed.');
  return place;
}
/** The options of an action: only what is there is looked at. */
export function validOptions(options: any) {
  for (const name in options) {
    const type = (types.options as Record<string, Type>)[name + '?'];
    if (type && options[name] !== undefined) valid(type, options[name], name);
  }
}
