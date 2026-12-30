// chromium.mjs <page> <address…>: what Chromium makes of each, a page's `fetch` after another. One line each.
import { createRequire } from 'node:module';
const { chromium } = createRequire('/pw/')('playwright-core');
const browser = await chromium.launch({ args: ['--disable-features=LocalNetworkAccessChecks'] });
for (const address of process.argv.slice(3)) {
  const context = await browser.newContext({ ignoreHTTPSErrors: true }), page = await context.newPage(), failed = [];
  page.on('requestfailed', q => failed.push(q.failure()?.errorText));
  await page.goto(process.argv[2]);
  const got = await page.evaluate(async address => {
    const ask = async () => { try { return String((await (await fetch(address)).text()).length); } catch { return 'failed'; } };
    let got = await ask();
    if (address.includes('/warm/')) { await new Promise(k => setTimeout(k, 400)); got += ' ' + await ask(); }
    return got;
  }, address);
  await page.waitForTimeout(50);
  console.log(`${address} ${got}${failed.length ? ' ' + failed.join(' ') : ''}`);
  await context.close();
}
await browser.close();
