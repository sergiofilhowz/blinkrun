#!/usr/bin/env python3
"""Brings questions to the Mac mini and answers back, round after round. One of these runs, for the whole team; what it does is in rounds.log."""
import fcntl, json, os, re, shutil, subprocess, sys, time

HERE = os.path.dirname(os.path.realpath(__file__))
sys.path.insert(0, HERE)
sys.dont_write_bytecode = True
from project import join, read, write

Q = os.environ.get("ASK_QUESTIONS") or os.path.dirname(HERE)
THERE = "claude-builds/blinkrun-ask"
SSH = ["ssh", "-o", "BatchMode=yes", "-o", "ServerAliveInterval=30", "-o", "ConnectTimeout=20", "mini"]
LEAVE = ["answer", "ours", "diff", "help.txt", "note.txt", ".sent", "DerivedData", "test-results", ".build"]
ROUND = """export NOME=blinkrun-ask PATH="$HOME/.local/share/claude-mini/bin:$PATH"
cd "$HOME/claude-builds/blinkrun-ask" && timeout 1560 /usr/bin/python3 tools/round.py xcodebuild round </dev/null
"""


def say(s):
    with open(os.path.join(Q, "rounds.log"), "a", encoding="utf-8") as f:
        f.write(time.strftime("%H:%M:%S ") + s + "\n")


def there(script, **more):
    return subprocess.run(SSH + ["cd %s && { %s\n}" % (THERE, script)], capture_output=True, timeout=300, **more)


def asked():
    """The questions that are ready, each with the moment when it became so."""
    got = {}
    for name in sorted(os.listdir(Q)):
        ready = os.path.join(Q, name, "ready")
        if not name.startswith(".") and os.path.exists(ready):
            got[name] = os.stat(ready).st_mtime_ns
    return got


def answered(name):
    at = os.path.join(Q, name, "answer")
    return os.stat(at).st_mtime_ns if os.path.isdir(at) else 0


def sent(name):
    at = os.path.join(Q, name, ".sent")
    return int(read(at) or 0) if os.path.exists(at) else 0


def put(name, came, when):
    """`came` becomes the answer, whole at once."""
    to, old = os.path.join(Q, name, "answer"), os.path.join(Q, ".coming", name + ".old")
    if not os.path.isdir(os.path.dirname(to)):
        return
    shutil.rmtree(old, ignore_errors=True)
    if os.path.isdir(to):
        os.rename(to, old)
    os.utime(came, ns=(when, when))
    os.rename(came, to)
    os.utime(to, ns=(when, when))
    shutil.rmtree(old, ignore_errors=True)


def no(name, why, when):
    came = os.path.join(Q, ".coming", name)
    shutil.rmtree(came, ignore_errors=True)
    write(os.path.join(came, "failed.txt"), why + "\n")
    put(name, came, when)
    say("%s: %s" % (name, why.splitlines()[0]))


def push():
    """Whatever is ready and not there yet goes there; what was taken back is taken away."""
    all = asked()
    for name, when in all.items():
        if answered(name) >= when or sent(name) == when:
            continue
        folder = os.path.join(Q, name)
        # By the reader as it is now, not as it was when this began.
        r = subprocess.run([sys.executable, os.path.join(HERE, "ask"), "check", folder, "--quick"], capture_output=True, text=True, stdin=subprocess.DEVNULL)
        if r.returncode:
            no(name, r.stderr.strip().splitlines()[-1] if r.stderr.strip() else "not a question yet", when)
            continue
        what = r.stdout
        tar = subprocess.run(["tar", "-C", folder, "-czf", "-"] + ["--exclude=./" + x if x not in ("DerivedData", "test-results", ".build") else "--exclude=" + x for x in LEAVE] + ["."], capture_output=True)
        if tar.returncode or len(tar.stdout) > 100 << 20:
            no(name, "it can't be sent: %d MB, %s" % (len(tar.stdout) >> 20, tar.stderr.decode(errors="replace")), when)
            continue
        r = there("rm -rf 'incoming/.new' && mkdir -p 'incoming/.new' && tar -C 'incoming/.new' -xzf - && rm -rf 'incoming/%s' && mv 'incoming/.new' 'incoming/%s' && touch 'incoming/%s'" % (name, name, name), input=tar.stdout)
        if r.returncode:
            say("%s didn't get there: %s" % (name, r.stderr.decode(errors="replace").strip()[:300]))
            raise OSError("no way to the mini")
        write(os.path.join(folder, ".sent"), str(when))
        say("there: " + what.strip())
    for name in os.listdir(Q):
        if not name.startswith(".") and name not in all and os.path.exists(os.path.join(Q, name, ".sent")):
            there("rm -rf 'incoming/%s'" % name)
            os.unlink(os.path.join(Q, name, ".sent"))


def newest():
    return max(os.path.getmtime(os.path.join(d, f)) for d, _, fs in os.walk(HERE) for f in fs if "__pycache__" not in d)


def tools():
    """The scripts as they are now: round.py is read over there when the slot is ours, not before."""
    global TOOLS
    now = newest()
    if now != TOOLS:
        subprocess.run(["rsync", "-a", "--delete", "--exclude", "__pycache__", "-e", " ".join(SSH[:-1]), HERE + "/", "mini:%s/tools/" % THERE], check=True, stdin=subprocess.DEVNULL)
        TOOLS = now


def waiting():
    return [n for n, when in asked().items() if answered(n) < when and sent(n) == when]


def pull():
    r = there("ls out | grep -E '\\.(whole|part)$' || true")
    if r.returncode:
        raise OSError("no way to the mini")
    for name, _, how in [n.partition(".") for n in r.stdout.decode().split()]:
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9-]*", name):
            continue
        came = os.path.join(Q, ".coming", name)
        shutil.rmtree(came, ignore_errors=True)
        os.makedirs(came)
        if subprocess.run(["rsync", "-a", "--exclude", "asked.*", "-e", " ".join(SSH[:-1]), "mini:%s/out/%s/" % (THERE, name), came + "/"], stdin=subprocess.DEVNULL, capture_output=True).returncode:
            raise OSError("no way to the mini")
        only = os.path.join(Q, name, "only.txt")
        if os.path.exists(only) and how == "part":
            there("rm -f 'out/%s.part'" % name)
            continue
        if os.path.exists(only) and os.path.isdir(os.path.join(Q, name, "answer")):
            join(os.path.join(Q, name, "answer"), came, re.findall(r"[\w-]+", read(only)))
            if os.path.getmtime(only) * 1e9 <= (sent(name) or 0) + 1e6:
                os.unlink(only)
        files = sorted(os.listdir(came))
        if not files:  # seen once, after a question was sent twice within a minute: it isn't an answer, and nobody would ask it again
            there("rm -rf 'out/{0}' 'out/{0}.part' 'out/{0}.whole'".format(name))
            if how != "part" and os.path.exists(os.path.join(Q, name, ".sent")):
                os.unlink(os.path.join(Q, name, ".sent"))
            say("%s came back with nothing in it and goes again" % name)
            continue
        put(name, came, (sent(name) or time.time_ns()) - (how == "part"))  # the rest of it is still on its way
        there(("rm -f 'out/{0}.part'" if how == "part" else "rm -rf 'out/{0}' 'out/{0}.part' 'out/{0}.whole'").format(name))
        bad = os.path.join(Q, name, "answer/failed.txt")
        say("%s has %s answer: %d files%s" % (name, "a part of its" if how == "part" else "its", len(files), ", FAILED: " + (read(bad).strip().splitlines() or ["?"])[0][:200] if os.path.exists(bad) else ""))


def round():
    """One ssh that waits for its slot and then works; meanwhile questions go there and answers come back."""
    log = os.path.join(Q, ".rounds", time.strftime("%m%d-%H%M%S.log"))
    os.makedirs(os.path.dirname(log), exist_ok=True)
    with open(log, "wb") as to:
        p = subprocess.Popen(SSH + ["zsh -l -s"], stdin=subprocess.PIPE, stdout=to, stderr=subprocess.STDOUT)
        p.stdin.write(ROUND.encode())
        p.stdin.close()
        say("a round waits for its slot, with %s" % ", ".join(waiting()))
        ours, turns = False, 0
        while p.poll() is None:
            time.sleep(5)
            turns += 1
            if not ours and "the slot is ours" in read(log):
                ours = True
                say("the slot is ours")
            try:
                push()
                if not ours:
                    tools()
                if ours and turns % 4 == 0:
                    pull()
            except (OSError, subprocess.SubprocessError) as e:
                say("trouble: %s" % e)
                time.sleep(20)
    pull()
    say("the round is over, exit code %d: %s" % (p.returncode, " | ".join(l for l in read(log).splitlines() if re.match(r" *\d+ s ", l))[-1500:]))
    if p.returncode:
        say("trouble, the end of its log: " + " | ".join(read(log).splitlines()[-6:])[-900:])
    left = there("ls incoming").stdout.decode().split()
    for name in waiting():
        if name not in left:
            n = LOST[name] = LOST.get(name, 0) + 1
            if n > 1:
                no(name, "lost in two rounds; ios-ask looks into it", sent(name))
            else:
                os.unlink(os.path.join(Q, name, ".sent"))
    return p.returncode


LOST, TOOLS = {}, 0
if __name__ == "__main__":
    lock = open(os.path.join(Q, ".lock"), "w")
    try:
        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        sys.exit("one is running already")
    os.makedirs(os.path.join(Q, ".coming"), exist_ok=True)
    subprocess.run(SSH + ["mkdir -p %s/incoming %s/out %s/tools && touch %s/.manter" % ((THERE,) * 4)], check=True)
    say("serving")
    began = newest()
    while True:
        if newest() != began:
            say("there are newer scripts")
            os.execv(sys.executable, [sys.executable] + sys.argv)
        if os.path.exists(os.path.join(Q, ".pause")):  # by `service.sh pause`; `service.sh start` goes on
            say("paused, with %s waiting" % ", ".join(n for n, when in asked().items() if answered(n) < when))
            sys.exit()
        try:
            tools()
            push()
            if waiting():
                if round():
                    time.sleep(60)
            else:
                time.sleep(5)
        except (OSError, subprocess.SubprocessError) as e:
            say("trouble: %s" % e)
            time.sleep(60)
