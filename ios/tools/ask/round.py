"""One slot of the Mac's queue, used well. It runs there, as `timeout <seconds> python3 round.py xcodebuild round`: the queue's own `timeout` waits
for a slot and keeps it for as long as this goes on, so that several builds and tests in a row count as the one that they are.

What is in incoming/ when the slot is ours goes along, and what comes while there is time left, too. Each question's answer is put together
in out/<name>/, and is whole when out/<name>.whole is there. What had no time left goes back to incoming/."""
import fnmatch, glob, json, os, plistlib, re, shutil, signal, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor

BUILD = os.path.expanduser("~/claude-builds/blinkrun-ask")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from project import Question, Wrong, allowed, finish, generate, limit, owner, read, write

BEGAN = time.time()
LONGEST = 8 * 60  # what a launch may take at most when a round ends in the middle of it
SOFT, HARD = 15 * 60, 24 * 60  # no more questions after the first; whatever runs is ended after the second
INCOMING, OUT, WORK, ROOT, DERIVED = (os.path.join(BUILD, x) for x in ("incoming", "out", "work", "project", "DerivedData"))
PRODUCTS = os.path.join(DERIVED, "Build/Products/Debug-iphonesimulator")
RUNTIME, MODEL = "com.apple.CoreSimulator.SimRuntime.iOS-27-2", "com.apple.CoreSimulator.SimDeviceType.iPhone-17"
DEVICES = os.path.expanduser("~/Library/Developer/CoreSimulator/Devices")
REPORTS = os.path.expanduser("~/Library/Logs/DiagnosticReports")
RUNNING = []


def say(s):
    print("%4d s  %s" % (time.time() - BEGAN, s), flush=True)


def passed():
    return time.time() - BEGAN


def run(args, log=None, limit=None, env=None):
    """Runs to its end, or to the end of its time; gives the exit code and what it said."""
    limit = max(5, min(limit or HARD, HARD - passed()))
    to = open(log, "wb") if log else subprocess.PIPE
    p = subprocess.Popen(args, stdout=to, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=dict(os.environ, **(env or {})), cwd=BUILD)
    RUNNING.append(p)
    try:
        said = p.communicate(timeout=limit)[0]
    except subprocess.TimeoutExpired:
        for s in (signal.SIGINT, signal.SIGTERM, signal.SIGKILL):
            p.send_signal(s)
            try:
                said = p.communicate(timeout=20)[0]
                break
            except subprocess.TimeoutExpired:
                said = b""
        p.returncode = 124
    RUNNING.remove(p)
    if log:
        to.close()
        with open(log, encoding="utf-8", errors="replace") as f:
            return p.returncode, f.read()
    return p.returncode, (said or b"").decode(errors="replace")


def over(*_):
    all = list(RUNNING)
    for p in all:
        p.send_signal(signal.SIGINT)
    for p in all:
        try:
            p.wait(15)
        except subprocess.TimeoutExpired:
            p.kill()
    os._exit(143)


def simctl(*args, limit=120):
    """Not by `run`: the simulators open while something else is built. Only ever with a phone of ours."""
    if not any(p.udid == args[1] and p.is_ours() for p in PHONES):
        raise SystemExit("not a simulator of ours: simctl " + " ".join(args))
    try:
        r = subprocess.run(["/usr/bin/xcrun", "simctl"] + list(args), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=limit)
        return r.returncode, r.stdout.decode(errors="replace")
    except subprocess.TimeoutExpired:
        return 124, "simctl %s took longer than %d s" % (args[0], limit)


def together(*calls):
    """Several simctl at once: each one waits long for its service when the machine is busy (22 s on 2027-01-01), and it waits for all alike."""
    with ThreadPoolExecutor(32) as all:
        return list(all.map(lambda c: simctl(*c), calls))


# The only two in which the owner lets us write (on 2027-01-01), and only these keys and the list of keyboards: never on the Mac itself, in no other simulator.
WRITABLE = ("D5BABC67-9F52-463A-A48A-803E9C8B8C1C", "D4F0F897-7E1A-4731-B6B5-08E93F938861")
WANTED = ((".GlobalPreferences", "AppleLocale", "en_US", ("en_US",)), (".GlobalPreferences", "AppleLanguages", ["en-US"], ("-array", "en-US")),
          ("com.apple.keyboard.preferences", "DidShowContinuousPathIntroduction", True, ("-bool", "true")))
# Who presses the keys of a keyboard (`typeKey`) at the end of this round, all together and on the second phone, which somebody has to erase after that.
LAST = (lambda at: read(at).split() if os.path.exists(at) else [])(os.path.join(os.path.dirname(os.path.abspath(__file__)), "last.txt"))
LOOK = "ios-ask-fresh"  # the question that an erased phone has to answer first
KEYBOARDS = {"ar": "ar@sw=Arabic;hw=Automatic", "he": "he_IL@sw=Hebrew;hw=Automatic", "emoji": "emoji@sw=Emoji"}


class Phone:
    """One of our simulators."""
    def __init__(self, letter, udid, name):
        self.letter, self.udid, self.name = letter, udid, name
        self.dark = self.anew = self.resting = self.busy = False
        self.over = 0  # when it's done with what it is at, about
        self.falls, self.has, self.opening, self.keyboards = 0, set(), None, ""

    def is_ours(self):
        """Whether what has this number still is what we made: nobody else's is ever touched."""
        at = os.path.join(DEVICES, self.udid, "device.plist")
        try:
            with open(at, "rb") as f:
                d = plistlib.load(f)
        except (OSError, ValueError):
            return False
        return (d.get("UDID"), d.get("name"), d.get("runtime"), d.get("deviceType")) == (self.udid, self.name, RUNTIME, MODEL) and not d.get("isDeleted")

    def bar(self):
        return "status_bar", self.udid, "override", "--time", "9:41", "--batteryState", "discharging", "--batteryLevel", "100", "--wifiBars", "3", "--cellularBars", "4"

    def look(self):
        """Light, with letters as they come, whatever was there before."""
        self.dark = False
        return ("ui", self.udid, "appearance", "light"), ("ui", self.udid, "content_size", "large"), self.bar()

    def open(self):
        while os.path.exists(os.path.join(BUILD, "cloning")) and passed() < 400:  # it has to be shut while the second one is made from it
            time.sleep(2)
        simctl("bootstatus", self.udid, "-b", limit=400)
        if simctl("getenv", self.udid, "HOME")[0]:  # it was just about to close
            simctl("bootstatus", self.udid, "-b", limit=400)
        self.settle()
        there = together(("listapps", self.udid), *self.look())[0][1]
        together(*[("uninstall", self.udid, b) for b in set(re.findall(r'"(dev\.blinkrun\.ask\.[\w.-]+)" *=', there))])  # of the round before, which has no time for it
        say("simulator %s is open" % self.letter)

    def keeps(self, file, key):
        """What the phone has written down for itself; this only reads."""
        try:
            with open(os.path.join(DEVICES, self.udid, "data/Library/Preferences", file + ".plist"), "rb") as f:
                return plistlib.load(f).get(key)
        except (OSError, ValueError):
            return None

    def region(self):
        """The languages and the region that it was made with, if that isn't en_US: its apps are opened with en_US, but what the system itself writes isn't."""
        languages, place = self.keeps(".GlobalPreferences", "AppleLanguages") or [], self.keeps(".GlobalPreferences", "AppleLocale")
        return None if place == "en_US" and languages[:1] == ["en-US"] else ", ".join(languages) or place or "unknown"

    def marked(self):
        """Once a test has pressed the keys of a keyboard (`typeKey`), the phone remembers that it has one, and from its next start on it shows none of its own."""
        return os.path.exists(self.keyed()) or bool(self.keeps("com.apple.keyboard.preferences", "HardwareKeyboardLastSeen"))

    def keyed(self):
        """Is there from when the keys were pressed until somebody has erased the phone: what it writes down itself may take a while."""
        return os.path.join(BUILD, "keys-" + self.letter)

    def defaults(self, *asked):
        """`defaults` inside the phone, several at once: each is (what, file, key, value…). What they say, or None where it isn't there."""
        if self.udid not in WRITABLE or not self.is_ours():
            raise SystemExit("nothing may be written in " + self.udid)
        done = together(*[("spawn", self.udid, "defaults", what, "-g" if file == ".GlobalPreferences" else file, key, *value) for what, file, key, *value in asked])
        return [None if code else " ".join(said.split()) for code, said in done]

    def settle(self):
        """In en_US, as all that is compared with it. What was there before is told in the log. Nothing happens if it's so already."""
        if self.udid not in WRITABLE:
            return
        wrong = [w for w in WANTED if self.keeps(*w[:2]) != w[2]]
        if wrong:
            reads = [("read", file, key) for file, key, _, _ in wrong]
            was = self.defaults(*reads)
            self.defaults(*[("write", file, key, *value) for file, key, _, value in wrong])
            for (_, file, key), a, b in zip(reads, was, self.defaults(*reads)):
                say("%s: %s %s was %s, is %s" % (self.letter, file, key, a or "not there", b or "not there"))
        left = os.path.exists(self.lent())
        if left:  # of a round that was cut off while a question had its own keyboards
            self.back()
        if wrong or left:
            simctl("shutdown", self.udid)
            simctl("bootstatus", self.udid, "-b", limit=400)

    def lent(self):
        return os.path.join(BUILD, "keyboards-%s.json" % self.letter)

    def back(self):
        """The list of keyboards as it was; mostly there was none, and the system chooses."""
        was = json.loads(read(self.lent()))
        if was is None:
            self.defaults(("delete", ".GlobalPreferences", "AppleKeyboards"))
        else:
            self.defaults(("write", ".GlobalPreferences", "AppleKeyboards", "-array", *was))
        os.unlink(self.lent())
        say("%s: its keyboards are as before: %s" % (self.letter, self.defaults(("read", ".GlobalPreferences", "AppleKeyboards"))[0] or "the system's choice"))

    def typing(self, which):
        """The keyboards that a question asks for (`keyboards: ar he emoji`) beside the English one; and the phone's own again for who comes after it."""
        if which == self.keyboards:
            return
        if os.path.exists(self.lent()):
            self.back()
        if which:
            was = self.keeps(".GlobalPreferences", "AppleKeyboards")
            write(self.lent(), json.dumps(was))
            self.defaults(("write", ".GlobalPreferences", "AppleKeyboards", "-array", "en_US@sw=QWERTY;hw=Automatic", *[KEYBOARDS[k] for k in which.split()]))
            say("%s: its keyboards were %s, are %s" % (self.letter, was or "the system's choice", self.defaults(("read", ".GlobalPreferences", "AppleKeyboards"))[0] or "not there"))
        self.keyboards = which
        simctl("shutdown", self.udid)
        simctl("bootstatus", self.udid, "-b", limit=400)
        together(("ui", self.udid, "appearance", "dark" if self.dark else "light"), self.bar())

    def turn(self, dark):
        """XCUIDevice makes the simulator dark only seconds later, if at all, so that is done from outside, for all that want it in one go."""
        if dark != self.dark:
            code, said = simctl("ui", self.udid, "appearance", "dark" if dark else "light")
            self.dark = dark
            say("%s is %s%s" % (self.letter, "dark" if dark else "light", ", they say: " + said.strip() if code else ""))

    def again(self):
        """It starts anew, as it was."""
        self.anew = True
        simctl("shutdown", self.udid)
        simctl("bootstatus", self.udid, "-b", limit=400)
        together(("ui", self.udid, "appearance", "dark" if self.dark else "light"), self.bar())


PHONES = []


def phones():
    """The simulators of phones.txt that are there: a letter, the number, whether it only gets what asks for it by name (`trial`), the name. The
    second one was made from the first by `simctl clone`, so that they have the same keyboards, languages and settings."""
    for l in read(os.path.join(os.path.dirname(os.path.abspath(__file__)), "phones.txt")).splitlines():
        if l.strip() and not l.startswith("#"):
            letter, udid, how, name = l.split(None, 3)
            p = Phone(letter, udid, name.strip())
            p.trial = how == "trial"
            if p.is_ours() and p.marked() and PHONES:
                say("%s has seen a keyboard with keys and shows none of its own: it takes no part until it's erased" % letter)
            elif p.is_ours():
                PHONES.append(p)
            else:
                say("there is no simulator %s (%s, %s)" % (letter, name.strip(), udid))
    if not PHONES:
        raise SystemExit("none of our simulators is there; phones.txt names them")
    return PHONES


def xcodebuild(*args):
    return ["xcodebuild"] + list(args) + ["-jobs", "8", "-derivedDataPath", DERIVED, "-skipPackagePluginValidation", "-skipMacroValidation", "CODE_SIGNING_ALLOWED=NO"]


def plain(text, q):
    """Without the places of this machine."""
    for place, to in ((os.path.join(ROOT, q.module, "App") + "/", ""), (os.path.join(ROOT, q.module) + "/", ""), (os.path.join(WORK, q.name) + "/", ""), (ROOT + "/", ""),
                      (BUILD + "/", ""), (os.path.expanduser("~"), "~")):
        text = text.replace(place, to)
    return text


def errors(log, q):
    """What the compiler, the linker and the others said of this question, each with the lines that go with it."""
    got, lines, i = [], log.splitlines(), 0
    mine = re.compile(r"(?<!\w)%s(_Ask|_Tests|_UITests)?(?!\w)" % q.module)
    while i < len(lines):
        l = lines[i]
        if re.search(r"(^|: |\s)(fatal )?error: ", l) and mine.search(l) and not re.match(r"error: The file “Q_.*no such file", l):  # which only follows from another
            part = [l]
            while i + 1 < len(lines) and lines[i + 1].strip() and not re.match(r"/|[A-Z][A-Za-z]+ .*\(in target|note: |\*\* ", lines[i + 1]) and len(part) < 12:
                i += 1
                part.append(lines[i])
            if part not in got:
                got.append(part)
        elif re.match(r"(Ld|PhaseScriptExecution|CompileC|CompileAssetCatalog\w*|CompileStoryboard|CompileXIB|DataModelCompile|MomcCompile|CpResource|SwiftEmitModule|ProcessInfoPlistFile|CopyStringsFile|CompileMetalFile) .*in target '%s(_\w+)?' " % q.module, l):
            part = []
            j = i + 1
            while j < len(lines) and lines[j].strip():
                if not lines[j].startswith("    "):
                    part.append(lines[j])
                j += 1
            if any(re.search(r"error|Undefined|duplicate", p) for p in part) and part not in got:
                got.append(part[:40])
        i += 1
    if not got:  # a compiler that fell, for one: all that it said
        part, ours = [], False
        for l in lines + ["** "]:
            if re.match(r"[A-Z]\w+ .*\(in target '|(warning|error|note): |\*\* |The following build commands|.*In flight operation", l):
                if ours and any(re.search(r"error|Stack dump|Assertion|[Ff]atal|signal", p) for p in part):
                    got.append(part[:80])
                part, ours = [], re.search(r"\(in target '%s(_Ask|_Tests|_UITests)?'" % q.module, l) is not None
            elif ours and l.strip() and not l.startswith("    "):
                part.append(l[:1000])
    got.sort(key=lambda p: " error: " not in p[0])
    return plain("\n\n".join("\n".join(p) for p in got), q)


def guilty(log, questions):
    """Whose targets or files a build fell over."""
    at = log.find("The following build commands failed:")
    named = set(re.findall(r"in target '([^']+)'", log[at:])) if at >= 0 else set()
    for l in log.splitlines():
        if re.search(r"(^|: |\s)(fatal )?error: ", l):
            named |= set(re.findall(r"in target '([^']+)'", l)) | set(re.findall(r"/project/(Q_\w+)/", l))
            named |= set(re.findall(r"\b(Q_\w+)\b", l))
    return [q for q in questions if any(n == q.module or n in (q.module + "_Ask", q.module + "_Tests", q.module + "_UITests") for n in named)]


def fail(q, why):
    to = os.path.join(OUT, q.name)
    os.makedirs(to, exist_ok=True)
    q.failed = True
    write(os.path.join(to, "failed.txt"), why.strip() + "\n")
    say("%s failed: %s" % (q.name, why.strip().splitlines()[0][:160] if why.strip() else "?"))


def stuck(log, over, seen):
    """Apple's build service sometimes waits for itself for ever: if it says nothing for a minute while no compiler runs, it is ended."""
    size, since = -1, time.time()
    while not over.wait(10):
        now = os.path.getsize(log) if os.path.exists(log) else 0
        if now != size:
            size, since = now, time.time()
        elif time.time() - since > 60 and RUNNING:
            all = [l.split(None, 2) for l in subprocess.run(["ps", "-axo", "pid=,ppid=,command="], capture_output=True, text=True).stdout.splitlines()]
            if any(DERIVED in c and "/xcodebuild " not in c and "SWBBuildService" not in c for _, _, c in all):
                continue
            seen.append("it waited for itself")
            for pid, parent, c in all:
                if int(parent) in [p.pid for p in RUNNING] and "SWBBuildService" in c:  # ours, not that of another build
                    os.kill(int(pid), signal.SIGTERM)
            since = time.time()


HALVED = 0


def build(questions, falls=0):
    """Builds all that can be built, and gives those."""
    left = list(questions)

    def halves():
        global HALVED
        HALVED += 1
        half = len(left) // 2
        if HALVED > 5:  # the others have to wait for a round that goes better
            return build(left[:half], 1)
        good = build(left[:half], 1) + build(left[half:], 1)
        return build(good) if good else []  # once more all together: what is run is what was built last
    while left:
        generate(left, ROOT)
        log, over, fell = os.path.join(BUILD, "build.log"), threading.Event(), []
        if os.path.exists(log):
            os.unlink(log)
        threading.Thread(target=stuck, args=(log, over, fell), daemon=True).start()
        # The scan of explicit modules happens inside Apple's build service, and what overflows the stack there takes the whole build along.
        code, log = run(xcodebuild("build-for-testing", "-project", ROOT + "/Ask.xcodeproj", "-scheme", "Ask", "-destination", "id=" + PHONES[0].udid, "-IDEBuildingContinueBuildingAfterErrors=YES",
                                   "SWIFT_ENABLE_EXPLICIT_MODULES=NO"), log, limit=600)
        over.set()
        if code == 0:
            return left
        if "build system has crashed" in log:
            fell.append("it crashed")
        bad = guilty(log, left)
        why = {q.name: errors(log, q) for q in bad}
        if any(why.values()):  # the others may only have been in the way when the build service itself fell
            bad = [q for q in bad if why[q.name]]
        elif fell:
            falls += 1
            say("Apple's build service: %s; once more%s" % (fell[0], ", by halves" if falls > 1 and len(left) > 1 else ""))
            if falls > 1 and len(left) > 1:
                return halves()
            if falls > 1:
                fail(left[0], "Apple's build service falls over it: %s\n" % fell[0] + plain("\n".join(log.splitlines()[-40:]), left[0]))
                return []
            continue
        elif not bad:
            if len(left) == 1:
                fail(left[0], plain("\n".join(log.splitlines()[-60:]), left[0]))
                return []
            say("nobody in particular fails the build, so by halves: " + " | ".join(log.strip().splitlines()[-3:])[:400])
            return halves()
        else:
            shutil.copyfile(os.path.join(BUILD, "build.log"), os.path.join(BUILD, "build-unknown.log"))
        for q in bad:
            fail(q, why[q.name] or "\n".join(l for l in log[log.find("The following build commands failed:"):].splitlines() if q.module in l))
        left = [q for q in left if q not in bad]
    return []


def crash(path):
    """What matters of a crash report."""
    try:
        head, _, body = read(path).partition("\n")
        b = json.loads(body)
    except (ValueError, OSError):
        return ""
    lines = ["%s %s" % (json.loads(head).get("app_name"), json.loads(head).get("timestamp")), "exception: " + json.dumps(b.get("exception")), "termination: " + json.dumps(b.get("termination"))]
    lines += ["said: " + json.dumps(b["asi"])] if "asi" in b else []
    images = b.get("usedImages", [])
    for name, frames in [("last exception", b.get("lastExceptionBacktrace"))] + [("thread %d" % i, t.get("frames")) for i, t in enumerate(b.get("threads", [])) if t.get("triggered")]:
        if frames:
            lines += [name] + ["  %-28s %s%s" % (images[f["imageIndex"]].get("name", "?") if f.get("imageIndex", -1) < len(images) else "?", f.get("symbol", hex(f.get("imageOffset", 0))),
                                                " + %s" % f["symbolLocation"] if "symbolLocation" in f else "") + (" (%s:%s)" % (f["sourceFile"], f.get("sourceLine")) if "sourceFile" in f else "") for f in frames[:60]]
    return "\n".join(lines) + "\n"


def results(bundle):
    """Each test of a bundle of results: where, what it's called, how it went, why not."""
    code, said = run(["/usr/bin/xcrun", "xcresulttool", "get", "test-results", "tests", "--path", bundle], limit=180)
    try:
        nodes = json.loads(said[said.index("{"):])["testNodes"]
    except (ValueError, KeyError):
        return [], said
    all = []

    def go(n, where):
        if n.get("nodeType") == "Test Case":
            why = []

            def reasons(m):
                for c in m.get("children", []):
                    if c.get("nodeType") in ("Failure Message", "Runtime Warning"):
                        why.append(c.get("name", ""))
                    reasons(c)
            reasons(n)
            all.append((where, n.get("name"), n.get("result"), n.get("durationInSeconds") or 0, why))
        else:
            for c in n.get("children", []):
                go(c, where + [n.get("name", "")] if n.get("nodeType") not in ("Test Plan", "Device", "Test Plan Configuration") else where)
    for n in nodes:
        go(n, [])
    return all, said


def told(tests):
    return "".join("%-8s %s %.3f s%s\n" % (r, "/".join(w + [n]), d, "".join("\n         " + x.replace("\n", "\n         ") for x in y)) for w, n, r, d, y in tests)


def crashes(since, name):
    got = ""
    for f in sorted(glob.glob(os.path.join(REPORTS, name + "-*.ips"))):
        if os.path.getmtime(f) >= since:
            got += crash(f) + "\n"
    return got


NOISE = re.compile(r"""^\S+ \S+ Q_\w+\[[\d:a-f]+\] \[Default\] (Received request to|Idle notifier|Sending (main run loop|animations) idle).*\n(\s+"query runtime.*\n|\}\n)*|^objc\[\d+\]: Class \w+ is implemented in both .*\n|.*IDELaunchParametersSnapshot.*\n""", re.M)


def whole(q):
    """The answer is complete, as far as there is one."""
    to = os.path.join(OUT, q.name)
    os.makedirs(to, exist_ok=True)
    if not q.project:
        finish(q, to)
    shutil.rmtree(os.path.join(WORK, q.name), ignore_errors=True)
    q.over = True
    write(os.path.join(OUT, q.name + ".whole"), "")


def units(q):
    """What is still to be run of a question, each by xcodebuild's name for it, with the seconds that it takes."""
    if getattr(q, "over", False):
        return []
    at = os.path.join(q.folder, ".answered")
    had = json.loads(read(at)) if os.path.exists(at) else []
    all = [("Asks/%s/%s" % (q.module, t), sec) for t, _, sec in q.launches()] + [(q.module + "_" + k, sec) for k, sec in (("Tests", 15), ("UITests", 40)) if q.has[k]]
    most = max([limit(s) for _, s in q.cases], default=0)
    return [(u, DURATIONS.get(u) or max(sec, most / 5 if most > 60 else 0)) for u, sec in all if u not in had]  # who asks for five minutes will need one


def typed(q):
    """The keyboards that it asks for, which are only there for it."""
    return " ".join(k for k in re.findall(r"\w+", q.settings.get("keyboards", "")) if k in KEYBOARDS)


def nights(q):
    """Those of its units for which the phone is dark."""
    return {"Asks/%s/%s" % (q.module, t) for t, cs, _ in q.launches() if "dark" in cs[0][1]}


def strange(phone, part):
    """The cases that saw another phone than they asked for: one that has been open for hours may go on being light, whatever is asked of it."""
    all = []
    for q, us in part:
        for t, cs, _ in q.launches():
            if "Asks/%s/%s" % (q.module, t) in us:
                for c, _ in cs:
                    at = os.path.join(OUT, q.name, c + ".shown")
                    if os.path.exists(at) and read(at).strip() == ("1" if phone.dark else "2"):
                        all.append((q, c))
    return all


def watch(phone, log, questions, over):
    """XCTest waits for an app to be idle for as long as it takes, whatever it was told to allow, and now and then for ever for one that crashed as it
    opened: who exceeds the time of its cases is ended here, and who has been silent for longer than one case may take, with the process that runs the
    tests, and xcodebuild goes on with the next by another one."""
    limits = {"%s %s" % (q.module, t): allowed(cs) for q in questions for t, cs, _ in q.launches()}
    one = {q.module: (os.path.join(OUT, q.name), max([limit(s) for _, s in q.cases] + [60])) for q in questions}
    now, since, done = None, time.time(), set()

    def silent(of):
        """For how long neither the log nor the answer has had anything new, beyond what one case may take."""
        to, most = one.get(of.split()[0], ("", 300))
        files = [log] + (glob.glob(os.path.join(to, "*")) if to else [])
        return time.time() - max([os.path.getmtime(f) for f in files if os.path.exists(f)] + [since]) > most + 90
    while not over.wait(5):
        try:
            with open(log, encoding="utf-8", errors="replace") as f:
                all = re.findall(r"^Test Case '-\[(?:Asks\.)?(\w+ \w+)\]' (started|passed|failed)", f.read(), re.M)
        except OSError:
            continue
        last = (len(all), all[-1][0]) if all and all[-1][1] == "started" else None
        if last != now:
            now, since = last, time.time()
        if now and now not in done and (time.time() - since > limits.get(now[1], 240) + 60 or silent(now[1])):
            done.add(now)
            say("%s holds everybody up, so it's ended" % now[1])
            simctl("terminate", phone.udid, next((q.bundle for q in questions if q.module == now[1].split()[0]), ""))
            simctl("terminate", phone.udid, "dev.blinkrun.ask.xctrunner")


def noted(phone):
    """What whoever reads an answer has to know of the phone that gave it."""
    return "region %s: bar 09:41, no suggestions (or not always)\n" % phone.region() if phone.region() else ""


def begun_last(said, all):
    """The launch that was under way when the round was over, and for how many seconds, of `all` that there were."""
    began = re.findall(r"(?m)^Test Case '-\[Asks\.(\w+) (\w+)\]' started", said)
    done = re.findall(r"(?m)^Test Case '-\[Asks\.(\w+) (\w+)\]' (?:passed|failed) \(([\d.]+) seconds\)", said)
    if not began or began[-1] in [d[:2] for d in done]:
        return None, 0
    return "Asks/%s/%s" % began[-1], all - sum(float(d[2]) for d in done)


def chunk(phone, part):
    """Runs some launches of some questions on a phone in one go: a list of a question and the names of its units. Gives whether anything ran."""
    began, questions = time.time(), [q for q, _ in part]
    bundle, log = os.path.join(BUILD, "test-%s.xcresult" % phone.letter), os.path.join(BUILD, "test-%s.log" % phone.letter)
    shutil.rmtree(bundle, ignore_errors=True)
    longest = max([allowed(cs) for q in questions for _, cs, _ in q.launches()] + [120])
    over = threading.Event()
    if os.path.exists(log):
        os.unlink(log)
    threading.Thread(target=watch, args=(phone, log, questions, over), daemon=True).start()
    args = xcodebuild("test-without-building", "-xctestrun", max(glob.glob(os.path.join(DERIVED, "Build/Products/*.xctestrun")), key=os.path.getmtime), "-destination", "id=" + phone.udid,
                      "-resultBundlePath", bundle, "-test-timeouts-enabled", "YES", "-default-test-execution-time-allowance", "60", "-maximum-test-execution-time-allowance", str(int(longest + 60)),
                      "-collect-test-diagnostics", "never", *["-only-testing:" + u for _, us in part for u in us])
    args[args.index(DERIVED)] = os.path.join(BUILD, "DerivedTests-" + phone.letter)  # both may run at once
    code, said = run(args, log, env={"TEST_RUNNER_ASK_OUT": OUT})
    over.set()
    all, _ = results(bundle)
    if not re.search(r"(?m)^Test (Case|Suite) |^. Test ", said):
        say("TROUBLE, no test ran: " + " | ".join(said.strip().splitlines()[-8:])[-900:])
        return False
    for m, t, sec in re.findall(r"(?m)^Test Case '-\[Asks\.(\w+) (\w+)\]' (?:passed|failed) \(([\d.]+) seconds\)", said):
        DURATIONS["Asks/%s/%s" % (m, t)] = float(sec)
    for l in set(re.findall(r"(?m)^asked: (.* is closed now|XCTest waits in another way.*|something moves without end)", said)):
        say("%s: %s" % (phone.letter, l))
    if code == 124:  # the round was over before they were
        over_ = {"Asks/%s/%s" % x for x in re.findall(r"(?m)^Test Case '-\[Asks\.(\w+) (\w+)\]' (?:passed|failed) ", said)}
        cut, took = begun_last(said, time.time() - began)
        if cut:  # one that takes this long would never get done: it's answered with what it has. Any other gets more time in the next round
            DURATIONS[cut] = took if took > LONGEST else 1.5 * took
            if took > LONGEST:
                over_.add(cut)
                say("%s took %d s already, so what it has is its answer" % (cut, took))
        part = [(q, [u for u in us if u in over_]) for q, us in part]
        part = [(q, us) for q, us in part if us]
        say("%s was cut off: %d launches are over" % (phone.letter, len(over_)))
        if not part:
            return True
    wrong = strange(phone, part)
    if wrong and not phone.anew:
        say("%s isn't %s for %s: it starts anew" % (phone.letter, "dark" if phone.dark else "light", ", ".join(sorted({q.name for q, _ in wrong}))))
        phone.again()
        for q, us in part:
            for t, cs, _ in q.launches():
                for f in os.listdir(os.path.join(OUT, q.name)) if "Asks/%s/%s" % (q.module, t) in us and os.path.isdir(os.path.join(OUT, q.name)) else ():
                    if owner(f, [c for c, _ in q.cases]) in [c for c, _ in cs]:
                        os.unlink(os.path.join(OUT, q.name, f))
        return chunk(phone, part)
    for q, us in part:
        to = os.path.join(OUT, q.name)
        os.makedirs(to, exist_ok=True)
        mine = [t for t in all if t[0] and (t[0][-1] == q.module or t[0][0].split(".")[0].startswith(q.module + "_"))]
        ran = {"Asks/%s/%s" % (q.module, t[1].rstrip("()")): t[3] for t in mine}
        for u in us:
            if u in ran:
                DURATIONS[u] = ran[u]
        text = noted(phone)
        for m in re.finditer(r"(?ms)^Test Case '-\[(?:Asks\.)?%s (\w+)\]' started.*?^Test Case '-\[(?:Asks\.)?%s \1\]' \w+ .*?$" % (q.module, q.module), said):
            text += m.group(0) + "\n"
        for m in re.finditer(r"(?ms)^Test Suite '%s_\w+\.xctest' started.*?^Test Suite '%s_\w+\.xctest' \w+ at .*?$" % (q.module, q.module), said):
            text += m.group(0) + "\n"
        for f in sorted(glob.glob(os.path.join(to, "*.log"))):
            with open(f, encoding="utf-8", errors="replace") as one:
                printed = NOISE.sub("", one.read())
            if printed.strip():
                text += "\n--- the app printed, opened with %s:\n%s" % (os.path.basename(f)[:-4], printed)
            os.unlink(f)
        ended = "".join("%s was ended after %d s, more than one launch gets: ask for fewer cases at a time, or say `apart`\n" % (u, took) for u in us if code == 124 and u == cut)
        for name, what in (("tests.txt", ended + told(mine) or "no test of it ran\n"), ("log.txt", plain(NOISE.sub("", text) if text != noted(phone) else text + "\n".join(said.splitlines()[-80:]), q)), ("crash.txt", plain(crashes(began, q.module), q))):
            if what:
                with open(os.path.join(to, name), "a", encoding="utf-8") as f:  # after what the parts before this one had
                    f.write(what)
        at = os.path.join(q.folder, ".answered")
        write(at, json.dumps((json.loads(read(at)) if os.path.exists(at) else []) + list(us)))
        for c in [c for w, c in wrong if w is q]:
            with open(os.path.join(to, "asked.cases"), "a", encoding="utf-8") as f:
                f.write("%s: the phone was %s, against what it asked for\n" % (c, "light" if phone.dark else "dark"))
        nothing = finish(q, to, more=bool(units(q)))
        if units(q):
            write(os.path.join(OUT, q.name + ".part"), "")
        else:
            if nothing:
                write(os.path.join(to, "failed.txt"), "no answer, or not all of it, came of: %s\ncases.txt, tests.txt, log.txt and crash.txt may say why\n" % ", ".join(nothing))
            whole(q)
    say("%s: %d launches of %d questions in %d s, exit code %d: %s" % (phone.letter, sum(len(us) for _, us in part), len(part), time.time() - began, code, ", ".join(q.name for q in questions)))
    return True


def project(phone, q):
    """A whole project, with its own tests."""
    began, to, bundle = time.time(), os.path.join(OUT, q.name), os.path.join(BUILD, "project.xcresult")
    os.makedirs(to, exist_ok=True)
    shutil.rmtree(bundle, ignore_errors=True)
    only = ["-only-testing:" + x.strip() for x in q.settings.get("only", "").split(",") if x.strip()]
    args = xcodebuild("test", "-project", os.path.join(q.project, q.settings["project"]), "-scheme", q.settings["scheme"], "-destination", "id=" + phone.udid, "-resultBundlePath", bundle,
                      "-test-timeouts-enabled", "YES", "-default-test-execution-time-allowance", "60", "-maximum-test-execution-time-allowance", "180", *only)
    args[args.index(DERIVED)] = os.path.join(BUILD, "DerivedProjects", q.name)
    limit = float(q.settings.get("limit", 20 * 60))
    code, said = run(args, os.path.join(BUILD, "project.log"), limit=limit, env={"TEST_RUNNER_ASK_OUT": OUT})
    if code == 124 and time.time() - began < limit - 5 and late(q) < 4:  # the round was over before it was
        DURATIONS[q.name] = 1.5 * (time.time() - began)
        say("%s didn't get done in %d s" % (q.name, time.time() - began))
        shutil.rmtree(to, ignore_errors=True)
        return False
    all, raw = results(bundle)
    write(os.path.join(to, "log.txt"), noted(phone) + plain(said, q))
    write(os.path.join(to, "tests.txt"), told(all) or "no test ran\n")
    if all:
        write(os.path.join(to, "tests.json"), raw)
        for w, n, r, d, y in all:
            if "activit" in "/".join(w + [n]).lower():
                _, said = run(["/usr/bin/xcrun", "xcresulttool", "get", "test-results", "activities", "--test-id", "%s/%s" % (w[-1], n), "--path", bundle], limit=60)
                write(os.path.join(to, "activities-%s-%s.json" % (w[-1], re.sub(r"\W", "", n))), said)
        run(["/usr/bin/xcrun", "xcresulttool", "export", "attachments", "--path", bundle, "--output-path", os.path.join(to, "attachments")], limit=120)
    else:
        lines = said.splitlines()
        wrong = [i for i, l in enumerate(lines) if "error:" in l]
        write(os.path.join(to, "failed.txt"), plain("\n".join(l for i in wrong for l in lines[i:i + 6]) or "\n".join(lines[-60:]), q))
    fell = "".join(crashes(began, n) for n in {os.path.basename(a)[:-4] for a in glob.glob(os.path.join(BUILD, "DerivedProjects", q.name, "Build/Products/Debug-iphonesimulator/*.app"))})
    if fell:
        write(os.path.join(to, "crash.txt"), plain(fell, q))
    whole(q)
    DURATIONS[q.name] = time.time() - began
    together(*phone.look())  # whatever its tests left behind
    say("%s: %s: %d tests in %d s, exit code %d" % (phone.letter, q.name, len(all), time.time() - began, code))
    return True


def expected(q):
    if q.project:
        return DURATIONS.get(q.name) or q.seconds()
    return sum(sec for _, sec in units(q))


def late(q):
    """How many rounds it has waited for its turn."""
    at = os.path.join(q.folder, ".late")
    return int(read(at) or 1) if os.path.exists(at) else 0


def named(q):
    """Its place in order.txt, which has those that somebody can't go on without; None if it isn't there."""
    at = os.path.join(os.path.dirname(os.path.abspath(__file__)), "order.txt")
    return next((i for i, o in enumerate(read(at).split() if os.path.exists(at) else []) if fnmatch.fnmatch(q.name, o)), None)


def turn(q):
    """Who is named comes first, then who has a part of its answer, then who has waited longest since it was ready."""
    at, place = os.path.join(q.folder, "ready"), named(q)
    return 1000 if place is None else place, not os.path.exists(os.path.join(q.folder, ".answered")), os.path.getmtime(at) if os.path.exists(at) else 0, q.name


TYPES = re.compile(r"typeText|typeKey|XCUIKeyboardKey|[bB]ecomeFirstResponder|FocusState|defaultFocus|searchFields|[tT]extFields|textViews|\.keyboards")
SYSTEMS = re.compile(r"""UIActivityViewController|ShareLink|file(Importer|Exporter|Mover)|UIDocument(Picker|Browser|Interaction)|PHPicker|[pP]hotosPicker|UIImagePicker
    |type\s*=\s*[\\"']*(?:datetime-local|date|time|month|week)\b # a page has the app's language and region, but for these fields of it
    |SFSafari|ASWebAuth|request\w*Authorization|requestAccess|MF(Mail|Message)Compose|QLPreview|quickLookPreview|UIPasteControl|PasteButton|springboard|InterruptionMonitor|Apple(Languages|Locale)""", re.X)


def last(name):
    """Whether it may press the keys of a keyboard at the end of this round."""
    return len(PHONES) > 1 and name in LAST


def kept(folder):
    """Why a question has to wait for more than its turn, or None."""
    at = os.path.join(os.path.dirname(os.path.abspath(__file__)), "hold.txt")
    listed = read(at).split() if os.path.exists(at) else []
    if "!" + os.path.basename(folder) in listed:  # looked at: what is asked of it now isn't touched by any of this
        return None
    if any(fnmatch.fnmatch(os.path.basename(folder), h) for h in listed):
        return "hold.txt"
    said = "\n".join(read(f) for end in ("swift", "html", "htm", "js") for f in glob.glob(os.path.join(folder, "**/*." + end), recursive=True))
    if last(os.path.basename(folder)):
        return None
    if re.search(r"\btypeKey\b", said):
        return "it uses typeKey, after which a phone shows no keyboard of its own any more"
    if os.path.isdir(os.path.join(folder, "Project")) and "XCUIApplication" not in said:  # words for the compiler: nobody opens its app
        return None
    if TYPES.search(said) and any(p.marked() for p in PHONES):
        return "it types, and a phone has seen a keyboard with keys"
    about = "\n".join(read(os.path.join(folder, f)) for f in ("Question.swift", "settings.txt") if os.path.exists(os.path.join(folder, f)))
    looks = not re.search(r"(?m)^(?://)?\s*keyboard:\s*any\b", about)  # its author says that it isn't about the keyboard's own looks and words
    if (looks and TYPES.search(said) or SYSTEMS.search(said)) and any(p.region() for p in PHONES):
        return "it types or shows what the system writes, and the phones aren't in en_US"
    return None


def take():
    """What is complete and waits. From here on it's ours: what comes under the same name is another question."""
    got, held = [], {}
    for name in sorted(os.listdir(INCOMING), key=lambda n: os.path.getmtime(os.path.join(INCOMING, n))):
        if name.startswith("."):
            continue
        why = kept(os.path.join(INCOMING, name))
        if why:
            held.setdefault(why, []).append(name)
            continue
        to = os.path.join(WORK, name)
        shutil.rmtree(to, ignore_errors=True)
        os.rename(os.path.join(INCOMING, name), to)
        for old in (os.path.join(OUT, name), os.path.join(OUT, name + ".whole")) if not os.path.exists(os.path.join(to, ".answered")) else ():
            shutil.rmtree(old, ignore_errors=True) if os.path.isdir(old) else os.path.exists(old) and os.unlink(old)
        try:
            got.append(Question(to, asked=True))
        except (Wrong, ValueError) as e:
            os.makedirs(os.path.join(OUT, name), exist_ok=True)
            write(os.path.join(OUT, name, "failed.txt"), "not a question yet: %s\n" % e)
            write(os.path.join(OUT, name + ".whole"), "")
    for why, names in held.items():
        say("kept back: %s: %s" % (why, ", ".join(names)))
    return got


def back(questions):
    """There was no time for these."""
    for q in questions:
        to = os.path.join(INCOMING, q.name)
        if os.path.exists(to):  # a newer one is there already
            shutil.rmtree(os.path.join(WORK, q.name), ignore_errors=True)
        else:
            write(os.path.join(WORK, q.name, ".late"), str(late(q) + 1))
            os.rename(os.path.join(WORK, q.name), to)
            os.utime(to, (0, 0))
    if questions:
        say("for the next round: " + ", ".join(q.name for q in questions))


def groups(questions):
    """Together in one project is what has no names of packages in common."""
    all = []
    for q in questions:
        for g, names in all:
            if not names & q.names():
                g.append(q)
                names |= q.names()
                break
        else:
            all.append(([q], set(q.names())))
    return [g for g, _ in all]


def choose(questions, seconds, first, two=False):
    """What is run in the time that is left, which is that of all phones together: who is named; in a quarter of it what costs next to nothing, whoever
    asks; then all in turn, the long and the short, and of something long as much as there's time for."""
    plan, left, alone, spare = [], seconds, seconds / 3, seconds / 4

    def put(q, most=None):
        nonlocal left, alone, spare
        if q in [x for x, _ in plan]:
            return
        twice = 2 if q.quiet and two else 1  # the other phone stands still meanwhile
        room = min(left, alone if q.quiet else left, spare if most else left) / twice
        us, sum_ = units(q), 0
        if most and (expected(q) > most or max([limit(s) for _, s in q.cases], default=0) > 60):  # who asks for longer may take it
            return
        if expected(q) > room:
            if not (expected(q) > 100 and room > 60 or first and not plan):
                return
            some = []
            for u in us:
                if not some or sum_ + u[1] <= room:
                    some.append(u)
                    sum_ += u[1]
            us = some
        sum_ = sum(sec for _, sec in us) * twice
        plan.append((q, us))
        left -= sum_
        if q.quiet:
            alone -= sum_
        if most:
            spare -= sum_
    for q in questions:
        if named(q) is not None:
            put(q)
    for q in questions:
        put(q, 15)
    for q in questions:
        put(q)
    return plan


def cost(errand):
    return sum(sec for _, sec in errand[1]) + (150 if errand[4] else 0)  # keyboards of its own: the phone starts anew before and after


class Errands:
    """What the phones have to do until `until`, each taking the next that waits. An errand is a question, its units that want the same phone, and what that is like."""
    def __init__(self, plan, until, first, more=(), soft=0):
        self.all, self.until, self.first, self.lock = [], until, first, threading.Condition()
        # `more` is for a phone that has nothing of the plan to do, and on the first one until `soft`, when other work begins there.
        self.more, self.soft = [(q, units(q), False, False, "") for q in more if not q.quiet and not nights(q) and "phone" not in q.settings and not typed(q)], soft
        self.alone = self.gone = False  # whether the first phone is at something quiet, and whether it's done with everything
        self.at = {}  # which phone a question is on: on one only, as all that it says goes into one folder
        for quiet in True, False:
            for dark in False, True:
                for q, us in plan:
                    mine = [u for u in us if (u[0] in nights(q)) == dark]
                    if mine and q.quiet == quiet:
                        self.all.append((q, mine, dark, quiet, typed(q)))

    def end(self, phone):
        """Until when it may work: as long as the other one is at something long there's no reason to stand still."""
        return min(HARD - 120, max([self.until] + [p.over for p in PHONES if p is not phone and p.busy]))

    def beside(self, phone, spare):
        """What of `more` can be done by then."""
        until = self.soft if phone is PHONES[0] and self.soft < SOFT else self.end(phone)
        return [e for e in self.more if self.at.get(e[0].name, phone) is phone and cost(e) <= spare and passed() + phone.ahead + cost(e) <= until]

    def next(self, phone):
        """About a minute and a half of work for this phone, or None when there's no more for it."""
        with self.lock:
            while True:
                fits = [e for e in self.all if e[0].settings.get("phone", "" if phone.trial else phone.letter) == phone.letter]
                # Who is named comes first, on both phones. Then who measures time, on the first one, while the other stands still; then all others.
                one = PHONES[0]
                quiet = [e for e in self.all if e[3] and e[0].settings.get("phone", one.letter) == one.letter and (self.first or passed() + one.ahead + cost(e) <= self.until)]
                urgent = [e for e in quiet if named(e[0]) is not None]
                fits = [e for e in fits if not e[3]]
                fits, spare = [e for e in fits if named(e[0]) is not None] or fits, HARD
                if quiet and not self.gone and (urgent or not fits or named(fits[0][0]) is None) or self.alone:
                    if phone.busy:  # it asks ahead
                        return None
                    others = {id(p): p for p in self.at.values() if p is not phone}.values()
                    if phone is not one or others:  # it stands still, unless the other one is at something long and there is what fits beside that
                        spare = 0 if self.alone else max([p.over for p in others], default=0) - passed() - 15
                        fits = [e for e in fits if cost(e) <= spare and self.at.get(e[0].name, phone) is phone] or self.beside(phone, spare)
                        if not fits:
                            self.lock.wait(2)
                            continue
                    else:
                        fits = urgent or quiet
                if phone.resting or phone.falls > 2 or passed() > HARD - 60:
                    return None
                fits = fits or self.beside(phone, spare)
                if not fits:
                    return None
                free = [e for e in fits if self.at.get(e[0].name, phone) is phone] or self.beside(phone, spare)
                if not free:
                    if phone.busy:  # it asks ahead: there may be something by the time that it's done
                        return None
                    self.lock.wait(2)
                    continue
                free = [e for e in free if self.first or passed() + phone.ahead + cost(e) <= self.end(phone)] or self.beside(phone, spare)
                if not free:
                    return None
                kind = next((e for e in free if e[2] == phone.wants), free[0])
                part, sum_ = [], 0
                for e in [e for e in free if e[2:] == kind[2:]]:
                    if part and (sum_ + cost(e) > min(spare, 240 if kind[3] else 90) or passed() + phone.ahead + sum_ + cost(e) > self.end(phone)):
                        break
                    part.append(e)
                    sum_ += cost(e)
                self.first = False
                phone.wants = kind[2]
                if not phone.busy:
                    phone.over = passed() + sum_
                self.alone = self.alone or kind[3]
                for e in part:
                    (self.all if e in self.all else self.more).remove(e)
                    self.at[e[0].name] = phone
                return part, sum_, kind[2]

    def done(self, part, phone, still):
        with self.lock:
            if any(e[3] for e in part):
                self.alone = False
            for e in part:
                if e[0].name not in still:
                    self.at.pop(e[0].name, None)
            self.lock.notify_all()


def ready(phone, errand):
    """Its apps are put on the phone."""
    if errand:
        new = [q for q, *_ in errand[0] if q.module not in phone.has]
        for q, (code, said) in zip(new, together(*[("install", phone.udid, os.path.join(PRODUCTS, q.module + ".app")) for q in new])):
            if code:
                fail(q, "it can't be installed: " + said)
                whole(q)
            phone.has.add(q.module)
    return errand


def proven(phone, errands):
    """Once it has been erased a phone does nothing for others before LOOK has found en_US, 9:41 and a keyboard with its suggestions on it."""
    new = os.path.join(BUILD, "erased-" + phone.letter)
    if not os.path.exists(new):
        return True
    first = [e for e in errands.all if e[0].name == LOOK]
    if first:
        with errands.lock:
            errands.all = [e for e in errands.all if e[0].name != LOOK]
        ready(phone, (first, 0, False))
        chunk(phone, [(q, [u for u, _ in us]) for q, us, *_ in first])
    at = os.path.join(OUT, LOOK, "look.ask.txt")
    good = bool(first) and os.path.exists(at) and "all as it should be" in read(at)
    say("%s was erased, and %s" % (phone.letter, "is as it should be" if good else "isn't as it should be: it rests" if first else "nobody has asked %s of it yet: it rests" % LOOK))
    if good:
        os.unlink(new)
    phone.resting = not good
    return good


def serve(phone, errands):
    """One phone's work. While it does one part, the apps of the next one are put on it."""
    phone.opening.join()
    proven(phone, errands)
    phone.busy, phone.ahead, phone.wants = False, 0, phone.dark
    try:
        with ThreadPoolExecutor(1) as beside:
            now = ready(phone, errands.next(phone))
            while now:
                part, seconds, dark = now
                phone.busy, phone.ahead, phone.over = True, seconds, passed() + seconds
                phone.typing(part[0][4])
                following = None if any(e[3] for e in part) else beside.submit(lambda: ready(phone, errands.next(phone)))  # nothing beside who measures time
                todo = [(q, [u for u, _ in us]) for q, us, *_ in part if units(q)]
                if todo and passed() + seconds > HARD - 45:  # what was before it took far longer than thought: it's for the next round
                    todo = []
                if todo:
                    phone.turn(dark)
                    phone.falls += not chunk(phone, todo)
                now = following and following.result()
                phone.busy, phone.ahead = False, 0
                errands.done(part, phone, [e[0].name for e in now[0]] if now else [])
                now = now or ready(phone, errands.next(phone))
    finally:
        phone.typing("")
        if phone is PHONES[0]:
            errands.gone = True


def load(over):
    """Two phones are fine as long as the machine has something left. If it hasn't for two minutes, the second one takes no more."""
    idle, full = [], 0
    while not over.wait(5):
        r = subprocess.run(["/usr/bin/top", "-l", "2", "-s", "5", "-n", "0"], stdin=subprocess.DEVNULL, capture_output=True, text=True).stdout
        m = re.findall(r"([\d.]+)% idle", r)
        if m:
            idle.append(float(m[-1]))
            full = full + 1 if idle[-1] < 5 else 0
            if full >= 12 and len(PHONES) > 1 and not PHONES[1].resting:
                PHONES[1].resting = True
                say("the machine has been full for two minutes: %s takes no more in this round" % PHONES[1].letter)
    if idle:
        say("the machine was %d %% busy, at most %d %%; load %s" % (100 - sum(idle) / len(idle), 100 - min(idle), " ".join("%.0f" % l for l in os.getloadavg())))


def work(questions):
    """Answers what there's time for, and gives the rest."""
    rest, first, one = [], True, PHONES[0]
    # Whole projects that have waited for long get up to half of the first phone's round, but after what costs little: many wait for that.
    urgent, theirs = [], 0
    for q in sorted([q for q in questions if q.project and late(q)], key=turn):
        if not urgent or theirs + expected(q) <= SOFT / 2:
            urgent.append(q)
            theirs += expected(q)
    others = [q for q in questions if q.project and q not in urgent]
    soft = SOFT - min(theirs, SOFT / 2)

    def projects():
        one.turn(False)
        for q in urgent + others:
            if not first and passed() + expected(q) > (HARD - 90 if q in urgent else SOFT + 60) or not project(one, q):
                rest.append(q)
        urgent.clear(), others.clear()
    for group in groups([q for q in questions if not q.project]):
        if passed() > soft:
            rest += group
            continue
        began = time.time()
        good = build(group)
        say("built %d of %d in %d s" % (len(good), len(group), time.time() - began))
        for q in group:
            if getattr(q, "failed", False):
                whole(q)
            elif q not in good:
                rest.append(q)
        one.opening.join()
        over = threading.Event()
        watching = threading.Thread(target=load, args=(over,))
        watching.start()
        for p in PHONES:
            p.has = set()
        keys = [q for q in good if last(q.name)]
        good = [q for q in good if q not in keys]
        while good and (first or passed() + 30 + min(sec for q in good for _, sec in units(q)) < SOFT + 60):
            able = [p for p in PHONES if not p.resting and not p.trial and p.falls < 3]
            time_ = sum(max(0, (soft if p is one else SOFT) + 30 - passed()) for p in able)
            plan = choose(sorted(good, key=turn), time_, first, len(able) > 1) + [(q, units(q)) for q in good if "phone" in q.settings]
            plan = [x for i, x in enumerate(plan) if x[0] not in [y[0] for y in plan[:i]]]
            if not plan:
                break
            say("%d questions are next, %d have to wait" % (len(plan), len(good) - len(plan)))
            more = [q for q in sorted(good, key=turn) if q not in [x for x, _ in plan]]
            errands, had = Errands(plan, SOFT + 120, first, more, soft), sum(len(units(q)) for q in good)
            first = False
            hands = [threading.Thread(target=serve, args=(p, errands)) for p in PHONES]
            for h in hands:
                h.start()
            hands[0].join()
            if theirs:  # the other phone goes on meanwhile
                projects()
            for h in hands:
                h.join()
            good = [q for q in good if units(q)]
            if sum(len(units(q)) for q in good) == had:
                break
        keys = [(q, [u for u, _ in units(q)]) for q in keys if units(q)]
        if len(keys) == len(LAST) and keys and not PHONES[1].resting and passed() + sum(expected(q) for q, _ in keys) < HARD - 90:
            say("%s: last of all %s, which press the keys of a keyboard" % (PHONES[1].letter, ", ".join(q.name for q, _ in keys)))
            PHONES[1].resting = True
            write(PHONES[1].keyed(), "")
            ready(PHONES[1], ([(q,) for q, _ in keys], 0, False))
            PHONES[1].turn(False)
            chunk(PHONES[1], keys)
        over.set()
        watching.join()
        rest += good + [q for q, _ in keys if units(q)]
    if urgent or others:
        one.opening.join()
        projects()
    return rest


def slot(at="~/.local/share/claude-mini/travas/vaga-*"):
    """Whether a slot is ours. After an hour's wait the queue starts one without any, for the case that a slot hangs; that isn't for us."""
    for f in glob.glob(os.path.expanduser(at)):
        when, _, who = read(f).strip().partition(" ")
        if who.startswith("blinkrun-ask ") and abs(time.time() - float(when)) < 120:
            return True
    return False


if __name__ == "__main__":
    if not slot():
        print("an hour went by without a slot: to wait again")
        sys.exit(0)
    signal.signal(signal.SIGTERM, over)
    signal.signal(signal.SIGHUP, over)
    for d in (INCOMING, OUT, WORK):
        os.makedirs(d, exist_ok=True)
    for name in os.listdir(WORK):  # of a round that was cut off
        if os.path.exists(os.path.join(INCOMING, name)):
            shutil.rmtree(os.path.join(WORK, name))
        else:
            os.rename(os.path.join(WORK, name), os.path.join(INCOMING, name))
    memory = os.path.join(BUILD, "durations.json")
    DURATIONS = json.loads(read(memory)) if os.path.exists(memory) else {}
    say("the slot is ours")
    for p in phones():
        if p.region() or p.marked():
            say("%s: %s" % (p.letter, "; ".join(x for x in ("its region is " + p.region() if p.region() else "", "it has seen a keyboard with keys, so it shows none of its own" if p.marked() else "") if x)))
        p.opening = threading.Thread(target=p.open, daemon=True)
        p.opening.start()
    if any(p.region() for p in PHONES):  # before it's decided who goes
        for p in PHONES:
            p.opening.join()
            say("%s: its region is %s" % (p.letter, p.region() or "en_US"))
    try:
        rest = []
        while True:
            questions = take()
            if not questions:
                break
            say("%d questions: %s" % (len(questions), ", ".join(q.name for q in questions)))
            rest = work(questions)
            if rest or passed() > 9 * 60:
                break
        back(rest)
        # What came meanwhile and doesn't compile is told so now, not after the next wait.
        if passed() < SOFT + 3 * 60 and len(os.listdir(INCOMING)) > len(rest):
            new = take()
            for group in groups([q for q in new if not q.project and q.name not in [r.name for r in rest]]):
                good = build(group)
                say("looked ahead: %d of %d can be built" % (len(good), len(group)))
                for q in group:
                    if getattr(q, "failed", False):
                        whole(q)
                        new.remove(q)
            back(new)
    finally:
        write(memory, json.dumps(DURATIONS, indent=1, sort_keys=True))
        if not os.listdir(INCOMING):
            for p in [p for p in PHONES if p.is_ours()]:
                subprocess.Popen(["/usr/bin/xcrun", "simctl", "shutdown", p.udid], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        say("the slot is free")
