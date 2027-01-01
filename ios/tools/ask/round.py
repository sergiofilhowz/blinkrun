"""One slot of the Mac's queue, used well. It runs there, as `timeout <seconds> python3 round.py xcodebuild round`: the queue's own `timeout` waits
for a slot and keeps it for as long as this goes on, so that several builds and tests in a row count as the one that they are.

What is in incoming/ when the slot is ours goes along, and what comes while there is time left, too. Each question's answer is put together
in out/<name>/, and is whole when out/<name>.whole is there. What had no time left goes back to incoming/."""
import fnmatch, glob, json, os, re, shutil, signal, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor

BUILD = os.path.expanduser("~/claude-builds/blinkrun-ask")
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
from project import Question, Wrong, allowed, finish, generate, owner, read, write

BEGAN = time.time()
SOFT, HARD = 15 * 60, 24 * 60  # no more questions after the first; whatever runs is ended after the second
INCOMING, OUT, WORK, ROOT, DERIVED = (os.path.join(BUILD, x) for x in ("incoming", "out", "work", "project", "DerivedData"))
PRODUCTS = os.path.join(DERIVED, "Build/Products/Debug-iphonesimulator")
DEVICE = "claude-blinkrun-ask iPhone 17"
RUNTIME = "com.apple.CoreSimulator.SimRuntime.iOS-27-2"
REPORTS = os.path.expanduser("~/Library/Logs/DiagnosticReports")
running = None


def say(s):
    print("%4d s  %s" % (time.time() - BEGAN, s), flush=True)


def passed():
    return time.time() - BEGAN


def run(args, log=None, limit=None, env=None):
    """Runs to its end, or to the end of its time; gives the exit code and what it said."""
    global running
    limit = max(5, min(limit or HARD, HARD - passed()))
    to = open(log, "wb") if log else subprocess.PIPE
    p = running = subprocess.Popen(args, stdout=to, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, env=dict(os.environ, **(env or {})), cwd=BUILD)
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
    running = None
    if log:
        to.close()
        with open(log, encoding="utf-8", errors="replace") as f:
            return p.returncode, f.read()
    return p.returncode, (said or b"").decode(errors="replace")


def over(*_):
    if running:
        running.send_signal(signal.SIGINT)
        try:
            running.wait(15)
        except subprocess.TimeoutExpired:
            running.kill()
    sys.exit(143)


def simctl(*args, limit=120):
    """Not by `run`: the simulator opens while something else is built."""
    try:
        r = subprocess.run(["/usr/bin/xcrun", "simctl"] + list(args), stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=limit)
        return r.returncode, r.stdout.decode(errors="replace")
    except subprocess.TimeoutExpired:
        return 124, "simctl %s took longer than %d s" % (args[0], limit)


def together(*calls):
    """Several simctl at once: each one waits long for its service when the machine is busy (22 s on 2027-01-01), and it waits for all alike."""
    with ThreadPoolExecutor(32) as all:
        return list(all.map(lambda c: simctl(*c), calls))


def device():
    """The simulator, and whether it's new. Its number is kept: to ask for it costs as much as anything else."""
    known = os.path.join(BUILD, "device.txt")
    if os.path.exists(known) and os.path.isdir(os.path.expanduser("~/Library/Developer/CoreSimulator/Devices/" + read(known).strip())):
        return read(known).strip(), False
    code, said = simctl("list", "devices", "-j")
    udid = next((d["udid"] for all in json.loads(said)["devices"].values() for d in all if d["name"] == DEVICE), None)
    fresh = udid is None
    if fresh:
        code, said = simctl("create", DEVICE, "iPhone 17", RUNTIME)
        if code:
            raise SystemExit("no simulator: " + said)
        udid = said.strip().split()[-1]
    write(known, udid + "\n")
    return udid, fresh


def bar(u):
    return "status_bar", u, "override", "--time", "9:41", "--batteryState", "discharging", "--batteryLevel", "100", "--wifiBars", "3", "--cellularBars", "4"


def boot(u, fresh):
    simctl("bootstatus", u, "-b", limit=400)
    if fresh:
        together(("spawn", u, "defaults", "write", "-g", "AppleLocale", "en_US"), ("spawn", u, "defaults", "write", "-g", "AppleLanguages", "-array", "en-US"),
                 ("spawn", u, "defaults", "write", "com.apple.keyboard.preferences", "DidShowContinuousPathIntroduction", "-bool", "true"))
        simctl("shutdown", u)
        simctl("bootstatus", u, "-b", limit=400)
    if simctl("getenv", u, "HOME")[0]:  # it was just about to close
        simctl("bootstatus", u, "-b", limit=400)
    there = together(("listapps", u), ("ui", u, "appearance", "light"), ("ui", u, "content_size", "large"), bar(u))[0][1]
    together(*[("uninstall", u, b) for b in set(re.findall(r'"(dev\.blinkrun\.ask\.[\w.-]+)" *=', there))])  # of a round that was cut off
    say("the simulator is open")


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
    mine = "/%s/" % q.module
    while i < len(lines):
        l = lines[i]
        if re.search(r"(^|: |\s)(fatal )?error: ", l) and (mine in l or "'%s" % q.module in l or "/%s" % q.module in l):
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
                part, ours = [], "(in target '%s" % q.module in l and re.search(r"in target '%s(_Ask|_Tests|_UITests)?'" % q.module, l) is not None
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
        elif time.time() - since > 60 and running:
            all = [l.split(None, 2) for l in subprocess.run(["ps", "-axo", "pid=,ppid=,command="], capture_output=True, text=True).stdout.splitlines()]
            if any(DERIVED in c and "/xcodebuild " not in c and "SWBBuildService" not in c for _, _, c in all):
                continue
            seen.append("it waited for itself")
            for pid, parent, c in all:
                if int(parent) == running.pid and "SWBBuildService" in c:  # ours, not that of another build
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
        return build(good) if len(good) > half else good
    while left:
        generate(left, ROOT)
        log, over, fell = os.path.join(BUILD, "build.log"), threading.Event(), []
        if os.path.exists(log):
            os.unlink(log)
        threading.Thread(target=stuck, args=(log, over, fell), daemon=True).start()
        # The scan of explicit modules happens inside Apple's build service, and what overflows the stack there takes the whole build along.
        code, log = run(xcodebuild("build-for-testing", "-project", ROOT + "/Ask.xcodeproj", "-scheme", "Ask", "-destination", "id=" + UDID, "-IDEBuildingContinueBuildingAfterErrors=YES",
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
    return [(u, DURATIONS.get(u, sec)) for u, sec in all if u not in had]


def nights(q):
    """Those of its units for which the phone is dark."""
    return {"Asks/%s/%s" % (q.module, t) for t, cs, _ in q.launches() if "dark" in cs[0][1]}


def phone(dark):
    """XCUIDevice makes the simulator dark only seconds later, if at all, so that is done from outside, for all that want it in one go."""
    global DARK
    if dark != DARK:
        code, said = simctl("ui", UDID, "appearance", "dark" if dark else "light")
        DARK = dark
        say("the phone is %s%s" % ("dark" if dark else "light", ", they say: " + said.strip() if code else ""))


DARK = REBOOTED = False


def strange(part):
    """The cases that saw another phone than they asked for: one that has been open for hours may go on being light, whatever is asked of it."""
    all = []
    for q, us in part:
        for t, cs, _ in q.launches():
            if "Asks/%s/%s" % (q.module, t) in us:
                for c, _ in cs:
                    at = os.path.join(OUT, q.name, c + ".shown")
                    if os.path.exists(at) and read(at).strip() == ("1" if DARK else "2"):
                        all.append((q, c))
    return all


def watch(log, questions, over):
    """XCTest waits for an app to be idle for as long as it takes, whatever it was told to allow: who exceeds the time of its case is ended here,
    with the process that runs the tests, and xcodebuild goes on with the next by another one."""
    limits = {"%s %s" % (q.module, t): allowed(cs) for q in questions for t, cs, _ in q.launches()}
    now, since, done = None, time.time(), set()
    while not over.wait(5):
        try:
            with open(log, encoding="utf-8", errors="replace") as f:
                all = re.findall(r"^Test Case '-\[(?:Asks\.)?(\w+ \w+)\]' (started|passed|failed)", f.read(), re.M)
        except OSError:
            continue
        last = (len(all), all[-1][0]) if all and all[-1][1] == "started" else None
        if last != now:
            now, since = last, time.time()
        if now and now not in done and time.time() - since > limits.get(now[1], 240) + 60:
            done.add(now)
            say("%s holds everybody up, so it's ended" % now[1])
            simctl("terminate", UDID, next((q.bundle for q in questions if q.module == now[1].split()[0]), ""))
            simctl("terminate", UDID, "dev.blinkrun.ask.xctrunner")


def chunk(part):
    """Runs some launches of some questions in one go: a list of a question and the names of its units. Gives whether anything ran."""
    began, questions = time.time(), [q for q, _ in part]
    bundle, log = os.path.join(BUILD, "test.xcresult"), os.path.join(BUILD, "test.log")
    shutil.rmtree(bundle, ignore_errors=True)
    longest = max([allowed(cs) for q in questions for _, cs, _ in q.launches()] + [120])
    over = threading.Event()
    if os.path.exists(log):
        os.unlink(log)
    threading.Thread(target=watch, args=(log, questions, over), daemon=True).start()
    code, said = run(xcodebuild("test-without-building", "-project", ROOT + "/Ask.xcodeproj", "-scheme", "Ask", "-destination", "id=" + UDID, "-resultBundlePath", bundle,
                                "-test-timeouts-enabled", "YES", "-default-test-execution-time-allowance", "60", "-maximum-test-execution-time-allowance", str(int(longest + 60)),
                                "-collect-test-diagnostics", "never", *["-only-testing:" + u for _, us in part for u in us]), log, env={"TEST_RUNNER_ASK_OUT": OUT})
    over.set()
    all, _ = results(bundle)
    if not re.search(r"(?m)^Test (Case|Suite) |^. Test ", said):
        say("TROUBLE, no test ran: " + " | ".join(said.strip().splitlines()[-8:])[-900:])
        return False
    global REBOOTED
    wrong = strange(part)
    if wrong and not REBOOTED:
        REBOOTED = True
        say("the phone isn't %s for %s: it starts anew" % ("dark" if DARK else "light", ", ".join(q.name for q, _ in wrong)))
        simctl("shutdown", UDID)
        simctl("bootstatus", UDID, "-b", limit=400)
        together(("ui", UDID, "appearance", "dark" if DARK else "light"), bar(UDID))
        for q, us in part:
            for t, cs, _ in q.launches():
                for f in os.listdir(os.path.join(OUT, q.name)) if "Asks/%s/%s" % (q.module, t) in us and os.path.isdir(os.path.join(OUT, q.name)) else ():
                    if owner(f, [c for c, _ in q.cases]) in [c for c, _ in cs]:
                        os.unlink(os.path.join(OUT, q.name, f))
        return chunk(part)
    for q, us in part:
        to = os.path.join(OUT, q.name)
        os.makedirs(to, exist_ok=True)
        mine = [t for t in all if t[0] and (t[0][-1] == q.module or t[0][0].split(".")[0].startswith(q.module + "_"))]
        ran = {"Asks/%s/%s" % (q.module, t[1].rstrip("()")): t[3] for t in mine}
        for u in us:
            if u in ran:
                DURATIONS[u] = ran[u]
        text = ""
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
        for name, what in (("tests.txt", told(mine) or "no test of it ran\n"), ("log.txt", plain(NOISE.sub("", text) or "\n".join(said.splitlines()[-80:]), q)), ("crash.txt", plain(crashes(began, q.module), q))):
            if what:
                with open(os.path.join(to, name), "a", encoding="utf-8") as f:  # after what the parts before this one had
                    f.write(what)
        at = os.path.join(q.folder, ".answered")
        write(at, json.dumps((json.loads(read(at)) if os.path.exists(at) else []) + list(us)))
        for c in [c for w, c in wrong if w is q]:
            with open(os.path.join(to, "asked.cases"), "a", encoding="utf-8") as f:
                f.write("%s: the phone was %s, against what it asked for\n" % (c, "light" if DARK else "dark"))
        nothing = finish(q, to, more=bool(units(q)))
        if units(q):
            write(os.path.join(OUT, q.name + ".part"), "")
        else:
            if nothing:
                write(os.path.join(to, "failed.txt"), "no answer, or not all of it, came of: %s\ncases.txt, tests.txt, log.txt and crash.txt may say why\n" % ", ".join(nothing))
            whole(q)
    say("%d launches of %d questions in %d s, exit code %d: %s" % (sum(len(us) for _, us in part), len(part), time.time() - began, code, ", ".join(q.name for q in questions)))
    return True


def project(q):
    """A whole project, with its own tests."""
    opening.join()
    began, to, bundle = time.time(), os.path.join(OUT, q.name), os.path.join(BUILD, "project.xcresult")
    os.makedirs(to, exist_ok=True)
    shutil.rmtree(bundle, ignore_errors=True)
    only = ["-only-testing:" + x.strip() for x in q.settings.get("only", "").split(",") if x.strip()]
    args = xcodebuild("test", "-project", os.path.join(q.project, q.settings["project"]), "-scheme", q.settings["scheme"], "-destination", "id=" + UDID, "-resultBundlePath", bundle,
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
    write(os.path.join(to, "log.txt"), plain(said, q))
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
    together(("ui", UDID, "appearance", "light"), ("ui", UDID, "content_size", "large"), bar(UDID))  # whatever its tests left behind
    say("%s: %d tests in %d s, exit code %d" % (q.name, len(all), time.time() - began, code))
    return True


def expected(q):
    if q.project:
        return DURATIONS.get(q.name) or q.seconds()
    return sum(sec for _, sec in units(q))


def late(q):
    """How many rounds it has waited for its turn."""
    at = os.path.join(q.folder, ".late")
    return int(read(at) or 1) if os.path.exists(at) else 0


def turn(q):
    """Whoever others wait for comes first, as order.txt says; then who has waited longest, and of those the shortest."""
    at = os.path.join(os.path.dirname(os.path.abspath(__file__)), "order.txt")
    order = read(at).split() if os.path.exists(at) else []
    return next((i for i, o in enumerate(order) if fnmatch.fnmatch(q.name, o)), len(order)), -late(q), expected(q)


def take():
    """What is complete and waits. From here on it's ours: what comes under the same name is another question."""
    got = []
    for name in sorted(os.listdir(INCOMING), key=lambda n: os.path.getmtime(os.path.join(INCOMING, n))):
        if name.startswith("."):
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


def choose(questions, seconds, first):
    """What is run in the time that is left: in the first half of it what costs little, whoever asks; then what costs more, in turn, and of
    something long as much as there's time for; then again what costs little."""
    plan, left = [], seconds

    def add(q, us):
        nonlocal left
        plan.append((q, us))
        left -= sum(sec for _, sec in us)
    cheap = [q for q in questions if expected(q) <= 45]
    for q in cheap:
        if left - expected(q) > seconds / 2:
            add(q, units(q))
    for q in questions + cheap:
        if q in [x for x, _ in plan]:
            continue
        us = units(q)
        if sum(sec for _, sec in us) <= left:
            add(q, us)
        elif expected(q) > 100 and left > 60 or first and not plan:
            some, sum_ = [], 0
            for u in us:
                if not some or sum_ + u[1] <= left:
                    some.append(u)
                    sum_ += u[1]
            add(q, some)
    return plan


def work(questions):
    """Answers what there's time for, and gives the rest."""
    rest, first, falls = [], True, 0
    # Whole projects that have waited for long get up to half of the round, but after what costs little: many wait for that.
    urgent, theirs = [], 0
    for q in sorted([q for q in questions if q.project and late(q)], key=turn):
        if not urgent or theirs + expected(q) <= SOFT / 2:
            urgent.append(q)
            theirs += expected(q)
    soft = SOFT - min(theirs, SOFT / 2)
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
        opening.join()
        while good and falls < 3 and (first or passed() + 30 + min(sec for q in good for _, sec in units(q)) < soft + 60):
            plan = choose(sorted(good, key=turn), soft + 30 - passed(), first)
            if not plan:
                break
            for (q, _), (code, said) in zip(list(plan), together(*[("install", UDID, os.path.join(PRODUCTS, q.module + ".app")) for q, _ in plan])):
                if code:
                    fail(q, "it can't be installed: " + said)
                    whole(q)
                    plan = [x for x in plan if x[0] is not q]
            good = [q for q in good if q not in [x for x, _ in plan]]
            if not plan:
                continue
            say("installed %d, %d have to wait" % (len(plan), len(good)))
            installed = [q for q, _ in plan]
            for dark in False, True:
                left = [(q, mine) for q, us in plan for mine in [[u for u in us if (u[0] in nights(q)) == dark]] if mine]
                while left:
                    part, sum_ = [], 0
                    while left and (not part or sum_ + sum(sec for _, sec in left[0][1]) < 300):
                        part.append((left[0][0], [u for u, _ in left[0][1]]))
                        sum_ += sum(sec for _, sec in left.pop(0)[1])
                    if not first and passed() + sum_ > soft + 180 or falls > 2:
                        break
                    phone(dark)
                    falls += not chunk(part)
                    first = False
            good += [q for q in installed if units(q)]
            together(*[("uninstall", UDID, q.bundle) for q in installed])
        rest += good
    phone(False)
    for q in urgent + [q for q in questions if q.project and q not in urgent]:
        if not first and passed() + expected(q) > (HARD - 90 if q in urgent else SOFT + 60):
            rest.append(q)
        else:
            if not project(q):
                rest.append(q)
            first = False
    return rest


if __name__ == "__main__":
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
    UDID, fresh = device()
    opening = threading.Thread(target=boot, args=(UDID, fresh), daemon=True)
    opening.start()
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
            subprocess.Popen(["/usr/bin/xcrun", "simctl", "shutdown", UDID], stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        say("the slot is free")
