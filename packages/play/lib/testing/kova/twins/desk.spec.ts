import { readFile } from 'node:fs/promises';
import { expect, test } from '@playwright/test';
import { Shop } from './orders.page';

const shop = new Shop();
test.beforeAll(() => shop.begin());
test.afterAll(() => shop.end());

test.describe('Desk', () => {
  const address = () => `/desk?shop=${shop.id}`, api = () => `/api/shops/${shop.id}/orders`;

  test('orders are imported from files', async ({ page }) => {
    await page.goto(address());
    const coming = page.waitForEvent('filechooser');
    await page.getByRole('button', { name: 'Import orders' }).click();
    const chooser = await coming;
    expect(chooser.isMultiple()).toBe(true);
    await chooser.setFiles([
      { name: 'monday.txt', mimeType: 'text/plain', buffer: Buffer.from('Mary\nEdith\n') },
      { name: 'tuesday.txt', mimeType: 'text/plain', buffer: Buffer.from('Dorothy\n') },
    ]);
    await expect(page.getByRole('status')).toHaveText('Imported 3 orders');
    await expect(page.getByRole('table', { name: 'Orders' }).getByRole('row')).toHaveCount(5);
  });

  test('the rows stand in the order of their names', async ({ page }) => {
    await page.goto(address());
    const rows = page.getByRole('table', { name: 'Orders' }).getByRole('row');
    await expect(rows.first()).toBeVisible();
    const names = await rows.evaluateAll(rows => rows.map(row => (row as HTMLTableRowElement).cells[0].textContent));
    expect(names).toEqual(['Ada', 'Dorothy', 'Edith', 'Grace', 'Mary']);
  });

  test('the export has all orders', async ({ page }, info) => {
    await page.goto(address());
    const coming = page.waitForEvent('download');
    await page.getByRole('link', { name: 'Export orders' }).click();
    const file = await coming;
    expect(file.suggestedFilename()).toBe('orders.csv');
    const kept = info.outputPath('kept.csv');
    await file.saveAs(kept);
    expect(await readFile(kept, 'utf8')).toBe('Ada,tea\nGrace,coffee\nMary,tea\nEdith,tea\nDorothy,tea\n');
    expect(await readFile(await file.path(), 'utf8')).toEqual(expect.stringContaining('Grace'));
  });

  test('an order without a page', async ({ request }) => {
    const made = await request.post(api(), { data: { customer: 'Joan', kind: 'tea', gift: true }, headers: { 'x-desk': '1' } });
    expect(made.status()).toBe(201);
    expect(await made.json()).toEqual({ id: expect.any(Number), customer: 'Joan', kind: expect.stringMatching(/^(tea|coffee)$/), gift: true });
    const all = await request.get(api());
    expect(all.headers()['content-type']).toEqual(expect.stringContaining('json'));
    expect(await all.json()).toEqual(expect.arrayContaining([expect.objectContaining({ customer: 'Joan', gift: true })]));
  });

  test('a total that is counted while nobody looks', async ({ page }) => {
    const total = `${(await shop.orders()).length} orders`;
    await page.goto(`/total?shop=${shop.id}`);
    await expect(async () => {
      await page.reload();
      await expect(page.getByRole('status')).toHaveText(total, { timeout: 100 });
    }).toPass({ timeout: 5_000 });
  });

  test('a till that the test answers for', async ({ page }) => {
    await page.routeWebSocket('**/till?*', socket => { socket.onMessage(message => { if (message === 'count') socket.send('7 orders'); }); });
    await page.goto(address());
    await expect(page.getByTestId('till')).toHaveText('open');
    await page.getByRole('button', { name: 'Count' }).click();
    await expect(page.getByTestId('till')).toHaveText('7 orders');
  });

  test('one till at a time', async ({ page }) => {
    const total = `${(await shop.orders()).length} orders`, till = page.getByTestId('till');
    const tills: { isOpen: boolean; sent: number; received: number }[] = [];
    let cut = () => {};
    await page.routeWebSocket('**/till?*', socket => {
      const server = socket.connectToServer(), state = { isOpen: true, sent: 0, received: 0 };
      tills.push(state);
      socket.onMessage(message => { state.sent++; server.send(message); });
      server.onMessage(message => { state.received++; socket.send(message); });
      cut = () => { state.isOpen = false; void server.close(); void socket.close({ code: 3001 }); };
    });
    await page.goto(address());
    for (const cuts of [0, 1]) {
      await expect(till).toHaveText('open');
      await page.getByRole('button', { name: 'Count' }).click();
      await expect(till).toHaveText(total);
      expect(tills).toEqual([...Array(cuts + 1).keys()].map(i => ({ isOpen: i === cuts, sent: 1, received: 1 })));
      cut();
      await expect(till).toHaveText('closed (3001)');
    }
  });

  test('a slow line to the till', async ({ page }) => {
    const total = `${(await shop.orders()).length} orders`, counts = await shop.counts(), till = page.getByTestId('till'), count = page.getByRole('button', { name: 'Count' });
    const tills: { isOpen: boolean; sent: number; received: number }[] = [];
    let held: (() => void)[] | undefined;
    const release = () => { const sends = held ?? []; held = undefined; for (const send of sends) send(); };
    const sent = () => tills.reduce((sum, till) => sum + till.sent, 0);
    await page.routeWebSocket('**/till?*', socket => {
      const server = socket.connectToServer(), state = { isOpen: true, sent: 0, received: 0 };
      tills.push(state);
      socket.onMessage(message => { state.sent++; const send = () => { if (state.isOpen) server.send(message); }; if (held) held.push(send); else send(); });
      server.onMessage(message => { state.received++; socket.send(message); });
      socket.onClose(() => { state.isOpen = false; void server.close(); });
    });
    await page.goto(address());
    await expect(till).toHaveText('open');

    await test.step('the answer comes when the line lets the question go', async () => {
      held = [];
      await count.click();
      await count.click();
      await expect.poll(sent).toBe(2);
      await expect(till).toHaveText('counting');
      expect(await shop.counts()).toBe(counts);
      release();
      await expect(till).toHaveText(total);
      await expect.poll(() => shop.counts()).toBe(counts + 2);
    });

    await test.step('a page that goes away takes its question along', async () => {
      held = [];
      await count.click();
      await expect.poll(sent).toBe(3);
      await page.reload();
      await expect(till).toHaveText('open');
      release();
      await count.click();
      await expect(till).toHaveText(total);
      expect(await shop.counts()).toBe(counts + 3);
      expect(tills).toEqual([{ isOpen: false, sent: 3, received: 2 }, { isOpen: true, sent: 1, received: 1 }]);
    });
  });

  test('two kinds of questions on one line', async ({ page }) => {
    const total = `${(await shop.orders()).length} orders`, till = page.getByTestId('till'), addresses: string[] = [], heard: string[] = [];
    let held: { kind: string; send: () => void }[] | undefined = [], sent = 0;
    const release = (kind?: string) => { const all = held ?? []; held = kind ? all.filter(each => each.kind !== kind) : undefined; for (const each of all) if (!kind || each.kind === kind) each.send(); };
    await page.routeWebSocket('**/till?*', socket => {
      const server = socket.connectToServer();
      addresses.push(socket.url());
      socket.onMessage(message => { sent++; const send = () => server.send(message); if (held && message !== 'hello') held.push({ kind: String(message), send }); else send(); });
      server.onMessage(message => { heard.push(String(message)); socket.send(message); });
    });
    const ask = (...questions: string[]) => page.evaluate(async ([address, ...questions]) => {
      const mine = window as any;
      if (!mine.own) await new Promise(open => { mine.own = new WebSocket(address); mine.own.onopen = open; });
      for (const question of questions) mine.own.send(question);
    }, [addresses[0], ...questions]);
    await page.goto(address());
    await expect(till).toHaveText('open');
    await ask('count', 'price', 'count');
    await expect.poll(() => sent).toBe(3);

    await test.step('one kind goes, the other waits', async () => {
      release('price');
      await expect.poll(() => heard).toEqual(['what?']);
    });

    await test.step('another of the same kind waits again', async () => {
      await ask('price', 'hello');
      await expect.poll(() => heard).toEqual(['what?', 'what?']);
      expect(sent).toBe(5);
      release('count');
      await expect.poll(() => heard).toEqual(['what?', 'what?', total, total]);
    });

    await test.step('then all of them', async () => {
      release();
      await ask('count');
      await expect.poll(() => heard).toEqual(['what?', 'what?', total, total, 'what?', total]);
    });
  });

  test('the till comes back after a cut', async ({ page }) => {
    const total = `${(await shop.orders()).length} orders`, till = page.getByTestId('till'), count = page.getByRole('button', { name: 'Count' });
    const sent: string[] = [], cuts: (() => void)[] = [];
    let isOn = true, release = () => {};
    const released = new Promise<void>(resolve => { release = resolve; });
    await page.routeWebSocket('**/till?*', socket => {
      if (!isOn) return void socket.close({ code: 3001 });
      const server = socket.connectToServer();
      cuts.push(() => { void server.close(); void socket.close({ code: 3001 }); });
      socket.onMessage(async message => { sent.push(String(message)); await released; server.send(message); });
    });
    await page.goto(address());
    await expect(till).toHaveText('open');

    await test.step('an answer that is late', async () => {
      await count.click();
      await expect.poll(() => sent).toEqual(['count']);
      await expect(till).toHaveText('counting');
      release();
      await expect(till).toHaveText(total);
    });

    await test.step('no till for a while', async () => {
      isOn = false;
      for (const cut of cuts) cut();
      await expect(till).toHaveText('closed (3001)');
      isOn = true;
      await expect(till).toHaveText('open');
      await count.click();
      await expect(till).toHaveText(total);
    });
  });
});
