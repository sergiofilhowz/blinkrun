#!/usr/bin/env python3
"""Runs tests of test262 in Chromium 145, to tell our failures from the browser's own.

    tools/chromium262.py < paths > cmd/test262/chromium.txt

Reads lines `test/… mode …`, as cmd/test262 writes them, and prints `path mode` for each that Chromium
fails too. Module tests aren't run.
"""
import json
import os
import pathlib
import re
import select
import signal
import subprocess
import sys

here = pathlib.Path(__file__).resolve().parent
root = here.parent.parent.parent
suite = root / ".suites/test262"

RUN = r"""(async () => {
  const jobs = %s, harness = %s, failed = [];
  for (const [name, source, includes, isStrict, isAsync, negative] of jobs) {
    const frame = document.createElement('iframe');
    document.body.append(frame);
    const w = frame.contentWindow;
    let done;
    const finished = new Promise((resolve) => { done = resolve; });
    w.print = (text) => { text = String(text); if (text.startsWith('Test262:AsyncTestComplete')) done(''); else if (text.startsWith('Test262:')) done(text); };
    if (!w.SharedArrayBuffer) Object.defineProperty(w, 'SharedArrayBuffer', { value: new w.WebAssembly.Memory({ shared: true, initial: 0, maximum: 1 }).buffer.constructor, writable: true, configurable: true });
    const realm = (v) => ({ global: v, gc() {}, detachArrayBuffer(b) { v.structuredClone(b, { transfer: [b] }); }, evalScript(s) { return v.eval(s); },
      createRealm() { const f = document.createElement('iframe'); document.body.append(f); return realm(f.contentWindow); }, agent: {} });
    w.$262 = realm(w);
    let error = '';
    const run = (source) => {
      let thrown = null;
      w.onerror = (m, u, l, c, e) => { thrown = e ?? { name: '', message: m }; return true; };
      const script = w.document.createElement('script');
      script.textContent = source;
      w.document.documentElement.append(script);
      return thrown === null ? '' : `${thrown.name ?? thrown.constructor?.name ?? ''}: ${thrown.message}`;
    };
    try {
      for (const file of ['assert.js', 'sta.js', ...includes, ...(isAsync ? ['doneprintHandle.js'] : [])]) run(harness[file]);
      error = run((isStrict ? '"use strict";\n' : '') + source);
    } catch (e) { error = String(e); }
    if (negative) error = error ? '' : 'did not throw';
    else if (!error && isAsync) error = await Promise.race([finished, new Promise((r) => setTimeout(r, 3000, 'timeout'))]);
    if (error) failed.push(name + '\t' + error.slice(0, 200));
    frame.remove();
    for (const f of document.querySelectorAll('iframe')) f.remove();
  }
  return failed;
})()"""

jobs = []
harness = {}


def helper(name):
    harness.setdefault(name, (suite / "harness" / name).read_text(encoding="utf-8"))


for name in ("assert.js", "sta.js", "doneprintHandle.js"):
    helper(name)
for line in sys.stdin.buffer.read().decode("utf-8", "replace").splitlines():
    found = re.match(r"(test/\S+\.js) (\w+)", line)
    if not found:
        continue
    source = (suite / found[1]).read_text(encoding="utf-8")
    head = source[source.find("/*---") : source.find("---*/")]
    if "module" in re.findall(r"flags:.*", head + "\nflags:")[0]:
        continue
    includes = re.findall(r"[\w-]+(?:/[\w-]+)*\.js", " ".join(re.findall(r"includes:((?:.*\n(?:\s+- .*\n?)*))", head)))
    for name in includes:
        helper(name)
    flags = re.findall(r"flags:.*", head + "\nflags:")[0]
    jobs.append([f"{found[1]} {found[2]}", source, includes, found[2] == "strict", "async" in flags, "negative:" in head])
show = "--messages" in sys.argv


def stop():
    """Ends the browser: by the end of its input, or the hard way when a page never answers."""
    global oracle
    if oracle:
        oracle.stdin.close()
        for how in (None, signal.SIGTERM, signal.SIGKILL):
            if how:
                os.killpg(oracle.pid, how)
            try:
                oracle.wait(10)
                break
            except subprocess.TimeoutExpired:
                pass
    oracle = None


def ask(part):
    """The failures among some tests; None when they take the browser down or never end."""
    global oracle
    if oracle is None:
        oracle = subprocess.Popen([root / "tools/oracle/oracle.sh"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                  stderr=subprocess.DEVNULL, start_new_session=True)
    used = {"assert.js", "sta.js", "doneprintHandle.js", *(name for job in part for name in job[2])}
    run = RUN % (json.dumps(part), json.dumps({name: harness[name] for name in used}))
    job = {"html": "<!doctype html><body>", "origin": "http://localhost:5200", "locale": "en-US", "timezone": "UTC",
           "eval": run}
    try:
        oracle.stdin.write(json.dumps(job).encode() + b"\n")
        oracle.stdin.flush()
        # An answer comes in one piece, at the end.
        if select.select([oracle.stdout], [], [], 20 + 3 * len(part))[0]:
            answer = json.loads(oracle.stdout.readline())
            if "eval" in answer:
                return answer["eval"]
    except (BrokenPipeError, ValueError):
        pass
    stop()
    return None


oracle = None
for i in range(0, len(jobs), 20):
    part = jobs[i : i + 20]
    failures = ask(part)
    if failures is None:
        failures = []
        for job in part:
            alone = ask([job])
            failures += [f"{job[0]}\tended the browser or never ends"] if alone is None else alone
    for failure in failures:
        print(failure if show else failure.split("\t")[0], flush=True)
stop()
