/** The test that runs now, if any. Alone in a file: `expect` works without a test too. */
import { AsyncLocalStorage } from '../node/async_hooks.ts';

let running: any;
export const currentTestInfo = (): any => running;
export function setCurrentTestInfo(info: any) { running = info; }
/** The step a call belongs to; it follows promises. */
export const stepZone = new AsyncLocalStorage();
