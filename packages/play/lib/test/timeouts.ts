/** The time a test, a hook or a fixture has left. A slot is shared by what runs on the same account: the test, its beforeEach hooks and fixtures. (See NOTICE.) */
import { red } from '../client/colors.ts';
import type { Location } from '../client/stack.ts';
import { deferred } from './util.ts';

const N = globalThis.__blinkrun;
export const never = 2147483647;

export interface Slot { timeout: number; elapsed: number }
export interface Runnable {
  type: 'test' | 'beforeAll' | 'afterAll' | 'beforeEach' | 'afterEach' | 'skip' | 'slow' | 'fixme' | 'fail' | 'teardown';
  location?: Location; slot?: Slot; fixture?: { title: string; phase: 'setup' | 'teardown'; location?: Location; slot?: Slot };
}
export class TestTimeoutError extends Error {}

/** The main process hears by when this worker has to say something, for a loop without an end says nothing: see `_limit` in runner/dispatcher.ts.
 *  `deadline`, `text`: what it was told last. */
export const limit = { deadline: 0, text: '', tell(_left: number | undefined, _text: string, _later: boolean) {} };
function tellLimit(running: Running) {
  // The hooks of a test share its time: another text for the same limit can wait.
  const endless = running.deadline === never, text = endless ? '' : textOf(running), same = Math.abs(running.deadline - limit.deadline) < 100;
  if (same && text === limit.text) return;
  if (!same) limit.deadline = running.deadline;
  limit.text = text;
  limit.tell(endless ? undefined : running.deadline - N.now(), text, same);
}

interface Running { runnable: Runnable; slot: Slot; start: number; deadline: number; timer: number; late: ReturnType<typeof deferred<never>> }

export class Timeouts {
  test: Slot;
  _ignored = false;
  _running?: Running;
  constructor(timeout: number) { this.test = { timeout, elapsed: 0 }; }
  ignore() { this._ignored = true; if (this._running) this._arm(this._running); }
  interrupt() { this._running?.late.reject(lateness(this._running)); }
  isExhausted(runnable: Runnable) { const slot = runnable.fixture?.slot || runnable.slot || this.test; return slot.timeout > 0 && slot.elapsed >= slot.timeout - 1; }
  async run(runnable: Runnable, callback: () => Promise<void>) {
    if (this._running) throw new Error('Internal error: duplicate runnable');
    const running: Running = this._running = { runnable, slot: runnable.fixture?.slot || runnable.slot || this.test, start: N.now(), deadline: never, timer: 0, late: deferred<never>() };
    try {
      this._arm(running);
      await Promise.race([callback(), running.late.promise]);
    } finally {
      if (running.timer) N.clearTimer(running.timer);
      running.timer = 0;
      N.limitScripts(never);
      running.slot.elapsed += N.now() - running.start;
      this._running = undefined;
    }
  }
  _arm(running: Running) {
    if (running.timer) N.clearTimer(running.timer);
    running.timer = 0;
    running.deadline = never;
    if (!this._ignored && running.slot.timeout) running.deadline = running.start + running.slot.timeout - running.slot.elapsed;
    N.limitScripts(running.deadline);
    tellLimit(running);
    if (running.deadline === never) return;
    const left = running.deadline - N.now() + 1;
    if (left <= 0) running.late.reject(lateness(running));
    else running.timer = N.setTimer(() => running.late.reject(lateness(running)), left, false);
  }
  slow() { this.setTimeout((this._running?.slot ?? this.test).timeout * 3); }
  setTimeout(timeout: number) { (this._running?.slot ?? this.test).timeout = timeout; if (this._running) this._arm(this._running); }
  deadline() { return this._running?.deadline ?? never; }
  type() { return this._running?.runnable.type ?? 'test'; }
}

function textOf({ runnable: { type, fixture }, slot: { timeout } }: Running): string {
  let message: string;
  if (fixture?.slot) message = `Fixture "${fixture.title}" timeout of ${timeout}ms exceeded during ${fixture.phase}.`;
  else if (type === 'test') message = !fixture ? `Test timeout of ${timeout}ms exceeded.` : fixture.phase === 'setup' ? `Test timeout of ${timeout}ms exceeded while setting up "${fixture.title}".` : `Tearing down "${fixture.title}" exceeded the test timeout of ${timeout}ms.`;
  else if (type === 'afterEach' || type === 'beforeEach') message = `Test timeout of ${timeout}ms exceeded while running "${type}" hook.`;
  else if (type === 'beforeAll' || type === 'afterAll') message = `"${type}" hook timeout of ${timeout}ms exceeded.`;
  else if (type === 'teardown') message = `Worker teardown timeout of ${timeout}ms exceeded${fixture ? ` while ${fixture.phase === 'setup' ? 'setting up' : 'tearing down'} "${fixture.title}"` : ''}.`;
  else message = `"${type}" modifier timeout of ${timeout}ms exceeded.`;
  return red(message);
}
function lateness(running: Running): Error {
  const { fixture, location } = running.runnable, error = new TestTimeoutError(textOf(running)), at = fixture?.slot ? fixture.location : location;
  error.name = '';
  error.stack = error.message + (at ? `\n    at ${at.file}:${at.line}:${at.column}` : '');
  return error;
}
