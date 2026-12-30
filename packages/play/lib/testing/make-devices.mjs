// Writes client/devices.ts from playwright-core's deviceDescriptorsSource.json: node make-devices.mjs <source.json> > ../client/devices.ts
import fs from 'node:fs';
const source = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const agents = [], rows = [];
const webkit = 'AppleWebKit/605.1.15 (KHTML, like Gecko) Version/', chrome = 'AppleWebKit/537.36 (KHTML, like Gecko) Chrome/';
for (const [name, d] of Object.entries(source)) {
  const agent = d.userAgent.replace('Mozilla/5.0 (', '<').replace(webkit, '~').replace(chrome, '^');
  let index = agents.indexOf(agent);
  if (index < 0) index = agents.push(agent) - 1;
  rows.push([name, index, d.viewport.width, d.viewport.height, d.screen?.width ?? '', d.screen?.height ?? '', d.deviceScaleFactor, (d.isMobile ? 'm' : '') + (d.hasTouch ? 't' : ''), d.defaultBrowserType[0]].join('|'));
}
console.log(`// Made by testing/make-devices.mjs from playwright-core 1.58.2's deviceDescriptorsSource.json (Apache-2.0, see NOTICE).
const agents = \`${agents.join('\n')}\`;
/** name | agent | viewport | screen | scale | mobile, touch | browser */
const rows = \`${rows.join('\n')}\`;

function expand(): Record<string, any> {
  const list = agents.split('\\n').map(a => a.replace('<', 'Mozilla/5.0 (').replace('~', '${webkit}').replace('^', '${chrome}'));
  const devices: Record<string, any> = {};
  for (const row of rows.split('\\n')) {
    const [name, agent, width, height, screenWidth, screenHeight, scale, flags, browser] = row.split('|');
    const device: any = (devices[name] = { userAgent: list[+agent] });
    if (screenWidth) device.screen = { width: +screenWidth, height: +screenHeight };
    device.viewport = { width: +width, height: +height };
    device.deviceScaleFactor = +scale;
    device.isMobile = flags.includes('m');
    device.hasTouch = flags.includes('t');
    device.defaultBrowserType = browser === 'c' ? 'chromium' : browser === 'w' ? 'webkit' : 'firefox';
  }
  return devices;
}
export const devices = expand();`);
