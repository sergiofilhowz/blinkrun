/** One page with all tests, their steps, errors and attachments. Our own page, not Playwright's: small, no scripts from elsewhere, opens from the disk.
 *  The options are Playwright's: outputFolder, open, attachmentsBaseURL, title. Traces open in Playwright's viewer, if the project has that package. */
import { bold, cyan, red, stripAnsi } from '../../client/colors.ts';
import * as path from '../../node/path.ts';
import type { Suite, TestCase } from '../../test/suite.ts';
import { makeFolder, sha1, writeFile } from '../../test/util.ts';
import { formatError, line } from './base.ts';

const N = globalThis.__blinkrun;

export class Html {
  _options: any;
  _config: any;
  _suite!: Suite;
  _folder = '';
  _open = 'on-failure';
  _errors: any[] = [];
  _result?: { ok: boolean };
  constructor(options: any) { this._options = options; }
  version() { return 'v2'; }
  printsToStdio() { return false; }
  onConfigure(config: any) { this._config = config; }
  onBegin(suite: Suite) {
    this._suite = suite;
    const { env } = globalThis.process, given = env.PLAYWRIGHT_HTML_OUTPUT_DIR || env.PLAYWRIGHT_HTML_REPORT;
    this._folder = given ? path.resolve(given) : path.resolve(this._options.configDir, this._options.outputFolder ?? path.join(packageFolder(this._options.configDir), 'playwright-report'));
    this._open = env.PLAYWRIGHT_HTML_OPEN || env.PW_TEST_HTML_REPORT_OPEN || this._options.open || 'on-failure';
    const within = (outer: string, inner: string) => { const relative = path.relative(outer, inner); return !!relative && !relative.startsWith('..'); };
    for (const outputDir of new Set<string>(this._config.projects.map((p: any) => p.outputDir))) {
      if (!within(this._folder, outputDir) && !within(outputDir, this._folder)) continue;
      line(red('Configuration Error: HTML reporter output folder clashes with the tests output folder:'));
      line(`\n    html reporter folder: ${bold(this._folder)}\n    test results folder: ${bold(outputDir)}\n`);
      line('HTML reporter will clear its output directory prior to being generated, which will lead to the artifact loss.\n');
    }
  }
  onError(error: any) { this._errors.push(error); }
  async onEnd(result: any) {
    N.fs.remove(this._folder);
    makeFolder(this._folder);
    const data = path.join(this._folder, 'data'), base = globalThis.process.env.PLAYWRIGHT_HTML_ATTACHMENTS_BASE_URL || this._options.attachmentsBaseURL || 'data/', known = new Map<string, string>();
    const attach = ({ name, contentType, path: file, body }: any) => {
      if (file) {
        let to = known.get(file);
        if (!to && N.fs.stat(file, true)) {
          to = sha1(file) + path.extname(file);
          makeFolder(data);
          N.fs.copyFile(file, path.join(data, to));
          known.set(file, to);
        }
        return to ? { name, type: contentType, url: base + to } : { name, type: contentType, text: `(missing) ${file}` };
      }
      if (!body) return { name, type: contentType };
      if (/^(text\/|application\/json)/.test(contentType)) return { name, type: contentType, text: body.toString().slice(0, 100000) };
      const to = sha1(name + known.size) + (extensions[contentType] ?? '.bin');
      known.set(to, to);
      writeFile(path.join(data, to), body);
      return { name, type: contentType, url: base + to };
    };
    const viewer = this._suite.allTests().some(test => test.results.some(({ attachments }) => attachments.some(isTrace))) && this._viewer();
    const place = (location: any) => (location ? `${path.relative(this._config.rootDir, location.file)}:${location.line}` : undefined);
    const error = (each: any) => stripAnsi(formatError(each).message);
    const steps = (list: any[]): any => list.map(step => ({ t: step.title, d: step.duration, l: place(step.location), e: step.error && stripAnsi(step.error.message ?? step.error.value ?? ''), s: step.steps.length ? steps(step.steps) : undefined }));
    const tests: any[] = [];
    this._suite.forEachTest((test: TestCase) => {
      const [, project, file, ...titles] = test.titlePath();
      tests.push({
        id: test.id, project, file, title: titles, at: place(test.location), tags: test.tags, outcome: test.outcome(), ms: test.results.reduce((sum, each) => sum + each.duration, 0), notes: test.annotations.map(({ type, description }) => [type, description]),
        results: test.results.map(each => ({
          status: each.status, ms: each.duration, worker: each.workerIndex, errors: each.errors.map(error), steps: steps(each.steps), files: each.attachments.filter((a: any) => a.name[0] !== '_').map(attach),
          out: [...each.stdout, ...each.stderr].join('').slice(0, 100000),
        })),
      });
    });
    const report = { title: globalThis.process.env.PLAYWRIGHT_HTML_TITLE || this._options.title || 'Test report', begin: result.startTime.toISOString(), ms: result.duration, status: result.status, errors: this._errors.map(error), viewer, tests };
    writeFile(path.join(this._folder, 'index.html'), page.replace('/*style*/', () => style).replace('/*data*/', () => JSON.stringify(report).replace(/</g, '\\u003c')).replace('/*script*/', () => `(${script})()`));
    this._result = { ok: result.status === 'passed' };
  }
  /** Playwright's viewer beside the report, as in its own: it needs a server, for its worker (`npx playwright show-report`). */
  _viewer(): boolean {
    let core: string | undefined;
    for (let at = this._options.configDir; !core; ) {
      // The test package may be the only one that the project sees; its neighbours have the others.
      for (const names of [['playwright-core'], ['playwright', '../playwright-core'], ['@playwright/test', '../../playwright', '../playwright-core']]) {
        let folder: string | undefined = path.join(at, 'node_modules');
        for (const name of names) { folder = path.join(folder, name); if (!N.fs.stat(folder, true)) { folder = undefined; break; } folder = N.fs.realpath(folder); }
        if (folder) { core = folder; break; }
      }
      const up = path.dirname(at);
      if (up === at) break;
      at = up;
    }
    const from = core && path.join(core, 'lib/vite/traceViewer'), to = path.join(this._folder, 'trace');
    if (!from || !N.fs.stat(from, true)) return false;
    for (const part of ['', 'assets']) {
      makeFolder(path.join(to, part));
      for (const [name] of N.fs.readdir(path.join(from, part))) if (name !== 'assets' && !/\.map$|watch|xtermModule/.test(name)) N.fs.copyFile(path.join(from, part, name), path.join(to, part, name));
    }
    return true;
  }
  async onExit() {
    const { env, stdin } = globalThis.process;
    if (env.CI || !this._result || !stdin.isTTY || this._options._mode !== 'test') return;
    const file = path.join(this._folder, 'index.html');
    if (this._open === 'always' || (!this._result.ok && this._open === 'on-failure')) N.process.spawn({ file: 'xdg-open', args: [file], env: N.process.env, stdio: ['ignore', 'ignore', 'ignore'], detached: true } as any, () => {});
    line(`\nHTML report: ${cyan(path.relative(N.process.cwd(), file))}`);
  }
}
const isTrace = ({ name, contentType, path: file }: any) => name === 'trace' && contentType === 'application/zip' && !!file;
const extensions: Record<string, string> = { 'image/png': '.png', 'image/jpeg': '.jpg', 'video/webm': '.webm', 'application/zip': '.zip', 'application/pdf': '.pdf' };
function packageFolder(dir: string): string {
  for (let at = dir; ; ) { if (N.fs.stat(path.join(at, 'package.json'), true)) return at; const up = path.dirname(at); if (up === at) return dir; at = up; }
}

const style = `:root{color-scheme:light dark;--line:light-dark(#d9dce1,#31353c);--soft:light-dark(#f4f5f7,#1b1e23);--dim:light-dark(#5b6270,#9aa2b1);--good:light-dark(#13713f,#57c98a);--bad:light-dark(#b3261e,#ff8a80);--odd:light-dark(#8a5300,#f0b45a)}
*{box-sizing:border-box}body{margin:0;font:14px/1.45 system-ui,sans-serif;background:light-dark(#fff,#121417);color:light-dark(#16191f,#e4e7ec)}main{max-width:1100px;margin:auto;padding:20px 16px 60px}h1{font-size:19px;margin:0 0 4px}
header p,.dim{color:var(--dim);margin:0}nav{position:sticky;top:0;background:inherit;padding:12px 0;display:flex;flex-wrap:wrap;gap:6px;background:light-dark(#fff,#121417);z-index:1}nav input{flex:1 1 220px;font:inherit;padding:7px 10px;border:1px solid var(--line);border-radius:7px;background:none;color:inherit}
nav button{font:inherit;padding:7px 11px;border:1px solid var(--line);border-radius:7px;background:none;color:inherit;cursor:pointer}nav button[aria-pressed=true]{background:var(--soft);font-weight:600;border-color:currentColor}
section{border:1px solid var(--line);border-radius:9px;margin:0 0 12px;overflow:hidden}h2{font-size:13px;margin:0;padding:8px 12px;background:var(--soft)}details.test{border-top:1px solid var(--line)}summary{cursor:pointer}details.test>summary{padding:7px 12px;display:flex;gap:9px;align-items:baseline;list-style:none}
.name{flex:1;overflow-wrap:anywhere}.time{color:var(--dim);font-variant-numeric:tabular-nums}.expected{color:var(--good)}.unexpected,.error{color:var(--bad)}.flaky{color:var(--odd)}.skipped{color:var(--dim)}.body{padding:2px 12px 14px 34px}h3{font-size:13px;margin:14px 0 6px}
pre{margin:6px 0;padding:10px;background:var(--soft);border-radius:7px;overflow:auto;font:12px/1.5 ui-monospace,monospace;white-space:pre-wrap;overflow-wrap:anywhere}.step{padding:1px 0}.step .step,.step>div{margin-left:18px}img,video{max-width:100%;border:1px solid var(--line);border-radius:7px;display:block;margin:6px 0}
.tag{font-size:12px;color:var(--dim);border:1px solid var(--line);border-radius:9px;padding:0 7px;white-space:nowrap}`;
const page = `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>Test report</title><style>/*style*/</style></head>
<body><main></main><script type="application/json" id="report">/*data*/</script><script>/*script*/</script></body></html>
`;
// Runs in the page. Tests are drawn when they are opened: a report of thousands stays quick.
const script = String.raw`function () {
  const report = JSON.parse(document.getElementById('report').textContent), main = document.querySelector('main');
  document.title = report.title;
  const el = (tag, props, ...children) => { const e = Object.assign(document.createElement(tag), props); e.append(...children.filter(c => c !== undefined && c !== null)); return e; };
  const time = ms => ms < 0 ? '' : ms < 1000 ? Math.round(ms) + 'ms' : ms < 60000 ? (ms / 1000).toFixed(1) + 's' : (ms / 60000).toFixed(1) + 'm';
  const marks = { expected: '\u2713', unexpected: '\u2718', flaky: '\u00b1', skipped: '\u2013' }, names = { all: 'All', expected: 'Passed', unexpected: 'Failed', flaky: 'Flaky', skipped: 'Skipped' };
  const count = {};
  for (const t of report.tests) count[t.outcome] = (count[t.outcome] || 0) + 1;
  main.append(el('header', {}, el('h1', {}, report.title), el('p', {}, new Date(report.begin).toLocaleString() + ' \u00b7 ' + time(report.ms) + ' \u00b7 ' + report.status)));
  const search = el('input', { type: 'search', placeholder: 'Search title, file, project, @tag', ariaLabel: 'Search tests' }), list = el('div');
  const buttons = Object.keys(names).filter(n => n === 'all' || count[n]).map(n => { const b = el('button', { type: 'button' }, names[n] + ' ' + (n === 'all' ? report.tests.length : count[n])); b.onclick = () => { filter = n; draw(); }; b.dataset.name = n; return b; });
  let filter = 'all';
  main.append(el('nav', {}, search, ...buttons));
  for (const error of report.errors) main.append(el('pre', { className: 'error' }, error));
  main.append(list);
  const step = s => {
    const label = [el('span', { className: s.e !== undefined ? 'error' : '' }, s.t), ' ', el('span', { className: 'time' }, time(s.d)), s.l ? el('span', { className: 'dim' }, '  ' + s.l) : ''];
    if (!s.s) return el('div', { className: 'step' }, ...label);
    const d = el('details', { className: 'step', open: s.e !== undefined }, el('summary', {}, ...label));
    const fill = () => { if (!d.dataset.full) { d.dataset.full = 1; d.append(...s.s.map(step)); } };
    d.ontoggle = fill; if (d.open) fill();
    return d;
  };
  const file = f => {
    const title = el('div', { className: 'dim' }, f.url ? el('a', { href: f.url }, f.name) : f.name);
    if (f.url && f.type.startsWith('image/')) return el('div', {}, title, el('a', { href: f.url }, el('img', { src: f.url, alt: f.name, loading: 'lazy' })));
    if (f.url && f.name === 'trace' && f.type === 'application/zip') title.append(' \u00b7 ', report.viewer && location.protocol !== 'file:' ? el('a', { href: 'trace/index.html?trace=' + encodeURIComponent(new URL(f.url, location).href), target: '_blank' }, 'View trace') : 'npx playwright show-trace <file>');
    if (f.url && f.type.startsWith('video/')) return el('div', {}, title, el('video', { src: f.url, controls: true, preload: 'metadata' }));
    return el('div', {}, title, f.text ? el('pre', {}, f.text) : '');
  };
  const body = t => {
    const all = el('div', { className: 'body' }, el('p', { className: 'dim' }, t.at));
    for (const [type, text] of t.notes) all.append(el('p', {}, type + (text ? ': ' + text : '')));
    t.results.forEach((r, i) => {
      if (t.results.length > 1) all.append(el('h3', {}, (i ? 'Retry #' + i : 'Run') + ' \u00b7 ' + r.status + ' \u00b7 ' + time(r.ms)));
      for (const e of r.errors) all.append(el('pre', { className: 'error' }, e));
      if (r.steps.length) all.append(el('h3', {}, 'Steps'), ...r.steps.map(step));
      if (r.files.length) all.append(el('h3', {}, 'Attachments'), ...r.files.map(file));
      if (r.out) all.append(el('h3', {}, 'Output'), el('pre', {}, r.out));
    });
    return all;
  };
  function draw() {
    const words = search.value.toLowerCase().split(/\s+/).filter(Boolean), files = new Map();
    for (const b of buttons) b.ariaPressed = String(b.dataset.name === filter);
    for (const t of report.tests) {
      const text = (t.title.join(' ') + ' ' + t.file + ' ' + t.project + ' ' + t.tags.join(' ')).toLowerCase();
      if ((filter !== 'all' && t.outcome !== filter) || !words.every(w => text.includes(w))) continue;
      if (!files.has(t.file)) files.set(t.file, []);
      files.get(t.file).push(t);
    }
    list.replaceChildren(...[...files].map(([name, tests]) => el('section', {}, el('h2', {}, name), ...tests.map(t => {
      const d = el('details', { className: 'test', id: t.id }, el('summary', {}, el('span', { className: t.outcome, ariaLabel: names[t.outcome] }, marks[t.outcome]), el('span', { className: 'name' }, t.title.join(' \u203a ')), t.project ? el('span', { className: 'tag' }, t.project) : '', el('span', { className: 'time' }, time(t.ms))));
      d.ontoggle = () => { if (d.open && !d.dataset.full) { d.dataset.full = 1; d.append(body(t)); } };
      return d;
    }))));
    if (!files.size) list.append(el('p', { className: 'dim' }, 'No tests match.'));
  }
  search.oninput = draw;
  if (count.unexpected) filter = 'unexpected';
  draw();
}`;
