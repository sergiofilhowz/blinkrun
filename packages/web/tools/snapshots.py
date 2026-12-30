#!/usr/bin/env python3
"""Writes down what Playwright's snapshotter sees in Chromium of pages/snapshots/page.html after each of steps.mjs: steps.txt has a
line for each snapshot, the tree, the document type, the address and the rewritten sheets."""
import json, os, re, subprocess

WEB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.dirname(os.path.dirname(WEB))
CORE = os.environ.get('PLAYWRIGHT_CORE') or f'{ROOT}/.suites/playwright-core'
source = open(f'{CORE}/lib/server/trace/recorder/snapshotterInjected.js').read()
streamer = source[source.index('function frameSnapshotStreamer'):source.rindex('// Annotate the CommonJS')]
job = {
    'html': open(f'{WEB}/pages/snapshots/page.html').read(), 'origin': 'http://localhost:5200', 'files': f'{WEB}/pages/files',
    'width': 800, 'height': 600,
    'eval': '''(async () => {
        %s
        frameSnapshotStreamer("streamer", true);
        const byId = (id) => document.getElementById(id);
        let target = null, last = null;
        streamer.markIframe(byId("frame"), "frame@1");
        const steps = %s;
        const lines = [];
        const take = () => {
            const s = streamer.captureSnapshot(false);
            lines.push([JSON.stringify(s.html), s.doctype, s.url, JSON.stringify(s.resourceOverrides)].join("\\t"));
        };
        take();
        for (const step of steps) {
            const before = target;
            step();
            if (target !== before) {
                if (before) delete before.__playwright_target__;
                target.__playwright_target__ = "call@7";
            }
            await new Promise((done) => requestAnimationFrame(() => setTimeout(done)));
            take();
        }
        return lines.join("\\n") + "\\n";
    })()''' % (streamer, open(f'{WEB}/pages/snapshots/steps.mjs').read()),
}
done = subprocess.run([f'{ROOT}/tools/oracle/oracle.sh'], input=json.dumps(job) + '\n', capture_output=True, text=True,
                      env={**os.environ, 'ORACLE_DIR': WEB})
answer = json.loads(done.stdout.splitlines()[0])
if answer.get('eval') is None:
    raise SystemExit(f"{answer['errors']} {done.stderr}")
open(f'{WEB}/pages/snapshots/steps.txt', 'w').write(answer['eval'])
