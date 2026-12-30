// The dispatcher with workers that only take time, on a clock of its own: how long a run would be, without waiting for it.
import type { Realm } from './realm.ts';

/** What a run of these files (`project/name` and milliseconds) would take, for how much of that tests wait for a worker, and how many workers it starts. */
export async function simulate({ N, requireModule, toRealm }: Realm, files: [string, number][], workers: number, longest: boolean, start = 300) {
  const { TestCase } = requireModule('blinkrun:test/suite.ts'), { Dispatcher, Failures } = requireModule('blinkrun:runner/dispatcher.ts'), { longestFirst } = requireModule('blinkrun:runner/order.ts');
  let now = 0, next = 1, started = 0;
  const events: { at: number; run: () => void }[] = [], ready = new Map<number, number>(), took = new Map(files.map(([name, ms]) => [name, ms]));
  const after = (ms: number, run: () => void) => { events.push({ at: now + ms, run }); };
  const clock = N.now;
  N.now = () => now;
  N.spawnWorker = () => { started++; ready.set(next, now + start); return next++; };
  N.send = (id: number, message: any) => {
    if (message.method === 'stop') return after(20, () => N.onEvent('workerexit', id, toRealm({ code: 0, signal: null, memory: null })));
    const { testId } = message.entries[0], ms = took.get(testId)!;
    after(Math.max(0, ready.get(id)! - now) + ms, () => N.onMessage(id, toRealm([
      ['testBegin', { testId, startWallTime: now }],
      ['testEnd', { testId, duration: ms, errors: [], status: 'passed', annotations: [], expectedStatus: 'passed', timeout: 0 }],
      ['done', { fatalErrors: [], skipTestsDueToSetupFailure: [], stoppedDueToUnhandledErrorInTestFail: false }],
    ])));
  };
  const projects = [...new Set(files.map(([name]) => name.split('/')[0]))].map(id => ({ id, project: { outputDir: '/tmp/blinkrun-simulated' } }));
  const config = { config: { workers, metadata: {}, maxFailures: 0 }, overrides: {}, projects, workerMemory: 0 };
  const groups = files.map(([name]) => { const test = new TestCase(name, () => {}, undefined, { file: name, line: 1, column: 1 }); test.id = name; return { workerHash: name.split('/')[0], file: name, repeatEachIndex: 0, projectId: name.split('/')[0], tests: [test] }; });
  const nothing = () => {}, dispatcher = new Dispatcher(config, { live: false, rebaselines: [], onTestBegin: nothing, onTestEnd: nothing, onError: (e: any) => { throw new Error(e.message); } }, new Failures(config));
  let over = false;
  void dispatcher.run(groups, new Map(), longest ? longestFirst(groups, config, new Map(files)) : undefined).then(() => { over = true; });
  for (;;) {
    await new Promise(resolve => setImmediate(resolve));
    if (over) break;
    events.sort((a, b) => a.at - b.at);
    const event = events.shift();
    if (!event) throw new Error('stuck');
    now = event.at; event.run();
  }
  N.now = clock;
  return { ms: now, full: dispatcher.full, started };
}
