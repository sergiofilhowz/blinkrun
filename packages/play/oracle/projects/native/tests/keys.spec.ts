import { test } from '@playwright/test';
import { say } from './say';

// The keyboard, event by event, and what is in the fields afterwards.
const markup = `<!doctype html><style>body { font: 16px/20px monospace }</style><form id="form"><input id="text" value="one two"><input id="number" type="number" value="5" step="0.5"><input id="check" type="checkbox"><input id="r1" type="radio" name="r" checked><input id="r2" type="radio" name="r">
  <input id="range" type="range" value="50"><input id="date" type="date" value="2024-02-28"><input id="read" readonly value="fixed"><input id="short" maxlength="4"><button id="submit">go</button><button id="other" type="button">other</button></form>
  <textarea id="area">first
second</textarea><select id="select"><option>apple<option>banana<option>blue<option>cherry</select><div id="edit" contenteditable>rich <b>bold</b> end</div><a id="link" href="#there">link</a><details id="details"><summary id="summary">more</summary>inside</details><div id="plain" tabindex="0">plain</div>`;
async function open(page: any) {
  await page.setContent(markup);
  await page.evaluate(() => {
    const w = window as any, name = (n: any) => n?.id || n?.localName || String(n); w.heard = [];
    for (const kind of ['keydown', 'keypress', 'keyup']) addEventListener(kind, (e: any) => w.heard.push(`${kind} ${name(e.target)} ${JSON.stringify(e.key)} ${e.code || '-'} ${e.keyCode} ${e.charCode} ${e.which} ${e.location}${e.repeat ? ' again' : ''}${e.ctrlKey ? ' c' : ''}${e.shiftKey ? ' s' : ''}${e.altKey ? ' a' : ''}${e.metaKey ? ' m' : ''}${e.isTrusted ? '' : ' made'}${e.isComposing ? ' composing' : ''}`), true);
    for (const kind of ['beforeinput', 'input']) addEventListener(kind, (e: any) => w.heard.push(`${kind} ${name(e.target)} ${e.inputType} ${JSON.stringify(e.data)}${e.cancelable ? '' : ' sure'} ${e.dataTransfer?.getData('text/plain') ?? '-'}`), true);
    for (const kind of ['change', 'click', 'submit', 'toggle', 'copy', 'cut', 'paste', 'focusin', 'reset', 'invalid']) addEventListener(kind, (e: any) => { w.heard.push(`${kind} ${name(e.target)}${kind === 'click' ? ` ${e.detail} ${e.clientX > 0} ${e.pointerType}|` : ''}`); if (kind === 'submit') e.preventDefault(); }, true);
  });
}
const state = (page: any) => page.evaluate(() => {
  const f = document.activeElement as any, s = getSelection()!; let start = null, end = null; try { start = f.selectionStart; end = f.selectionEnd; } catch {}
  return [f.id || f.localName, f.type === 'checkbox' || f.type === 'radio' ? f.checked : f.value ?? (f.isContentEditable ? f.innerHTML : null), start ?? null, end ?? null, f.isContentEditable ? [s.anchorNode?.nodeName, s.anchorOffset, s.focusNode?.nodeName, s.focusOffset] : 0];
});
const does = (page: any) => async (what: string, how: () => any) => {
  await say(what, async () => { const got = await how(); const now = await state(page); return got === undefined ? now : [got, now]; });
  console.log(await page.evaluate(async () => { await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done))); const w = window as any, all = w.heard; w.heard = []; return all.map((l: string) => '    ' + l).join('\n'); }));
};
const caret = (page: any, id: string, start: number, end = start) => page.evaluate(([id, a, b]: any) => { const f = document.getElementById(id) as any; f.focus(); f.setSelectionRange(a, b); (window as any).heard = []; }, [id, start, end]);

const all = 'Escape F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12 Backquote Digit1 Digit2 Digit3 Digit4 Digit5 Digit6 Digit7 Digit8 Digit9 Digit0 Minus Equal Backslash Backspace Tab KeyQ KeyW KeyE KeyR KeyT KeyY KeyU KeyI KeyO KeyP BracketLeft BracketRight CapsLock KeyA KeyS KeyD KeyF KeyG KeyH KeyJ KeyK KeyL Semicolon Quote Enter ShiftLeft KeyZ KeyX KeyC KeyV KeyB KeyN KeyM Comma Period Slash ShiftRight ControlLeft MetaLeft AltLeft Space AltRight AltGraph MetaRight ContextMenu ControlRight PrintScreen ScrollLock Pause PageUp PageDown Insert Delete Home End ArrowLeft ArrowUp ArrowRight ArrowDown NumLock NumpadDivide NumpadMultiply NumpadSubtract Numpad7 Numpad8 Numpad9 Numpad4 Numpad5 Numpad6 NumpadAdd Numpad1 Numpad2 Numpad3 Numpad0 NumpadDecimal NumpadEnter'.split(' ');

test('keys', async ({ page }) => {
  await open(page); const it = does(page);
  await page.locator('#plain').focus();
  for (const key of ['a', 'A', 'Shift+a', 'Shift+A', '1', 'Shift+Digit1', '!', 'é', 'ç', '日', 'Enter', 'Escape', 'Tab', 'Space', ' ', 'ArrowLeft', 'F5', 'F12', 'Home', 'PageDown', 'Delete', 'Backspace', 'Insert', 'CapsLock', 'Control', 'ShiftRight', 'AltGraph', 'NumpadEnter', 'Numpad5', 'Numpad0', 'NumpadAdd', 'NumLock', 'ContextMenu',
    'Control+a', 'Control+Shift+K', 'Alt+ArrowUp', 'Meta+k', 'ControlOrMeta+b', 'Backquote', '`', '~', 'Minus', '-', '/', '\\', 'KeyZ', 'Shift+KeyZ', 'Control+Enter', 'MediaPlayPause', 'AudioVolumeUp'])
    await it(`press ${key}`, async () => { await page.locator('#plain').press(key); });
  await it('every key', async () => { for (const key of all) { await page.keyboard.press(key); await page.locator('#plain').focus(); } });
  await it('every key with Shift', async () => { await page.keyboard.down('Shift'); for (const key of all) if (!key.startsWith('Shift')) { await page.keyboard.press(key); await page.locator('#plain').focus(); } await page.keyboard.up('Shift'); });
  await it('held', async () => { await page.keyboard.down('Shift'); await page.keyboard.down('b'); await page.keyboard.down('b'); await page.keyboard.press('c'); await page.keyboard.up('b'); await page.keyboard.up('Shift'); });
  await it('unknown', () => page.keyboard.press('Nokey'));
  await it('several letters', () => page.keyboard.press('ab'));
  await it('type', () => page.keyboard.type('aB ç\n!'));
});

test('text fields', async ({ page }) => {
  await open(page); const it = does(page);
  const from = async (id: string, start: number, key: string, end = start) => { await caret(page, id, start, end); await it(`${key} in ${id} at ${start}..${end}`, () => page.keyboard.press(key)); };
  await it('fill', () => page.locator('#text').fill('alpha beta gamma'));
  await it('fill the same', () => page.locator('#text').fill('alpha beta gamma'));
  await it('clear', () => page.locator('#text').clear());
  await it('fill nothing', () => page.locator('#text').fill(''));
  await it('pressSequentially', () => page.locator('#text').pressSequentially('Hi, ç日'));
  await it('insertText', () => page.keyboard.insertText('some words 日本'));
  await page.locator('#text').fill('alpha beta gamma');
  for (const key of ['ArrowLeft', 'ArrowRight', 'Control+ArrowLeft', 'Control+ArrowRight', 'Shift+ArrowLeft', 'Shift+Control+ArrowRight', 'Home', 'End', 'Shift+Home', 'Shift+End', 'ArrowUp', 'ArrowDown', 'PageUp', 'Control+Home', 'Control+End']) await from('text', 8, key);
  for (const key of ['Backspace', 'Delete', 'Control+Backspace', 'Control+Delete', 'x', 'Shift+Backspace', 'Shift+Delete']) { await from('text', 8, key); await page.locator('#text').fill('alpha beta gamma'); }
  for (const key of ['Backspace', 'Delete', 'x', 'ArrowLeft', 'ArrowRight', 'Enter']) { await from('text', 2, key, 7); await page.locator('#text').fill('alpha beta gamma'); }
  await from('text', 0, 'Backspace'); await from('text', 16, 'Delete'); await from('text', 0, 'Control+Backspace');
  await from('text', 3, 'Control+a'); await it('type over all', () => page.keyboard.type('new')); await it('undo', () => page.keyboard.press('Control+z')); await it('redo', () => page.keyboard.press('Control+Shift+z')); await it('redo by y', () => page.keyboard.press('Control+y'));
  await it('cannot be written', () => page.locator('#read').press('x')); await it('fill what is read only', () => page.locator('#read').fill('x', { timeout: 200 }));
  await it('no more than four', () => page.locator('#short').pressSequentially('abcdef')); await it('fill more than four', () => page.locator('#short').fill('abcdef'));
  await from('area', 8, 'ArrowUp'); await from('area', 2, 'ArrowDown'); await from('area', 8, 'Home'); await from('area', 2, 'End'); await from('area', 2, 'Control+End'); await from('area', 9, 'Control+Home'); await from('area', 5, 'Enter'); await from('area', 6, 'Backspace'); await from('area', 5, 'Shift+Enter'); await from('area', 3, 'PageDown'); await from('area', 3, 'Shift+ArrowDown'); await from('area', 0, 'Tab');
});

test('controls', async ({ page }) => {
  await open(page); const it = does(page);
  for (const [id, keys] of [['check', ['Space', 'Enter']], ['r1', ['ArrowRight', 'ArrowDown', 'ArrowUp', 'Space']], ['range', ['ArrowRight', 'ArrowDown', 'PageUp', 'Home', 'End']], ['number', ['ArrowUp', 'ArrowDown', 'e', 'x', '7', 'Home']], ['date', ['ArrowUp', '5', 'ArrowRight', 'Backspace']], ['submit', ['Space', 'Enter']], ['other', ['Enter', 'Space', 'ArrowDown']], ['link', ['Space', 'Enter']],
    ['summary', ['Enter', 'Space']], ['select', ['ArrowDown', 'b', 'End', 'Home', 'ArrowUp']], ['text', ['Enter', 'Escape']]] as [string, string[]][]) {
    await page.locator('#' + id).focus();
    for (const key of keys) await it(`${key} at ${id}`, () => page.keyboard.press(key));
  }
  await page.locator('#text').focus();
  for (let i = 0; i < 16; i++) await it(`Tab ${i}`, () => page.keyboard.press('Tab'));
  for (let i = 0; i < 4; i++) await it(`Shift+Tab ${i}`, () => page.keyboard.press('Shift+Tab'));
  for (const [id, value] of [['number', '12.5'], ['date', '2025-03-04'], ['range', '70'], ['area', 'a\nb'], ['edit', 'words'], ['number', 'x'], ['date', 'x'], ['check', 'x'], ['plain', 'x'], ['select', 'x']]) await it(`fill ${id} ${value}`, () => page.locator('#' + id).fill(value, { timeout: 200 }).catch((e: any) => { throw new Error(e.message.split('\n')[0]); }));
  await it('selectOption', async () => page.locator('#select').selectOption('cherry')); await it('check', () => page.locator('#check').setChecked(true)); await it('check again', () => page.locator('#check').check()); await it('uncheck', () => page.locator('#check').uncheck());
});

test('rich text', async ({ page }) => {
  await open(page); const it = does(page);
  const at = (path: string, offset: number, toPath = path, to = offset) => page.evaluate(([path, offset, toPath, to]: any) => { const find = (p: string) => p.split('.').filter(Boolean).reduce((n: any, i) => n.childNodes[+i], document.getElementById('edit')); document.getElementById('edit')!.focus(); getSelection()!.setBaseAndExtent(find(path), offset, find(toPath), to); (window as any).heard = []; }, [path, offset, toPath, to]);
  const again = (html: string) => page.evaluate(html => { document.getElementById('edit')!.innerHTML = html; }, html);
  for (const key of ['x', 'Backspace', 'Delete', 'Enter', 'Shift+Enter', 'Control+Backspace', 'Control+Delete', 'ArrowLeft', 'ArrowRight', 'Control+ArrowRight', 'Home', 'End', 'Shift+ArrowRight', 'Control+b', 'Control+i', 'Control+u', 'Tab']) { await again('rich <b>bold</b> end'); await at('1.0', 2); await it(`${key} within bold`, () => page.keyboard.press(key)); }
  for (const key of ['x', 'Backspace', 'Enter', 'Control+b', 'ArrowLeft', 'ArrowRight']) { await again('rich <b>bold</b> end'); await at('0', 2, '2', 2); await it(`${key} over parts`, () => page.keyboard.press(key)); }
  for (const key of ['Backspace', 'Enter', 'ArrowUp', 'ArrowDown', 'Home']) { await again('<p>one</p><p>two words</p><p>three</p>'); await at('1.0', key === 'ArrowDown' ? 2 : 0); await it(`${key} at a paragraph`, () => page.keyboard.press(key)); }
  await again('<ul><li>one</li><li></li></ul>'); await at('0.1', 0); await it('Enter in an empty item', () => page.keyboard.press('Enter'));
  await again('some words'); await at('0', 0, '0', 4); await it('cut', () => page.keyboard.press('Control+x')); await it('paste', () => page.keyboard.press('Control+v')); await it('paste again', () => page.keyboard.press('Control+v')); await it('undo', () => page.keyboard.press('Control+z'));
  await it('type', () => page.keyboard.type('a b  c')); await it('insertText', () => page.keyboard.insertText('日本 x')); await it('fill', () => page.locator('#edit').fill('new\nlines'));
});
