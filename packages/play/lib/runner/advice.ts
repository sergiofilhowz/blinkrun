/** A number of workers that somebody chose for Chromium leaves most of the machine idle here. One line says so, when this run has shown it. */
const FULL = 0.75, IDLE = 0.6;

/** Of a run long enough to tell. `ms`: how long the tests ran; `full`: for how much of that tests waited for a worker; `cpu`: ms of CPU that all of it took. */
export function advice(workers: number, better: number, cpus: number, run: { ms: number; full: number; cpu: number }): string | undefined {
  const busy = run.cpu / (run.ms * cpus);
  if (workers >= better || run.full < run.ms * FULL || busy >= IDLE) return;
  return `  ${workers} worker${workers > 1 ? 's' : ''} (from the config) kept ${cpus} CPU${cpus > 1 ? 's' : ''} ${Math.round(busy * 100)}% busy. Without that number blinkrun takes ${better}: try --workers=${better}`;
}
