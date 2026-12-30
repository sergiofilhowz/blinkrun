// A reporter that writes down all it is told, without what changes from run to run. The same file runs under Playwright and here.
import * as fs from 'node:fs';
import * as path from 'node:path';

const clean = text => text.replace(/\x1b\[[0-9;]*m/g, '');
export default class Dump {
  lines = [];
  say(text) { this.lines.push(text); }
  place(location) { return location ? `${path.relative(this.config.rootDir, location.file)}:${location.line}:${location.column}` : '-'; }
  error(error, by, frames = 50) {
    if (error.value !== undefined) this.say(`${by}value ${clean(error.value)}`);
    // The library's own frames are nobody's business; how functions without a name are called differs between engines.
    const stack = clean(error.stack ?? '').split('\n').filter(line => !/node:internal|\/node_modules\//.test(line)).map(line => line.replace(/at (?!async).* \((.*)\)$/, 'at $1').replace(this.config.rootDir + '/', ''))
      .filter(line => !/^ +at /.test(line) || frames-- > 0).join('\n');
    if (error.message !== undefined) this.say(`${by}message ${clean(error.message)}\n${by}stack ${stack}\n${by}at ${this.place(error.location)}`);
    if (error.snippet) this.say(`${by}snippet\n${clean(error.snippet)}`);
    if (error.cause) this.error(error.cause, by + '  cause ');
  }
  onBegin(config, suite) {
    this.config = config;
    const { workers, version, configFile, rootDir, projects, metadata, reporter, webServer, ...rest } = config;
    void version; void configFile; void rootDir; void reporter; void webServer;
    this.say(`config ${JSON.stringify(rest, (_, value) => (value instanceof RegExp ? String(value) : value))} workers=${workers} actual=${metadata.actualWorkers}`);
    for (const p of projects) this.say(`project ${JSON.stringify({ ...p, outputDir: path.relative(rootDir, p.outputDir), testDir: path.relative(rootDir, p.testDir), snapshotDir: path.relative(rootDir, p.snapshotDir) }, (_, value) => (value instanceof RegExp ? String(value) : value))}`);
    const visit = (suite, by) => {
      this.say(`${by}${suite.type} "${suite.title}" ${this.place(suite.location)}`);
      for (const entry of suite.entries()) if (entry.type === 'test') this.say(`${by}  test "${entry.title}" ${this.place(entry.location)} id=${entry.id} timeout=${entry.timeout} retries=${entry.retries} expected=${entry.expectedStatus} tags=${entry.tags} repeat=${entry.repeatEachIndex} ${JSON.stringify(this.notes(entry.annotations))} ${entry.titlePath().join('|')}`); else visit(entry, by + '  ');
    };
    visit(suite, '');
  }
  notes(annotations) { return annotations.map(({ type, description, location }) => [type, description, this.place(location)]); }
  onTestBegin(test, result) { this.say(`begin ${test.titlePath().slice(1).join('|')} retry=${result.retry} worker=${result.workerIndex}/${result.parallelIndex}`); }
  onStdOut(chunk, test) { this.say(`out ${test?.title} ${JSON.stringify(clean(chunk.toString()))}`); }
  onStdErr(chunk, test) { this.say(`err ${test?.title} ${JSON.stringify(clean(chunk.toString()))}`); }
  onError(error) { this.say('error'); this.error(error, '  '); }
  onTestEnd(test, result) {
    this.say(`end ${test.titlePath().slice(1).join('|')} ${result.status} expected=${test.expectedStatus} outcome=${test.outcome()} timeout=${test.timeout} worker=${result.workerIndex} ${JSON.stringify(this.notes(test.annotations))} ${JSON.stringify(this.notes(result.annotations))}`);
    for (const error of result.errors) this.error(error, '  ');
    const steps = (list, by) => {
      for (const step of list) {
        this.say(`${by}step ${step.category} "${clean(step.title)}" ${step.title === 'Create context' ? '' : this.place(step.location)}${step.duration < 0 ? ' unfinished' : ''}${step.attachments.length ? ` files=${step.attachments.map(a => a.name)}` : ''}${step.annotations?.length ? ' ' + JSON.stringify(this.notes(step.annotations)) : ''}`);
        // Which callers an engine still knows behind an `await` differs.
        if (step.error) this.error(step.error, by + '  ! ', 1);
        steps(step.steps, by + '  ');
      }
    };
    if (process.env.DUMP_STEPS !== '0') steps(result.steps, '  ');
    for (const a of result.attachments) {
      this.say(`  file ${a.name} ${a.contentType} ${a.path ? path.relative(this.config.rootDir, a.path).replace(/[0-9a-f]{40}/, '<sha1>') : ''} ${a.body ? clean(a.body.toString()) : ''}`);
      if (a.path && a.contentType.startsWith('text/')) this.say(fs.readFileSync(a.path, 'utf8'));
    }
  }
  onEnd(result) { this.say(`finished ${result.status}`); }
  onExit() { fs.writeFileSync(process.env.DUMP_FILE, this.lines.join('\n') + '\n'); }
  printsToStdio() { return false; }
}
