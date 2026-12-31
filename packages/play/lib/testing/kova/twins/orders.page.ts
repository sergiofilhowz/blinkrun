import { expect, type Locator, type Page } from '@playwright/test';

/** A shop of its own for the tests of a file, with two orders in it. */
export class Shop {
  id = '';
  async begin() {
    this.id = (await this.ask('POST', '', {})).id;
    await this.add({ customer: 'Ada' });
    await this.add({ customer: 'Grace', kind: 'coffee' });
  }
  async end() { if (this.id) await this.ask('DELETE', `/${this.id}`); }
  address() { return `/?shop=${this.id}`; }
  add(order: { customer: string; kind?: string; gift?: boolean }) { return this.ask('POST', `/${this.id}/orders`, { kind: 'tea', gift: false, ...order }); }
  orders(): Promise<any[]> { return this.ask('GET', `/${this.id}/orders`); }
  /** How many pages show its orders now. */
  visitors(): Promise<number> { return this.ask('GET', `/${this.id}/visitors`); }
  /** How often its till was asked to count. */
  counts(): Promise<number> { return this.ask('GET', `/${this.id}/counts`); }
  private async ask(method: string, path: string, body?: any) {
    return (await fetch(`${process.env.SHOP}/api/shops${path}`, { method, body: body && JSON.stringify(body), headers: { 'content-type': 'application/json' } })).json();
  }
}

export class OrdersPage {
  readonly page: Page;
  readonly customer: Locator;
  readonly save: Locator;
  readonly status: Locator;
  readonly rows: Locator;
  constructor(page: Page) {
    this.page = page;
    this.customer = page.getByLabel('Customer');
    this.save = page.getByRole('button', { name: 'Save', exact: true });
    this.status = page.getByRole('status');
    this.rows = page.getByRole('list', { name: 'Orders' }).getByRole('listitem');
  }
  async open(shop: Shop) {
    await this.page.goto(shop.address());
    await expect(this.row('Ada')).toBeVisible();
  }
  row(customer: string) { return this.rows.filter({ hasText: customer }); }
  async order(customer: string) {
    await this.customer.fill(customer);
    await this.save.click();
    await expect(this.status).toHaveText(`Saved the order of ${customer}`);
  }
}
