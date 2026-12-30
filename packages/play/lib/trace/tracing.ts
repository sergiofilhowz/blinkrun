/** `context.tracing`, and what the runner does with it for every context of a test. (See NOTICE.) */
import { api, currentCall } from '../client/api.ts';
import * as path from '../node/path.ts';
import { makeFolder } from '../test/util.ts';
import { addSources, Recording } from './recording.ts';
import { Zip } from './zip.ts';

interface Options { snapshots?: boolean; screenshots?: boolean; sources?: boolean; title?: string }

/** Between `start` and `stop`. */
class State {
  options: Options;
  byRunner = false;
  current?: Recording;
  /** Recordings that ended, for their requests. */
  ended: Recording[] = [];
  constructor(options: Options) { this.options = options; }
}
export class Tracing {
  _owner: any;
  _state?: State;
  constructor(owner: any) { this._owner = owner; }
  start(options: Options = {}) {
    return api('tracing.start', 'Start tracing', async () => {
      if (this._state) throw new Error('Tracing has been already started');
      this._state = new State(options);
      this._begin(options.title);
    }, undefined, 'configuration');
  }
  startChunk(options: { title?: string } = {}) {
    return api('tracing.startChunk', 'Start tracing', async () => {
      if (!this._state) throw new Error('Must start tracing before starting a new chunk');
      this._end();
      this._begin(options.title);
    }, undefined, 'configuration');
  }
  stopChunk(options: { path?: string } = {}) { return api('tracing.stopChunk', 'Stop tracing', () => this._save(options.path), undefined, 'configuration'); }
  stop(options: { path?: string } = {}) {
    return api('tracing.stop', 'Stop tracing', async () => { await this._save(options.path); this._forget(); }, undefined, 'configuration');
  }
  group(name: string, options: { location?: { file: string; line?: number; column?: number } } = {}) { return api('tracing.group', `Trace "${name}"`, async () => { this._state?.current?.group(name, options.location, currentCall()); }); }
  groupEnd() { return api('tracing.groupEnd', 'Group end', async () => { this._state?.current?.groupEnd(); }, undefined, 'groupEnd'); }

  /** The runner's own, for one test after the other. */
  _follow(options: Options, title: string): Recording | undefined {
    if (this._state && !this._state.byRunner) return;
    this._state ??= Object.assign(new State(options), { byRunner: true });
    return this._begin(title);
  }
  _leave(recording: Recording) { if (this._state?.current === recording) this._end(); }
  /** What the runner recorded is its to free, when it knows how the test ended. */
  _closed() { if (this._state && !this._state.byRunner) { this._end(); this._forget(); } }

  _begin(title: string | undefined): Recording { const { options, ended } = this._state!; this._state!.current = new Recording(this._owner, options, title, ended.map(({ _native }) => _native).filter(Boolean)); return this._state!.current; }
  /** The recording that runs, ended: whoever takes it frees it. */
  _end(): Recording | undefined {
    const recording = this._state?.current;
    if (!recording) return;
    recording.stop();
    this._state!.current = undefined;
    this._state!.ended.push(recording);
    return recording;
  }
  _forget() { for (const recording of this._state?.ended ?? []) recording.free(); this._state = undefined; }
  async _save(file: string | undefined) {
    const recording = this._end();
    if (!file) return;
    if (!recording) throw new Error('Must start tracing before stopping');
    file = path.resolve(file);
    makeFolder(path.dirname(file));
    await save(file, [recording], !!this._state!.options.sources, () => {});
  }
}

/** Of a context; that of `request` is only the runner's. */
export const tracingOf = (owner: any): Tracing => (owner._tracing ??= new Tracing(owner));

export async function save(file: string, recordings: Recording[], withSources: boolean, more: (zip: Zip, sources: Set<string> | undefined) => void) {
  const zip = new Zip(file), sources = withSources ? new Set<string>() : undefined;
  try {
    more(zip, sources);
    for (let i = 0; i < recordings.length; i++) await recordings[i].write(zip, recordings.length > 1 || more.length ? `${i}-` : '', sources);
    if (sources) addSources(zip, sources);
  } finally { zip.end(); }
}

