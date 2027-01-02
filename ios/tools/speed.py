"""What speed.sh does."""
import argparse
import base64
import json
import os
import re
import shutil
import socket
import statistics
import struct
import subprocess
import sys
import tempfile
import threading
import time

HERE = os.path.dirname(os.path.abspath(__file__))
IOS = os.path.dirname(HERE)
SUITES = os.path.expanduser(os.environ.get('SUITES', '~/.cache/blinkrun/ios/suites'))
TICK = os.sysconf('SC_CLK_TCK')
# By how much a number may grow, and by how little it may whatever it was: a clock of milliseconds says no more.
MOST, LEAST = 0.10, {'s': 0.02, 'MB': 1.0, 'ms': 20, 'ms a picture': 0.5, '': 5}


def suite(name):
    found = [os.path.join(SUITES, one) for one in sorted(os.listdir(SUITES)) if one.startswith(name + '-')] if os.path.isdir(SUITES) else []
    return found[0] if found else None


# A command each: what it is, and its arguments; {o} is a folder of its own.
COMMANDS = {
    'read': ('a project is read, its tests are found', ['test', f'{IOS}/example', '--list', '--output', '{o}']),
    'check': ('every line of two projects is checked', ['check', f'{IOS}/gallery', '--output', '{o}']),
    'shot': ('from nothing to the first picture', ['shot', f'{IOS}/gallery', '--output', '{o}', '-o', '{o}/shot.png']),
    'words': ('a text of 20,000 words, pictured', ['shot', f'{HERE}/speed', '-e', 'SCREEN=words', '--output', '{o}', '-o', '{o}/shot.png']),
    'unit': ('the tests of the modules, in the app', ['test', f'{IOS}/example', '--output', '{o}']),
    'waits': ('the same, each wait as long as it says', ['test', f'{IOS}/example', '--keep-waits', '--output', '{o}']),
    'unit1': ('some of them, one process after the other', ['test', f'{IOS}/example', '--output', '{o}', '-j', '1', '-g', 'Text|Row|Table|Stack|Room|Pixel|Search']),
    'ui': ('tests that open the app and drive it from outside', ['test', f'{HERE}/speed', '--output', '{o}']),
    'algorithms': ('tests of swift-algorithms', ['test', 'suite:swift-algorithms', '--output', '{o}', '-j', '4']),
    'collections': ('tests of swift-collections', ['test', 'suite:swift-collections', '--output', '{o}', '-j', '4']),
}

# An app that is open and looked at: a screen, and what is done on it for so many seconds.
LOOKS = {
    'idle': ('an app that nobody touches, for ten seconds', 'rows', 10, None),
    'scroll': ('a long list in SwiftUI, scrolled for five seconds', 'rows', 5, 'scroll'),
    'pinned': ('a stack of sections whose headers stay, scrolled for five seconds', 'pinned', 5, 'scroll'),
    'grid': ('a grid of sections, scrolled for five seconds', 'grid', 5, 'scroll'),
    'table': ('a long list in UIKit, scrolled for five seconds', 'table', 5, 'scroll'),
    'moves': ('things that move for ever, for ten seconds', 'moves', 10, None),
    'turns': ('a full screen that turns dark and light, twenty times a second, for ten seconds', 'turns', 10, None),
    'type': ('a hundred letters typed after 300 words', 'type', 5, 'type'),
}


def below(pid):
    """A process and all that it has begun."""
    out, left = [], [pid]
    while left:
        one = left.pop()
        out.append(one)
        try:
            for task in os.listdir(f'/proc/{one}/task'):
                with open(f'/proc/{one}/task/{task}/children') as f:
                    left += [int(x) for x in f.read().split()]
        except OSError:
            pass
    return out


def memory_of(pid):
    """What a process and its children have of memory, each page counted once, in MB: what nobody but they can have, and with
    it the pages of files. How many of those are there is for the system to say, and differs by tens of MB for one program."""
    own = total = 0
    for one in below(pid):
        try:
            with open(f'/proc/{one}/smaps_rollup') as f:
                for line in f:
                    if line.startswith('Pss:'):
                        total += int(line.split()[1])
                    elif line.startswith(('Pss_Anon:', 'Pss_Shmem:')):
                        own += int(line.split()[1])
        except OSError:
            pass
    return own / 1024, total / 1024


class Watch(threading.Thread):
    """Looks at the memory of a process again and again."""

    def __init__(self, pid):
        super().__init__(daemon=True)
        self.pid, self.most, self.over = pid, (0, 0), False
        self.start()

    def end(self):
        self.over = True
        self.join()
        return {'memory MB': self.most[0], 'with files MB': self.most[1]}

    def run(self):
        # Some are over in a fifth of a second, and need most for a few thousandths of it: between two full looks the pages that
        # are its own are counted, which is quick, as long as nobody shares them.
        page, turns = os.sysconf('SC_PAGE_SIZE') / 1048576, 0
        while not self.over:
            if turns % 10 == 0:
                self.most = tuple(map(max, self.most, memory_of(self.pid)))
                alone = len(below(self.pid)) == 1
            elif alone:
                try:
                    with open(f'/proc/{self.pid}/statm') as f:
                        _, here, shared = map(int, f.read().split()[:3])
                    self.most = (max(self.most[0], (here - shared) * page), self.most[1])
                except (OSError, ValueError):
                    pass
            turns += 1
            time.sleep(0.001)


def around():
    return {**os.environ, 'BLINKRUN_NETWORK': 'off'}


def command(program, name, watched):
    words = [suite(w[6:]) if w.startswith('suite:') else w for w in COMMANDS[name][1]]
    if None in words:
        return None
    with tempfile.TemporaryDirectory(prefix='blinkrun-speed-') as o:
        words = [w.replace('{o}', o) for w in words] + ['--offline']
        from_ = time.monotonic()
        p = subprocess.Popen([program, *words], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=around())
        watch = Watch(p.pid) if watched else None
        said = p.stdout.read().decode(errors='replace')
        _, status, use = os.wait4(p.pid, 0)
        wall = time.monotonic() - from_
        p.returncode = os.waitstatus_to_exitcode(status)
        if p.returncode != 0:
            sys.exit(f'{name}: {program} ended with {p.returncode}\n{said[-3000:]}')
        if watch:
            return watch.end()
        return {'processor s': use.ru_utime + use.ru_stime, 'wall s': wall}


class Viewer:
    """Looks at the page of an app that runs, as a browser does: takes each picture and asks for the next."""

    def __init__(self, port):
        self.s = socket.create_connection(('127.0.0.1', port))
        key = base64.b64encode(os.urandom(16)).decode()
        self.s.sendall(f'GET /screen HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n'.encode())
        self.ahead, self.pictures, self.bytes, self.last, self.lock = b'', 0, 0, time.monotonic(), threading.Lock()
        while b'\r\n\r\n' not in self.ahead:
            self.ahead += self.s.recv(65536)
        self.ahead = self.ahead.split(b'\r\n\r\n', 1)[1]
        threading.Thread(target=self.hear, daemon=True).start()

    def need(self, n):
        while len(self.ahead) < n:
            more = self.s.recv(1 << 20)
            if not more:
                raise OSError('the app is gone')
            self.ahead += more
        out, self.ahead = self.ahead[:n], self.ahead[n:]
        return out

    def hear(self):
        try:
            while True:
                kind, n = self.need(2)
                n &= 127
                if n == 126:
                    n = struct.unpack('>H', self.need(2))[0]
                elif n == 127:
                    n = struct.unpack('>Q', self.need(8))[0]
                body = self.need(n)
                if kind & 15 == 2:
                    self.pictures += 1
                    self.bytes += n
                    self.last = time.monotonic()
                    self.say('free')
                elif b'"app"' in body:
                    self.say('scale 3')
                    self.say('free')
        except OSError:
            pass

    def say(self, text):
        b, mask = text.encode(), os.urandom(4)
        head = bytes([0x81, 0x80 | len(b)]) if len(b) < 126 else bytes([0x81, 0xFE]) + struct.pack('>H', len(b))
        with self.lock:
            self.s.sendall(head + mask + bytes(c ^ mask[i & 3] for i, c in enumerate(b)))


def used(pid):
    """Processor time in ms, and how often a thread has been woken."""
    ms = woken = 0
    for one in below(pid):
        with open(f'/proc/{one}/schedstat') as f:
            pass
        for task in os.listdir(f'/proc/{one}/task'):
            with open(f'/proc/{one}/task/{task}/schedstat') as f:
                ms += int(f.read().split()[0]) / 1e6
            with open(f'/proc/{one}/task/{task}/status') as f:
                woken += int(re.search(r'^voluntary_ctxt_switches:\s+(\d+)', f.read(), re.M).group(1))
    return ms, woken


def still(viewer, seconds, most):
    from_ = time.monotonic()
    while time.monotonic() - from_ < most and (not viewer.pictures or time.monotonic() - viewer.last < seconds):
        time.sleep(0.02)


def scroll(v, seconds):
    """A finger that goes up the screen, and lets go: again and again."""
    from_, n = time.monotonic(), 0
    while time.monotonic() - from_ < seconds:
        v.say(f'down {n} 200 700')
        for i in range(1, 13):
            time.sleep(1 / 60)
            v.say(f'move {n} 200 {700 - 40 * i}')
        v.say(f'up {n}')
        n += 1
        time.sleep(0.6)


def write(v, seconds):
    for i in range(100):
        v.say(f'text {"what somebody writes "[i % 21]}'.replace('text  ', 'text %20'))
        time.sleep(seconds / 100)


def look(program, name, watched):
    _, screen, seconds, doing = LOOKS[name]
    with tempfile.TemporaryDirectory(prefix='blinkrun-speed-') as o:
        words = ['run', f'{HERE}/speed', '-e', f'SCREEN={screen}', '--output', o, '--home', f'{o}/home', '--listen', '0', '--offline']
        p = subprocess.Popen([program, *words], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, env=around())
        try:
            line = p.stdout.readline().decode()
            found = re.search(r':(\d+)\s*$', line)
            if not found:
                sys.exit(f'{name}: {line}{p.stdout.read().decode()}')
            v = Viewer(int(found.group(1)))
            still(v, 1.5 if screen not in ('moves', 'turns') else 0, 8)
            time.sleep(0.5)
            watch = Watch(p.pid) if watched else None
            before, pictures = used(p.pid), v.pictures
            {'scroll': scroll, 'type': write, None: lambda v, s: time.sleep(s)}[doing](v, seconds)
            after = used(p.pid)
            if watch:
                return watch.end()
            out = {'processor ms': after[0] - before[0], 'pictures': v.pictures - pictures}
            if name == 'idle':
                out['woken'] = after[1] - before[1]
            else:
                out['ms a picture'] = out['processor ms'] / max(1, out['pictures'])
            return out
        finally:
            p.kill()
            p.wait()


def size(program, *_):
    """The program by what is in it: our own code, the modules in Swift and C, fonts and tables."""
    out = {'all MB': os.path.getsize(program) / 1e6}
    for line in subprocess.run(['nm', '-S', '--size-sort', program], capture_output=True, text=True).stdout.splitlines():
        w = line.split(' ', 3)
        if len(w) == 4 and int(w[1], 16) > 1 << 20:
            out[f'{w[3]} MB'] = int(w[1], 16) / 1e6
    text = subprocess.run(['size', '-A', program], capture_output=True, text=True).stdout
    for part in ('.text', '.rodata', '.data', '.data.rel.ro', '.eh_frame', '.symtab', '.strtab'):
        found = re.search(rf'^{re.escape(part)}\s+(\d+)', text, re.M)
        if found:
            out[f'{part} MB'] = int(found.group(1)) / 1e6
    return out


def build(*_):
    """The release build, from nothing."""
    with tempfile.TemporaryDirectory(prefix='blinkrun-speed-') as o:
        root = os.path.dirname(IOS)
        files = subprocess.run(['git', '-C', root, 'ls-files', '-z', 'packages', 'ios'], capture_output=True, check=True).stdout.split(b'\0')
        for one in filter(None, files):
            one = one.decode()
            if os.path.isfile(f'{root}/{one}'):
                os.makedirs(os.path.dirname(f'{o}/{one}'), exist_ok=True)
                shutil.copy(f'{root}/{one}', f'{o}/{one}')
        from_, before = time.monotonic(), os.times()
        subprocess.run(['python3', 'tools/embed.py'], cwd=f'{o}/packages/ios', check=True, capture_output=True)
        subprocess.run(['kova', 'build', '--release', 'cmd/ios'], cwd=f'{o}/packages/ios', check=True, capture_output=True)
        after = os.times()
        return {'processor s': after.children_user + after.children_system - before.children_user - before.children_system, 'wall s': time.monotonic() - from_}


def unit_of(key):
    for unit in ('MB', 'ms', 's'):
        if key.endswith(' ' + unit) or key.startswith(unit + ' '):
            return unit
    return ''


def measure(name, programs, runs):
    """For each program what was measured, each time."""
    out = [{} for _ in programs]
    one = command if name in COMMANDS else look if name in LOOKS else size if name == 'size' else build
    few = min(runs, 3) if runs <= 5 else runs
    times = [False] * runs + [True] * few if name in COMMANDS or name in LOOKS else [False] * (1 if name == 'size' else few)
    for n, watched in enumerate(times):
        # Not always the same one first
        for i in range(len(programs)) if n % 2 == 0 else reversed(range(len(programs))):
            got = one(programs[i], name, watched)
            if got is None:
                return None
            for key, value in got.items():
                out[i].setdefault(key, []).append(value)
    return out


def main():
    p = argparse.ArgumentParser()
    p.add_argument('names', nargs='*')
    p.add_argument('--against')
    p.add_argument('--ios', default=os.path.join(os.path.dirname(IOS), 'packages/ios/kova-out/release/ios'))
    p.add_argument('--runs', type=int, default=5)
    p.add_argument('--json')
    p.add_argument('--list', action='store_true')
    o = p.parse_args()
    whats = {**{k: v[0] for k, v in COMMANDS.items()}, **{k: v[0] for k, v in LOOKS.items()}, 'size': 'the program itself, by part', 'build': 'the release build, from nothing'}
    if o.list:
        for k, v in whats.items():
            print(f'  {k:12} {v}')
        return 0
    for one in o.names:
        if one not in whats:
            sys.exit(f'there is no {one}: --list says what there is')
    programs = [o.ios] + ([o.against] if o.against else [])
    all_, grown = {}, []
    # The packages are code of others, which doesn't run on every machine: only who names them gets them.
    for name in o.names or [k for k in whats if k not in ('algorithms', 'collections')]:
        got = measure(name, programs[:1] if name == 'build' else programs, o.runs)
        if got is None:
            print(f'{name}: not fetched yet, tools/suites.sh of packages/swift does that')
            continue
        all_[name] = got
        print(f'{name}: {whats[name]}')
        for key, values in got[0].items():
            now, line = statistics.median(values), ''
            if len(got) > 1 and key in got[1]:
                was = statistics.median(got[1][key])
                line = f'  was {was:9.2f}  {100 * (now - was) / was if was else 0:+6.1f} %'
                # Who shows more pictures in the same time needs more for it: there a picture's time counts. Another
                # program's work makes both the usual and the least run longer only if it is always there.
                told = ('pictures', 'with files MB', *(['processor ms'] if 'ms a picture' in got[0] else []))
                if key not in told and all(a > b * (1 + MOST) and a - b > LEAST.get(key, LEAST[unit_of(key)]) for a, b in ((now, was), (min(values), min(got[1][key])))):
                    grown.append(f'{name}, {key}: {was:.2f} is {now:.2f} now')
                    line += '  <- grown'
            print(f'  {key:16} {now:9.2f}{line}', flush=True)
    if o.json:
        with open(o.json, 'w', encoding='utf-8') as f:
            json.dump(all_, f, indent=1)
    if grown:
        print('\nmore than a tenth more than before:\n  ' + '\n  '.join(grown))
        return 1
    return 0


if __name__ == '__main__':
    sys.exit(main())
