(async () => {
  // What a page asks about the device, and what events say of theirs.
  const o = {};
  const told = async (f) => { try { const v = await f(); return typeof v === 'object' ? JSON.stringify(v) : String(v); } catch (e) { return e.name + ': ' + e.message; } };
  const u = navigator.userAgentData, own = (C) => Object.getOwnPropertyNames(C.prototype).join();
  const all = ['architecture', 'bitness', 'model', 'platformVersion', 'uaFullVersion', 'fullVersionList', 'wow64', 'formFactors'];
  o['hints'] = await told(() => u && u.getHighEntropyValues(all));
  o['no hints'] = [await told(() => u.getHighEntropyValues()), await told(() => u.getHighEntropyValues(['nope'])), await told(() => u.getHighEntropyValues('x'))].join(' | ');
  o['agent'] = [await told(() => u), u.brands === u.brands, Object.isFrozen(u.brands), u === navigator.userAgentData, own(NavigatorUAData), await told(() => new NavigatorUAData())].join(' | ');
  o['names'] = ['ontouchstart', 'orientation', 'onorientationchange', 'onappinstalled', 'onbeforeinstallprompt'].map((name) => name in window).join() + ' ' + ('ontouchstart' in document) + ('ontouchend' in document.body);
  o['touch'] = [navigator.maxTouchPoints, screen.orientation.type, screen.orientation.angle, await told(() => document.createEvent('TouchEvent'))].join(' | ');
  o['vibrate'] = [await told(() => navigator.vibrate(0)), await told(() => navigator.vibrate('x')), await told(() => navigator.vibrate())].join(' | ');
  o['apps'] = await told(() => navigator.getInstalledRelatedApps());
  o['keyboard'] = await told(() => { const v = navigator.virtualKeyboard; v.overlaysContent = 1; return [v === navigator.virtualKeyboard, v.overlaysContent, v.boundingRect, v.show(), v.hide(), v.ongeometrychange, String(v), own(VirtualKeyboard)]; });
  o['prompt'] = [await told(() => new BeforeInstallPromptEvent()), await told(() => new BeforeInstallPromptEvent('x').platforms), await told(() => new BeforeInstallPromptEvent('x', { platforms: ['web', 1] }).platforms), await told(() => new BeforeInstallPromptEvent('x').prompt()), String(new BeforeInstallPromptEvent('x').userChoice), own(BeforeInstallPromptEvent)].join(' | ');
  const yes = new InputDeviceCapabilities({ firesTouchEvents: 1 });
  o['capabilities'] = [String(yes), yes.firesTouchEvents, new InputDeviceCapabilities().firesTouchEvents, own(InputDeviceCapabilities), await told(() => new InputDeviceCapabilities(3))].join(' | ');
  o['made events'] = [new UIEvent('x').sourceCapabilities, new MouseEvent('x', { sourceCapabilities: yes }).sourceCapabilities === yes, new UIEvent('x', { sourceCapabilities: null }).sourceCapabilities, await told(() => new UIEvent('x', { sourceCapabilities: 3 }))].join(' | ');
  const b = document.createElement('button');
  document.body.append(b);
  const heard = [];
  for (const type of ['click', 'focus', 'focusin', 'blur']) b.addEventListener(type, (e) => heard.push(type + ' ' + e.sourceCapabilities));
  b.click(); b.focus(); b.blur();
  o['by script'] = heard.join();
  return o;
})()
