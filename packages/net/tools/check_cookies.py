#!/usr/bin/env python3
"""Compares the cookie jar with Chromium's: `kova build && tools/check_cookies.py [-v]`. Needs docker."""
import hashlib, json, pathlib, subprocess, sys, time

HERE = pathlib.Path(__file__).resolve().parent
PROGRAM = HERE.parent / 'kova-out/dev/cookie_check'
HOSTS = ['http://a.example.com/x/y', 'https://a.example.com/x/y', 'http://localhost/x/', 'https://127.0.0.1/', 'http://foo.co.uk/a',
         'http://me.github.io/', 'https://example.com']
LINES = '''a=1
a=
=1
1
=
;
a
a=1;b=2
 a = 1 ; Path = /
\ta\t=\t1\t
a=b=c
a="x y"; path="/"
a="x;y"
a=1; Path=
a=1; Path=x
a=1; Path=/x
a=1; Path=/x/
a=1; Path=/other
a=1; Path=/x/y/
a=1; path=/; PATH=/x
a=1; Domain=
a=1; Domain=example.com
a=1; Domain=.example.com
a=1; Domain=..example.com
a=1; Domain=EXAMPLE.com
a=1; Domain=a.example.com
a=1; Domain=b.example.com
a=1; Domain=x.a.example.com
a=1; Domain=com
a=1; Domain=co.uk
a=1; Domain=foo.co.uk
a=1; Domain=github.io
a=1; Domain=me.github.io
a=1; Domain=localhost
a=1; Domain=127.0.0.1
a=1; Domain=example.com.
a=1; Domain=example.com; Domain=
a=1; Domain=example.com; Domain=a.example.com
a=1; Secure
a=1; secure=no
a=1; HttpOnly
a=1; SameSite=None
a=1; SameSite=None; Secure
a=1; SameSite=Lax
a=1; SameSite=strict
a=1; SameSite=bogus
a=1; SameSite
a=1; SameSite=Strict; SameSite=None
a=1; Max-Age=100
a=1; Max-Age=0
a=1; Max-Age=-1
a=1; Max-Age=1x
a=1; Max-Age=
a=1; Max-Age=" 5"
a=1; Max-Age=99999999999
a=1; Expires=Wed, 09 Dec 2037 10:00:00 GMT
a=1; Expires=Wed, 09-Dec-2037 10:00:00 GMT
a=1; Expires=Wed Dec  9 10:00:00 2037
a=1; Expires=Wed, 09 Dec 1997 10:00:00 GMT
a=1; Expires=Wed, 09 Dec 97 10:00:00 GMT
a=1; Expires=tomorrow
a=1; Expires=0
a=1; Expires=Wed, 09 Dec 2037 10:00:00 GMT; Max-Age=50
a=1; Expires=Wed, 09 Dec 1997 10:00:00 GMT; Max-Age=50
a=1; Expires=Thu, 01 Jan 2027 00:00:00 +0300
a=1; Expires=2027-02-01T00:00:00Z
a=1; Expires=1 Feb 2027 25:00:00 GMT
a=1; Partitioned
a=1; Partitioned; Secure
a=1; Partitioned; Secure; SameSite=None; Path=/
__Host-a=1
__Host-a=1; Secure
__Host-a=1; Secure; Path=/
__Host-a=1; Secure; Path=/; Domain=example.com
__Host-a=1; Secure; Path=/; Domain=
__host-a=1; Secure; Path=/x
__Secure-a=1
__Secure-a=1; Secure
__SECURE-a=1
__Http-a=1; Secure
__Http-a=1; Secure; HttpOnly
__Host-Http-a=1; Secure; Path=/
__Host-Http-a=1; Secure; HttpOnly; Path=/
=__Host-a=1
__Host-a
=__Secure-x; Secure
é=ü
a=😀
a=x,y
a=x\x7fy
a=x\ty
a%20b=c%3Bd
a b=c d
'''.split('\n')[:-1] + ['a=' + 'x' * 4095, 'a=' + 'x' * 4096, 'a=1; Path=/' + 'x' * 1023, 'a=1; Path=/' + 'x' * 1024]

def hash_of(text):
    return hashlib.sha256(text.encode() + (HERE / 'oracle/net_oracle.mjs').read_bytes()).hexdigest()

jobs = []
def job(pages, goto, **more):
    jobs.append({'pages': {u: {'headers': [['Set-Cookie', c] for c in cs]} for u, cs in pages.items()}, 'goto': goto, 'each': True,
                 'eval': 'document.cookie', **more})
for host in HOSTS:
    url = host if host.count('/') > 2 else host + '/'
    for line in LINES:
        # Node writes latin-1: UTF-8 bytes one by one.
        job({url: [line.encode().decode('latin-1')]}, [url, url])
# More than one cookie, order, overwriting, paths, hosts.
A, B, S = 'http://a.example.com/x/y', 'http://b.example.com/x', 'https://a.example.com/x/y'
job({A: ['a=1', 'b=2; Path=/', 'c=3; Path=/x/', 'd=4; Path=/x/y', 'e=5; Path=/x']}, [A, A, 'http://a.example.com/x', 'http://a.example.com/', 'http://a.example.com/x/yz'])
job({A: ['a=1; Path=/', 'b=2; Path=/', 'a=3; Path=/']}, [A, A])
job({A: ['a=1; Path=/', 'b=2; Path=/', 'a=1; Path=/; Max-Age=50']}, [A, A])
job({A: ['a=1; Path=/', 'a=1; Path=/; Domain=example.com', 'a=2; Path=/; Max-Age=0']}, [A, A, B])
job({A: ['a=1; Path=/; Domain=example.com', 'h=1; Path=/']}, [A, B, 'http://example.com/', 'http://example.com:80/'])
job({S: ['a=1; Path=/; Secure', 'b=2; Path=/x; Secure', 'h=1; HttpOnly; Path=/'], A: ['a=2; Path=/', 'b=2; Path=/', 'b=3; Path=/x/y/z', 'h=2; Path=/', 'c=3; Path=/']}, [S, A, S])
job({S: ['a=1; Path=/; Secure; Domain=example.com'], A: ['a=2; Path=/']}, [S, A, S])
job({A: [f'c{i}={i}; Path=/' for i in range(200)]}, [A, A])
job({A: ['a=1', 'a=2; Path=/']}, [A], cookies=[{'name': 'p', 'value': 'q', 'domain': 'a.example.com', 'path': '/'}, {'name': 'p2', 'value': 'q', 'domain': '.example.com', 'path': '/x', 'expires': 2000000000, 'httpOnly': True, 'secure': False, 'sameSite': 'Strict'}])

text = ''.join(json.dumps(j) + '\n' for j in jobs)
# Chromium's answers are kept beside the program while the jobs stay the same: one run of it takes a minute.
kept = PROGRAM.parent / 'cookie_check.oracle'
if not kept.exists() or json.loads(kept.read_text().split('\n', 1)[0]) != hash_of(text):
    answers = subprocess.run([HERE / 'oracle/net_oracle.sh'], input=text, stdout=subprocess.PIPE, text=True, check=True).stdout
    kept.write_text(json.dumps(hash_of(text)) + '\n' + answers)
theirs = [json.loads(l) for l in kept.read_text().splitlines()[1:]]
plain_jobs = json.loads(json.dumps(jobs))
for j in plain_jobs:
    for page in j['pages'].values():
        page['headers'] = [[n, v.encode('latin-1').decode()] for n, v in page['headers']]
ours = [json.loads(l) for l in subprocess.run([PROGRAM], input=''.join(json.dumps(j) + '\n' for j in plain_jobs), capture_output=True, text=True, check=True).stdout.splitlines()]
bad = 0
now = time.time()
for j, t, o in zip(jobs, theirs, ours):
    sent = [next((v for n, v in r['headers'] if n == 'Cookie'), '').encode('latin-1').decode() for r in t['requests'] if not r['url'].endswith('favicon.ico')]
    def plain(cs):
        out = []
        for c in cs:
            c = dict(c)
            c.pop('_crHasCrossSiteAncestor', None)
            # Times that count from now differ by the minutes between the two runs.
            c['expires'] = -1 if c['expires'] == -1 else round((c['expires'] - now) / 1000) if c['expires'] < now + 1e6 else round(c['expires'] / 1e6)
            out.append(json.dumps(c, sort_keys=True))
        return sorted(out)
    want = {'sent': sent, 'evals': t['evals'], 'cookies': plain(t['cookies'])}
    got = {'sent': o['sent'], 'evals': o['evals'], 'cookies': plain(o['cookies'])}
    if want != got:
        bad += 1
        if '-v' in sys.argv or bad <= 12:
            print('JOB ', list(j['pages'].items())[0] if len(j['pages']) == 1 else json.dumps(j)[:600])
            for k in want:
                if want[k] != got[k]:
                    print('  ', k, 'chromium:', str(want[k])[:300], '\n   ', ' ' * len(k), 'ours:   ', str(got[k])[:300])
print(f'{len(jobs) - bad} of {len(jobs)} jobs as Chromium')
sys.exit(bad > 0)
