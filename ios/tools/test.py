#!/usr/bin/env python3
"""Runs an app's own tests, built with Blinkrun's modules, some in each process and several processes at once.

    test.py RUN [--jobs N] [--only WORDS] [--time SECONDS] [--json FILE]

RUN is the folder that build.py made, OUT/run, or a program and its first words. The tests of XCTest and those of Swift Testing
are both run. A test that asks for something not ready yet ends its process (`unready`, exit 86): it is counted by what it asked
for, and the tests after it go on in a new one. The same for a test that crashes or that takes longer than --time. Each process has its own home, so no two write the same settings.
How long each took is kept beside the program, in `times.json`: the next time the long ones begin first, few in each process.
Where a crash was is not said, as it takes half a minute each: SWIFT_BACKTRACE=enable=yes says it.
"""
import argparse
import collections
import contextlib
import json
import os
import plistlib
import queue
import re
import resource
import shutil
import subprocess
import sys
import tempfile
import threading
import time

# How many tests a process gets at most, and how many seconds of them, by what each took the last time.
EACH, LONG = 30, 5
STARTED = re.compile(r"Test Case '([\w.]+)' started")
ENDED = re.compile(r"Test Case '([\w.]+)' (passed|failed|skipped) \(([\d.]+) seconds\)")
WRONG = re.compile(r'(\S+?:\d+): error: ([\w.]+) : (.*)')
SKIPPED = re.compile(r': Test skipped(?: - (.*))?$')
UNREADY = re.compile(r'blinkrun: not ready yet: (.*)')
OPEN = 'blinkrun: the app is open'
FATAL = re.compile(r'(?:Fatal error|fatal error|Precondition failed)[^\n]*|[^\n]*: Fatal error[^\n]*')


FELL = re.compile(r'Program crashed: |^Thread \d+.* crashed:$|^Simultaneous accesses|[Ff]atal error|^Precondition failed')


class Tail(collections.deque):
    """The last lines a process said, and where it was when it crashed: that comes first, and a deep stack pushes it out."""

    def __init__(self):
        super().__init__(maxlen=60)
        self.fall = []

    def append(self, line):
        super().append(line)
        if FELL.search(line) or self.fall and len(self.fall) < 6 and line.strip():
            self.fall.append(' '.join(line.split()))

    def clear(self):
        super().clear()
        self.fall = []

    def end(self):
        return ' | '.join(self.fall or list(self)[-2:])


class Runner:
    def __init__(self, own, most):
        self.own, self.most = own, most
        self.done, self.why, self.took = {}, {}, {}
        # Why the app itself doesn't open, if it doesn't: the tests run without it, then.
        self.shut = None
        self.lock = threading.Lock()

    def listed(self):
        """Those of XCTest, `Class/test`; and those of Swift Testing, `Module.Suite/test()`."""
        def ask(*words):
            return subprocess.run([*self.own, *words], capture_output=True, text=True, check=True).stdout.splitlines()
        return [one for one in ask('--list') if re.fullmatch(r'\w+/\w+', one)], [one.strip() for one in ask('--testing-library', 'swift-testing', '--list-tests') if one.strip()]

    def begin(self, home, words):
        where = {'SWIFT_BACKTRACE': 'enable=no', **os.environ, **({'BLINKRUN_APP': 'no'} if self.shut else {}), 'HOME': home, 'CFFIXED_USER_HOME': home, 'TMPDIR': home, 'XDG_CONFIG_HOME': home + '/config', 'XDG_CACHE_HOME': home + '/cache', 'XDG_DATA_HOME': home + '/data', 'TZ': os.environ.get('TZ', 'UTC')}
        return subprocess.Popen([*self.own, *words], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace', env=where, cwd=home, bufsize=1)

    def says(self, one, how, why=None, took=None):
        with self.lock:
            self.done[one] = how
            if took is not None:
                self.took[one] = took
            if why:
                self.why[one] = why

    def fell(self, one, code, late, tail):
        """The process ended with this test on."""
        said = '\n'.join([*tail.fall, *tail])
        asked, fatal = UNREADY.findall(said), FATAL.search(said)
        how = 'late' if late else 'unready' if code == 86 else 'crashed'
        self.says(one, how, [asked[-1] if asked else f'over {self.most:.0f} s' if late else fatal[0].strip() if fatal else f'exit {code}: ' + tail.end()])

    def run(self, tests):
        """Runs these, and gives back those that a test which ended the process left without a turn."""
        return self.new(tests) if '(' in tests[0] else self.old(tests)

    def watched(self, process, on):
        """Ends a process whose test takes too long. `on`: the test that is on, and since when."""
        late = []

        def watch():
            while process.poll() is None:
                time.sleep(0.5)
                one, since = on[0]
                if one and time.time() - since > self.most:
                    late.append(one)
                    process.kill()
                    return
        threading.Thread(target=watch, daemon=True).start()
        return late

    def old(self, tests):
        """Tests of XCTest."""
        home = tempfile.mkdtemp(prefix='blinkrun-test-')
        place = {one.replace('/', '.'): one for one in tests}
        with open(home + '/tests', 'w', encoding='utf-8') as f:
            f.write('\n'.join(tests))
        process = self.begin(home, ['@' + home + '/tests'])
        on, tail, wrong = [(None, 0)], Tail(), []
        late = self.watched(process, on)
        opened = False
        for line in process.stdout:
            opened = opened or line.startswith(OPEN)
            if m := STARTED.search(line):
                on[0], wrong = (place[m[1]], time.time()), []
                tail.clear()
            elif m := ENDED.search(line):
                self.says(place[m[1]], m[2], wrong or None, float(m[3]))
                on[0] = (None, 0)
            else:
                tail.append(line.rstrip('\n'))
                if m := WRONG.search(line):
                    wrong.append(f'{m[1]}: {m[3]}')
                elif m := SKIPPED.search(line.rstrip('\n')):
                    wrong.append(m[1] or 'no reason given')
        return self.over(tests, process, on, late, tail, home, opened)

    def new(self, tests):
        """Tests of Swift Testing, one at a time, as it writes down what happens."""
        home = tempfile.mkdtemp(prefix='blinkrun-test-')
        events = home + '/events'
        os.mkfifo(events)
        process = self.begin(home, ['--testing-library', 'swift-testing', '--no-parallel', '--event-stream-version', '0', '--event-stream-output-path', events, '--filter', '^(?:' + '|'.join(re.escape(one).replace('/', '\\/') for one in tests) + ')(/|$)'])
        on, tail, wrong, own = [(None, 0)], Tail(), collections.defaultdict(list), set(tests)
        late = self.watched(process, on)

        def heard():
            with open(events, encoding='utf-8', errors='replace') as f:
                for line in f:
                    try:
                        what = json.loads(line).get('payload', {})
                    except ValueError:
                        continue
                    # What it is called there ends in where it is: `…/File.swift:12:3`.
                    one, kind = re.sub(r'/[^/]+\.swift:\d+:\d+$', '', what.get('testID') or ''), what.get('kind')
                    if one not in own:
                        continue
                    if kind == 'testStarted':
                        on[0] = (one, time.time())
                    elif kind == 'issueRecorded' and not what.get('issue', {}).get('isKnown'):
                        at = what.get('issue', {}).get('sourceLocation') or {}
                        wrong[one].append(f"{at.get('_filePath') or at.get('filePath') or at.get('fileID')}:{at.get('line')}: " + ' '.join(m['text'] for m in what.get('messages', [])))
                    elif kind == 'testSkipped':
                        self.says(one, 'skipped', [' '.join(m['text'] for m in what.get('messages', [])) or 'no reason given'])
                    elif kind == 'testEnded':
                        self.says(one, 'failed' if wrong[one] else 'passed', wrong[one] or None, time.time() - on[0][1])
                        on[0] = (None, 0)
        hear = threading.Thread(target=heard, daemon=True)
        hear.start()
        opened = False
        for line in process.stdout:
            opened = opened or line.startswith(OPEN)
            tail.append(line.rstrip('\n'))
        process.wait()
        # A process that ended before it opened the events leaves the other side waiting for them.
        try:
            os.close(os.open(events, os.O_WRONLY | os.O_NONBLOCK))
        except OSError:
            pass
        hear.join(5)
        return self.over(tests, process, on, late, tail, home, opened)

    def over(self, tests, process, on, late, tail, home, opened):
        code, one = process.wait(), on[0][0]
        shutil.rmtree(home, ignore_errors=True)
        if not opened and not self.shut:
            said = '\n'.join([*tail.fall, *tail])
            asked, fatal = UNREADY.findall(said), FATAL.search(said)
            self.shut = asked[-1] if asked else fatal[0].strip() if fatal else f'exit {code}: ' + tail.end()
            return tests
        left = [t for t in tests if t not in self.done and t != one]
        # It ended between two tests, or never began one: the first is the one to answer for it.
        if one or left:
            self.fell(one or left.pop(0), code, late, tail)
        return left


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('run', nargs='+')
    ask.add_argument('--jobs', type=int, default=os.cpu_count())
    ask.add_argument('--only', default='')
    ask.add_argument('--time', type=float, default=60)
    ask.add_argument('--json')
    ask = ask.parse_args()
    if os.path.isdir(ask.run[0]):
        with open(os.path.join(ask.run[0], 'Info.plist'), 'rb') as f:
            ask.run[0] = os.path.join(ask.run[0], plistlib.load(f)['CFBundleExecutable'])
    runner, began = Runner([os.path.abspath(ask.run[0]), *ask.run[1:]], ask.time), time.time()
    classes = collections.defaultdict(list)
    old, new = runner.listed()
    for one in old:
        if re.search(ask.only, one):
            classes[one.split('/')[0]].append(one)
    new = [one for one in new if re.search(ask.only, one)]
    kept = os.path.join(os.path.dirname(runner.own[0]), 'times.json')
    try:
        with open(kept, encoding='utf-8') as f:
            times = json.load(f)
    except (OSError, ValueError):
        times = {}
    groups = []
    for some in (new, [one for tests in sorted(classes.values(), key=len, reverse=True) for one in tests]):
        group, long = [], 0
        for one in some:
            if group and (len(group) == EACH or long + times.get(one, 0) > LONG):
                groups.append((long, group))
                group, long = [], 0
            group.append(one)
            long += times.get(one, 0)
        if group:
            groups.append((long, group))
    work = queue.Queue()
    for _, group in sorted(groups, key=lambda g: -g[0]):
        work.put(group)

    def turn():
        while True:
            try:
                tests = work.get_nowait()
            except queue.Empty:
                return
            while tests:
                tests = runner.run(tests)
    # No picture of a crashed process's memory: 1 and not 0, which the kernel doesn't heed where a program takes the picture.
    resource.setrlimit(resource.RLIMIT_CORE, (1, resource.getrlimit(resource.RLIMIT_CORE)[1]))
    turns, all_of_them = [threading.Thread(target=turn) for _ in range(ask.jobs)], sum(map(len, classes.values())) + len(new)
    for one in turns:
        one.start()
    for one in turns:
        while one.is_alive():
            one.join(10)
            if one.is_alive():
                print(f'{time.time() - began:4.0f} s  {len(runner.done)} of {all_of_them}', file=sys.stderr, flush=True)
    times |= runner.took | {one: ask.time for one, how in runner.done.items() if how == 'late'}
    with contextlib.suppress(OSError), open(kept, 'w', encoding='utf-8') as f:
        json.dump(times, f)
    count = collections.Counter(runner.done.values())
    used = resource.getrusage(resource.RUSAGE_CHILDREN)
    print(f'{len(runner.done)} tests in {time.time() - began:.0f} s: ' + ', '.join(f'{n} {k}' for k, n in count.most_common()))
    print(f'{used.ru_utime + used.ru_stime:.0f} s of processor, {used.ru_maxrss / 1024:.0f} MB at most in one process')
    if runner.shut:
        print(f'\nThe app itself did not open, and the tests ran without it: {runner.shut}')
    # A test that skips itself is counted by what it says: it may be for something that an iPhone has and this doesn't.
    for of, title in ('unready', 'Asked for, and not ready:'), ('skipped', 'Skipped by themselves, as they say:'):
        asked = collections.Counter(runner.why.get(one, ['no reason given'])[0] for one, how in runner.done.items() if how == of)
        if asked:
            print('\n' + title)
            for what, n in asked.most_common(40):
                print(f'{n:6} {what}')
    if ask.json:
        with open(ask.json, 'w', encoding='utf-8') as f:
            json.dump({one: {'result': how, 'seconds': runner.took.get(one), 'why': runner.why.get(one)} for one, how in sorted(runner.done.items())}, f, indent=1)
    raise SystemExit(1 if any(how not in ('passed', 'skipped') for how in runner.done.values()) else 0)


if __name__ == '__main__':
    main()
