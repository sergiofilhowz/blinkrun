// Pages that are pretended: enough for fixtures and the runner, and for what the library alone costs. Nothing is drawn, nothing runs in them, every
// action and every `expect` succeeds at once.
import type { Realm } from './realm.ts';

const png = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8/5+hHgAHggJ/PchI7wAAAABJRU5ErkJggg==', 'base64');

export function addFake({ N, native, toRealm }: Realm) {
  let next = 1;
  const emit = (name: string, target: number, data?: any) => { N.setAsyncContext(undefined); N.onEvent(name, target, toRealm(data)); };
  const pages = new Map<number, number>();
  const table: Record<string, (...args: any[]) => any> = {
    newContext: async () => next++,
    closeContext: async (id: number) => { for (const [page, context] of pages) if (context === id) { pages.delete(page); emit('close', page); } emit('close', id); },
    screenshot: async () => png,
    newPage: async (context: number) => { const page = next++; pages.set(page, context); emit('page', context, { page, frame: next++, opener: 0, url: 'about:blank', viewport: null }); return page; },
    act: async () => null, expect: async (_frame: number, _selector: string, _expression: string, { isNot }: any) => ({ matches: !isNot }),
    startTrace: () => next++, stopTrace() {}, traceCall() {}, traceSnapshot() {}, freeTrace() {}, readTrace: async () => [],
  };
  for (const [name, run] of Object.entries(table)) N[name] ??= native(run);
}
