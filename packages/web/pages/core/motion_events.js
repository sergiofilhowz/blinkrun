(async () => {
  const out = {};
  const attempt = (name, f) => { try { out[name] = String(f()); } catch (e) { out[name] = e.name + ': ' + e.message; } };
  const show = (it) => it && `${Object.prototype.toString.call(it)} ${it.x ?? it.alpha} ${it.y ?? it.beta} ${it.z ?? it.gamma}`;
  const motion = (init) => { const e = new DeviceMotionEvent('devicemotion', init); return [e.type, e.bubbles, show(e.acceleration), show(e.accelerationIncludingGravity), show(e.rotationRate), e.interval, e.acceleration === e.acceleration].join('|'); };
  const turn = (init) => { const e = new DeviceOrientationEvent('deviceorientation', init); return [e.type, e.cancelable, e.alpha, e.beta, e.gamma, e.absolute].join('|'); };
  attempt('motion', () => motion());
  attempt('motion empty', () => motion({ acceleration: {}, rotationRate: {} }));
  attempt('motion null', () => motion({ acceleration: null, rotationRate: null, interval: null }));
  attempt('motion full', () => motion({ acceleration: { x: 1, y: '2', z: null }, accelerationIncludingGravity: { x: 0 }, rotationRate: { alpha: 4, gamma: 1.5 }, interval: 16, bubbles: true }));
  attempt('motion bad', () => motion({ acceleration: 1 }));
  attempt('motion bad number', () => motion({ acceleration: { x: NaN } }));
  attempt('motion bad rate', () => motion({ rotationRate: { alpha: Infinity } }));
  attempt('motion bad interval', () => motion({ interval: 'x' }));
  attempt('motion bad init', () => motion(1));
  attempt('turn', () => turn());
  attempt('turn full', () => turn({ alpha: 1, beta: 0, gamma: '3', absolute: 1, cancelable: true }));
  attempt('turn bad', () => turn({ beta: 'x' }));
  attempt('no type', () => new DeviceMotionEvent());
  attempt('no type turn', () => new DeviceOrientationEvent());
  attempt('acceleration', () => new DeviceMotionEventAcceleration());
  attempt('rate', () => new DeviceMotionEventRotationRate());
  attempt('permission', () => typeof DeviceMotionEvent.requestPermission + typeof DeviceOrientationEvent.requestPermission);
  for (const name of ['DeviceMotionEvent', 'deviceorientationevent', 'DeviceOrientationAbsoluteEvent', 'GamepadEvent']) {
    attempt('create ' + name, () => { const e = document.createEvent(name); return [Object.prototype.toString.call(e), JSON.stringify(e.type), e.bubbles, e.interval, e.acceleration, e.alpha, e.absolute, e.isTrusted].join('|'); });
    attempt('dispatch ' + name, () => window.dispatchEvent(document.createEvent(name)));
    attempt('init ' + name, () => { const e = document.createEvent(name); e.initEvent('devicemotion', true, true); let heard = 0; window.ondevicemotion = () => heard++; window.dispatchEvent(e); window.ondevicemotion = null; return `${heard} ${e.type}`; });
  }
  for (const name of ['ondevicemotion', 'ondeviceorientation', 'ondeviceorientationabsolute', 'ongamepadconnected', 'onsearch', 'onmousewheel', 'onfreeze', 'onresume', 'onprerenderingchange', 'onbeforecopy'])
    out[name] = [name in window, name in document, name in document.body, name in document.createElement('div')].join();
  out['prerendering'] = String(document.prerendering);
  return out;
})()
