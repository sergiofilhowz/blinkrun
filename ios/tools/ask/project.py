"""Reads questions and makes an Xcode project of them: of many, each in modules of its own, for Apple's tools, or of a single one for
ours. It runs on both machines, so it keeps to Python 3.9."""
import json, os, re, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
KEYS = {"cases", "settle", "limit", "dark", "turn", "locale", "text", "args", "swift", "isolation", "project", "scheme", "only", "optimized", "scenes", "apart", "together", "quiet", "phone", "ios", "keyboard", "keyboards"}
SIZES = {"XS": "XS", "S": "S", "M": "M", "L": "L", "XL": "XL", "XXL": "XXL", "XXXL": "XXXL", "AX1": "AccessibilityM", "AX2": "AccessibilityL",
         "AX3": "AccessibilityXL", "AX4": "AccessibilityXXL", "AX5": "AccessibilityXXXL"}
NOT_SOURCES = {"Ask.swift", "Tests.swift", "UITests.swift", "Resources", "Packages", "Project", "Info.plist", "settings.txt", "ready", "help.txt",
               "answer", "ours", "diff"}
MOST = 12  # cases in one launch


class Wrong(Exception):
    """The question isn't one yet; says why."""


def read(path):
    with open(path, encoding="utf-8") as f:
        return f.read()


def write(path, text):
    """Only when it's another: what is the same needn't be built again."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if not os.path.exists(path) or read(path) != text:
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)


def limit(s):
    """Seconds for a case. What takes longer stands in everybody's way."""
    return min(300.0, float(s.get("limit", 60)))


def finish(q, out, more=False):
    """Takes away what only was there to get along with each other, but for how each case went if there's `more` to come. Gives the cases that have no answer, and writes down how each went."""
    went = {}
    notes = os.path.join(out, "asked.cases")
    if os.path.exists(notes) or q.launches() and not more and not os.path.exists(os.path.join(out, "cases.txt")):  # it may come here twice
        for l in read(notes).splitlines() if os.path.exists(notes) else ():
            went[l.split(":")[0]] = l
        seen = {}
        for f in os.listdir(out):
            if f.endswith(".png") and q.has["Ask"]:
                seen.setdefault(owner(f, [c for c, _ in q.cases]), []).append(open(os.path.join(out, f), "rb").read())
        for c, all in seen.items():  # a touch that reached nobody, more often than not
            if len(all) > 2 and len(set(all)) == 1 and c in went:
                went[c] += "; all its %d pictures are the same" % len(all)
        begun = {owner(f, [c for c, _ in q.cases]) for f in os.listdir(out) if not f.startswith("asked.") and f.endswith((".txt", ".png"))}
        write(os.path.join(out, "cases.txt"), "\n".join(went.get(c, c + (": not over when its time was up; what it had until then is here" if c in begun else ": nothing came of it")) for c, _ in q.cases) + "\n")
    for f in os.listdir(out):
        if f.startswith("asked.") and not (more and f == "asked.cases") or f.endswith((".done", ".over", ".shown")):
            os.unlink(os.path.join(out, f))
    return [c for c, _ in q.cases if ": answered" not in went.get(c, "")]


def owner(f, cases):
    """Whose file this is: a-b.png may be that of a or of a-b."""
    return max((c for c in cases if re.match(re.escape(c) + r"[.-]", f)), key=len, default=None)


def join(old, new, again):
    """The answers to the cases that were asked again, in `new`, get the rest from the `old` answer."""
    notes = lambda d: dict((l.split(":")[0], l) for l in read(os.path.join(d, "cases.txt")).splitlines()) if os.path.exists(os.path.join(d, "cases.txt")) else {}
    had, got = notes(old), {c: l for c, l in notes(new).items() if c in again}
    all = list(had) + [c for c in got if c not in had]
    for f in sorted(os.listdir(old)):
        to, at = os.path.join(new, f), os.path.join(old, f)
        whose = owner(f, all + again)
        if f in ("tests.txt", "log.txt", "crash.txt") and os.path.exists(to):
            write(to, read(at) + "\n--- asked again: %s\n\n" % ", ".join(again) + read(to))
        elif whose not in again and (f != "cases.txt" or not got) and f != "failed.txt" and not os.path.exists(to):
            shutil.move(at, to)
    if all and not (os.path.exists(os.path.join(new, "failed.txt")) and not got):  # it didn't even compile
        now = dict(had, **got)
        write(os.path.join(new, "cases.txt"), "\n".join(now[c] for c in all) + "\n")
        missing = [c for c in all if ": answered" not in now[c]]
        if missing:
            write(os.path.join(new, "failed.txt"), "no answer, or not all of it, came of: %s\ncases.txt, tests.txt, log.txt and crash.txt may say why\n" % ", ".join(missing))
        elif os.path.exists(os.path.join(new, "failed.txt")):
            os.unlink(os.path.join(new, "failed.txt"))


def allowed(cases):
    """Seconds for a launch, if all goes as badly as it may."""
    return sum(limit(s) for _, s in cases) + 30 * len(cases) + 30


def split(s):
    """At the commas that aren't in brackets."""
    parts, depth = [""], 0
    for c in s:
        depth += (c == "(") - (c == ")")
        if c == "," and depth == 0:
            parts.append("")
        else:
            parts[-1] += c
    return [p.strip() for p in parts if p.strip()]


STATE = re.compile(r"""\b(?:static|class)\s+(?:private\(set\)\s+)?var\s+\w+(?:\s*:\s*[^={;\n]+)?\s*=          # what a type keeps
    | ^(?:(?:@\w+(?:\([^)]*\))?|private|fileprivate|nonisolated(?:\(unsafe\))?|public|weak)\s+)*var\s+\w+(?:\s*:\s*[^={;\n]+)?\s*(?:=|$)   # what the file keeps
    | \bstatic\s+let\s+\w+(?:\s*:\s*\w+)?\s*=\s*[A-Z]\w*\(\)                                   # an object that all share
    | \bstatic\s+let\b[^\n{]*\bAsk\.name\b | ^(?:\w+\s+)*let\b[^\n]*\bAsk\.name\b                # which case it is, for good
    | \b(?:fatalError|exit|abort|preconditionFailure)\(""", re.M | re.X)


class Question:
    def __init__(self, folder, asked=False):
        self.folder, self.name = folder, os.path.basename(os.path.normpath(folder))
        if not re.fullmatch(r"[A-Za-z][A-Za-z0-9-]*", self.name):
            raise Wrong("a question's name has letters, digits and hyphens only, and begins with a letter: " + self.name)
        self.module = "Q_" + self.name.replace("-", "_")
        self.bundle = "dev.blinkrun.ask." + self.name
        self.about, self.settings = "", {}
        self.project = os.path.join(folder, "Project")
        main = os.path.join(folder, "Question.swift")
        if os.path.isdir(self.project):
            if os.path.exists(os.path.join(folder, "settings.txt")):
                self.take(read(os.path.join(folder, "settings.txt")).splitlines())
            if "project" not in self.settings or "scheme" not in self.settings:
                raise Wrong("settings.txt has to say project: and scheme:")
            self.kind, self.cases, self.answers, self.shows = "project", [], False, False
            return
        self.project = None
        if not os.path.exists(main):
            raise Wrong("there is no Question.swift")
        head = []
        for line in read(main).splitlines():
            if not line.startswith("//"):
                break
            head.append(line.lstrip("/").strip())
        self.take(head)
        self.sources = sorted(f for f in os.listdir(folder) if f not in NOT_SOURCES and not f.startswith(".") and not f.endswith((".txt", ".md", ".orig", "~")))
        for f in self.sources:
            if os.path.isdir(os.path.join(folder, f)) or not f.endswith((".swift", ".m", ".mm", ".h", ".c", ".cpp", ".metal")):
                raise Wrong(f + ": sources lie beside Question.swift, all else belongs into Resources/ or Packages/")
        code = "\n".join(re.sub(r"(?m)^\s*//.*$", "", read(os.path.join(folder, f))) for f in self.sources if f.endswith(".swift"))
        self.answers = bool(re.search(r"(?m)^\s*(?:@\w+\s+)*func\s+question\s*\(", code))
        if re.search(r"(?m)^\s*@(main|UIApplicationMain)\b", code):
            self.kind, self.answers = "app", False
        elif re.search(r"\bstruct\s+Question\s*:[^{]*\bView\b", code):
            self.kind = "view"
        elif re.search(r"\bclass\s+Question\s*:\s*UI\w*Controller\b|\bclass\s+Question\s*:", code):
            self.kind = "controller"
        elif self.answers:
            self.kind = "func"
        else:
            raise Wrong("Question.swift has neither struct Question: View, class Question: UIViewController, func question() nor @main")
        # A method of the controller is asked of the one that is on the screen.
        self.method = self.kind == "controller" and self.answers and not re.search(r"(?m)^(?:@\w+\s+)*(?:\w+\s+)?func\s+question\s*\(", code)
        self.shows = self.kind != "func"
        self.has = {k: os.path.exists(os.path.join(folder, k + ".swift")) for k in ("Ask", "Tests", "UITests")}
        if self.has["Ask"] and not re.search(r"\bfunc\s+ask\s*\(", read(os.path.join(folder, "Ask.swift"))):
            raise Wrong("Ask.swift has no func ask(_ app: XCUIApplication, _ answer: Answer) throws")
        self.cases = []
        for one in split(self.settings.get("cases", "")) or ["answer"]:
            m = re.fullmatch(r"([A-Za-z0-9_-]+)\s*(?:\((.*)\))?", one)
            if not m:
                raise Wrong("a case's name has letters, digits, - and _ only: " + one)
            own = dict(self.settings)
            for s in split(m.group(2) or ""):
                k, _, v = s.partition("=")
                own[k.strip()] = v.strip() or "yes"
            self.cases.append((m.group(1), own))
        if len({n.lower() for n, _ in self.cases}) < len(self.cases):
            raise Wrong("two cases have the same name")
        # With only.txt some cases are asked again, and the answer that is there gets theirs.
        at = os.path.join(folder, "only.txt")
        self.only = re.findall(r"[\w-]+", read(at)) if os.path.exists(at) else []
        strange = [c for c in self.only if c not in [n for n, _ in self.cases]]
        if strange:
            raise Wrong("only.txt names what is no case: " + ", ".join(strange))
        if asked and self.only:
            self.cases = [(n, s) for n, s in self.cases if n in self.only]
            self.has["Tests"] = self.has["UITests"] = False
        for _, s in self.cases:
            self.arguments(s), float(s.get("settle", 1.5)), float(s.get("limit", 60))
        # Cases share a launch if nothing of one can be left over for the next, or if their author says that nothing is.
        self.together = len(self.cases) > 1 and self.kind != "app" and "apart" not in self.settings and (
            "together" in self.settings or not self.has["Ask"] and not STATE.search(code))
        # What measures time or looks at something that moves has the machine to itself.
        self.quiet = self.settings.get("quiet", "no") != "no"  # only if it says so: beside another phone's work frames, timers, animations and pictures come as they do alone (ios-ask-clock-*, ios-ask-film-*)
        self.packages = []
        at = os.path.join(folder, "Packages")
        for p in sorted(os.listdir(at)) if os.path.isdir(at) else []:
            if not os.path.exists(os.path.join(at, p, "Package.swift")):
                raise Wrong("Packages/%s has no Package.swift" % p)
            text = read(os.path.join(at, p, "Package.swift"))
            self.packages.append((p, re.findall(r"\.library\(\s*name:\s*\"([^\"]+)\"", text), re.findall(r"\.\w*[tT]arget\(\s*name:\s*\"([^\"]+)\"", text)))

    def take(self, lines):
        for line in lines:
            m = re.match(r"([a-z]+)(?::\s*(.*))?$", line)
            if m and m.group(1) in KEYS:
                v = re.split(r"\s{3,}", m.group(2) or "yes")[0].strip()
                if v not in ("no", "") or v and m.group(1) == "quiet":  # which is found out if nobody says so
                    self.settings[m.group(1)] = v
            elif line and not self.about:
                self.about = line.lstrip("# ")

    def arguments(self, s):
        all = []
        place = s.get("locale", "en_US")
        all += ["-AppleLanguages", "(%s)" % place.replace("_", "-"), "-AppleLocale", place]
        if "text" in s:
            if s["text"] not in SIZES:
                raise Wrong("text: is one of " + " ".join(SIZES))
            all += ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategory" + SIZES[s["text"]]]
        return all + s.get("args", "").split()

    def launches(self):
        """How often the app is opened, and with which cases: those that ask for the same phone can share one. Each is a test: its name, the cases, seconds."""
        all = []
        for c, s in self.cases:
            phone = (self.arguments(s), "dark" in s, s.get("turn", ""))
            one = next((x for x in all if x[0] == phone and len(x[1]) < MOST), None) if self.together else None
            if one:
                one[1].append((c, s))
            else:
                all.append((phone, [(c, s)]))
        each = 2.2 if self.shows else 1.0
        return [("test_" + cs[0][0].replace("-", "_") + ("_and_%d" % (len(cs) - 1) if len(cs) > 1 else ""), cs, 4 + sum(each + float(s.get("settle", 0)) + self.has["Ask"] * 2 for _, s in cs)) for _, cs in all]

    def names(self):
        """What can't be there twice in one project."""
        return {n.lower() for p, products, targets in self.packages for n in [p] + products + targets} if not self.project else set()

    def seconds(self):
        """How long it will take at Apple's, more or less."""
        if self.project:
            return min(float(self.settings.get("limit", 300)), 300 if "UITests" in self.settings.get("only", "UITests" if self.settings.get("limit") is None else "") else 120)
        return 2 + sum(t for _, _, t in self.launches()) + 15 * self.has["Tests"] + 25 * self.has["UITests"]


def swift(s):
    return json.dumps(s, ensure_ascii=False).replace("\\/", "/")


def asking(q, cases):
    _, s = cases[0]
    each = ", ".join("Asking.Case(name: %s%s, limit: %s)" % (swift(c), ", settle: %s" % float(o["settle"]) if "settle" in o else "", limit(o)) for c, o in cases)
    parts = ["question: " + swift(q.name), "bundle: " + swift(q.bundle), "cases: [%s]" % each, "arguments: [%s]" % ", ".join(map(swift, q.arguments(s)))]
    if "dark" in s:
        parts.append("dark: true")
    if "turn" in s:
        parts.append("turn: " + swift(s["turn"]))
    if q.answers:
        parts.append("answers: true")
    if not q.shows:
        parts.append("shows: false")
    return "Asking(%s)" % ", ".join(parts)


VIEW = """import SwiftUI

@main struct AskedApp: App {
    init() {%s}
    var body: some Scene { WindowGroup { Question() } }
}
"""
VIEWS = """import SwiftUI

/// Which case is on the screen: each has a Question of its own, that knows nothing of the one before.
final class AskedTurn: ObservableObject {
    static let now = AskedTurn()
    @Published var turn: Int? = 0
}
struct AskedCase: View {
    @ObservedObject var now = AskedTurn.now
    var body: some View { if let n = now.turn { Question().id(n) } }
}
@main struct AskedApp: App {
    init() {%s}
    var body: some Scene { WindowGroup { AskedCase() } }
}
"""
CONTROLLER = """import UIKit

@main final class AskedApp: UIResponder, UIApplicationDelegate {
    /// A window for each case, which is gone when the next one comes.
    static var window: UIWindow?
    static weak var scene: UIWindowScene?
    static func open() {
        let w = UIWindow(windowScene: scene!)
        #if BLINKRUN_IOS
        Ask.own = w
        #endif
        w.rootViewController = ROOT
        window = w
        w.makeKeyAndVisible()
    }
    static func close() {
        window?.isHidden = true
        window?.rootViewController = nil
        window = nil
    }
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        %s
        return true
    }
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: nil, sessionRole: session.role)
        c.delegateClass = AskedScene.self
        return c
    }
}
final class AskedScene: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow? { get { AskedApp.window } set {} }
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        AskedApp.scene = scene as? UIWindowScene
        AskedApp.open()
    }
}
"""


def main(q):
    """The app around a question."""
    if q.kind == "view":
        text, turn = (VIEWS, "AskedTurn.now.turn = $0 ? Ask.turn : nil") if q.together else (VIEW, "_ in")
    else:
        text, turn = CONTROLLER.replace("ROOT", "Question()" if q.kind == "controller" else "UIViewController()"), "$0 ? AskedApp.open() : AskedApp.close()"
    asks = "{ Ask.tell(try await %squestion()) }" % ("(AskedApp.window!.rootViewController as! Question)." if q.method else "") if q.answers else "nil"
    return text.replace("%s", " Ask.run(waits: %s, pause: %s, next: { %s }, %s) " % ("true" if q.shows or q.has["Ask"] else "false", 1.0 if q.shows else 0.2, turn, asks))


COMMON = {"CODE_SIGNING_ALLOWED": "NO", "CURRENT_PROJECT_VERSION": "1", "MARKETING_VERSION": "1.0", "GENERATE_INFOPLIST_FILE": "YES",
          "IPHONEOS_DEPLOYMENT_TARGET": "26.0", "PRODUCT_NAME": "$(TARGET_NAME)", "SDKROOT": "iphoneos", "TARGETED_DEVICE_FAMILY": "1",
          "ONLY_ACTIVE_ARCH": "YES", "SWIFT_OPTIMIZATION_LEVEL": "-Onone", "ENABLE_TESTABILITY": "YES", "ENABLE_DEBUG_DYLIB": "NO",
          "SWIFT_ACTIVE_COMPILATION_CONDITIONS": "DEBUG", "DEBUG_INFORMATION_FORMAT": "dwarf", "ENABLE_USER_SCRIPT_SANDBOXING": "NO"}


class Project:
    """An Xcode project, written in the words that both readers know."""

    def __init__(self, root, name):
        self.root, self.name, self.objects, self.count = root, name, {}, 0
        self.targets, self.groups, self.products, self.packages, self.tests = [], [], [], [], []

    def add(self, isa, **keys):
        self.count += 1
        id = "A%023X" % self.count
        self.objects[id] = dict(isa=isa, **keys)
        return id

    def configurations(self, settings):
        one = self.add("XCBuildConfiguration", buildSettings=settings, name="Debug")
        return self.add("XCConfigurationList", buildConfigurations=[one], defaultConfigurationIsVisible="0", defaultConfigurationName="Debug")

    def target(self, name, kind, folder, settings, libraries=(), products=(), needs=()):
        types = {"app": ("com.apple.product-type.application", "wrapper.application", name + ".app"),
                 "unit": ("com.apple.product-type.bundle.unit-test", "wrapper.cfbundle", name + ".xctest"),
                 "ui": ("com.apple.product-type.bundle.ui-testing", "wrapper.cfbundle", name + ".xctest"),
                 "library": ("com.apple.product-type.library.static", "archive.ar", "lib%s.a" % name)}[kind]
        group = self.add("PBXFileSystemSynchronizedRootGroup", path=folder, sourceTree="<group>")
        product = self.add("PBXFileReference", explicitFileType=types[1], includeInIndex="0", path=types[2], sourceTree="BUILT_PRODUCTS_DIR")
        self.groups.append(group)
        self.products.append(product)
        linked = [self.add("PBXBuildFile", fileRef=self.objects[l]["productReference"]) for l in libraries]
        made = []
        for p in products:
            d = self.add("XCSwiftPackageProductDependency", productName=p)
            made.append(d)
            linked.append(self.add("PBXBuildFile", productRef=d))
        phases = [self.add("PBXSourcesBuildPhase", buildActionMask="2147483647", files=[], runOnlyForDeploymentPostprocessing="0"),
                  self.add("PBXFrameworksBuildPhase", buildActionMask="2147483647", files=linked, runOnlyForDeploymentPostprocessing="0")]
        if kind != "library":
            phases.append(self.add("PBXResourcesBuildPhase", buildActionMask="2147483647", files=[], runOnlyForDeploymentPostprocessing="0"))
        depends = []
        for other in list(libraries) + list(needs):
            proxy = self.add("PBXContainerItemProxy", containerPortal="PROJECT", proxyType="1", remoteGlobalIDString=other, remoteInfo=self.objects[other]["name"])
            depends.append(self.add("PBXTargetDependency", target=other, targetProxy=proxy))
        id = self.add("PBXNativeTarget", buildConfigurationList=self.configurations(settings), buildPhases=phases, buildRules=[], dependencies=depends,
                      fileSystemSynchronizedGroups=[group], name=name, packageProductDependencies=made, productName=name, productReference=product,
                      productType=types[0])
        self.targets.append(id)
        if kind in ("unit", "ui"):
            self.tests.append(id)
        return id

    def save(self):
        products = self.add("PBXGroup", children=self.products, name="Products", sourceTree="<group>")
        main = self.add("PBXGroup", children=self.groups + [products], sourceTree="<group>")
        references = [self.add("XCLocalSwiftPackageReference", relativePath=p) for p in self.packages]
        tested = {t: {"TestTargetID": self.objects[self.objects[t]["dependencies"][-1]]["target"]} for t in self.tests if self.objects[t].get("dependencies")
                  and self.objects[self.objects[self.objects[t]["dependencies"][-1]]["target"]]["productType"].endswith("application")}
        root = self.add("PBXProject", attributes={"BuildIndependentTargetsInParallel": "1", "LastUpgradeCheck": "2700", "TargetAttributes": tested},
                        buildConfigurationList=self.configurations(COMMON), developmentRegion="en", hasScannedForEncodings="0", knownRegions=["en", "Base"],
                        mainGroup=main, minimizedProjectReferenceProxies="1", packageReferences=references, preferredProjectObjectVersion="77",
                        productRefGroup=products, projectDirPath="", projectRoot="", targets=self.targets)

        def text(v, pad):
            if isinstance(v, dict):
                return "{\n" + "".join("%s\t%s = %s;\n" % (pad, text(k, ""), text(w, pad + "\t")) for k, w in v.items()) + pad + "}"
            if isinstance(v, (list, tuple)):
                return "(" + "".join("\n%s\t%s," % (pad, text(w, pad + "\t")) for w in v) + "\n" + pad + ")"
            v = root if v == "PROJECT" else str(v)
            return v if re.fullmatch(r"[A-Za-z0-9_./]+", v) else '"%s"' % v.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")

        all = {"archiveVersion": "1", "classes": {}, "objectVersion": "77", "objects": self.objects, "rootObject": root}
        at = os.path.join(self.root, self.name + ".xcodeproj")
        write(os.path.join(at, "project.pbxproj"), "// !$*UTF8*$!\n" + text(all, "") + "\n")

        def reference(t):
            o = self.objects[t]
            return '<BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="%s" BuildableName="%s" BlueprintName="%s" ReferencedContainer="container:%s.xcodeproj"/>' % (
                t, self.objects[o["productReference"]]["path"], o["name"], self.name)
        write(os.path.join(at, "xcshareddata/xcschemes/%s.xcscheme" % self.name), """<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="2700" version="1.7">
<BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES"><BuildActionEntries>%s</BuildActionEntries></BuildAction>
<TestAction buildConfiguration="Debug" selectedDebuggerIdentifier="" selectedLauncherIdentifier="Xcode.IDEFoundation.Launcher.PosixSpawn" shouldUseLaunchSchemeArgsEnv="NO" systemAttachmentLifetime="keepNever"><Testables>%s</Testables></TestAction>
</Scheme>
""" % ("".join('<BuildActionEntry buildForTesting="YES" buildForRunning="YES" buildForProfiling="NO" buildForArchiving="NO" buildForAnalyzing="NO">%s</BuildActionEntry>' % reference(t) for t in self.targets),
            "".join('<TestableReference skipped="NO" parallelizable="NO">%s</TestableReference>' % reference(t) for t in self.tests)))


def generate(questions, root, alone=False):
    """Makes the project of `questions` in `root`. `alone`: for our own command, which takes one question with one app and one bundle of each kind."""
    was = {os.path.join(d, f) for d, _, fs in os.walk(root) for f in fs} if os.path.isdir(root) else set()
    now = set()

    def put(to, text):
        now.add(os.path.join(root, to))
        write(os.path.join(root, to), text)

    def copy(a, to):
        for d, _, fs in os.walk(a) if os.path.isdir(a) else [(os.path.dirname(a), [], [os.path.basename(a)])]:
            for f in fs:
                if f == ".DS_Store" or ".build" in d.split(os.sep):
                    continue
                b = os.path.join(root, to, os.path.relpath(os.path.join(d, f), a)) if os.path.isdir(a) else os.path.join(root, to)
                now.add(b)
                os.makedirs(os.path.dirname(b), exist_ok=True)
                x = os.path.join(d, f)
                if not (os.path.exists(b) and open(x, "rb").read() == open(b, "rb").read()):
                    shutil.copyfile(x, b)

    here = read(os.path.join(HERE, "swift/Ask.swift"))
    there = read(os.path.join(HERE, "swift/Asking.swift"))
    p = Project(root, "Ask")
    libraries, one = [], questions[0]
    for q in questions:
        put("Asks/Asking.swift", there)
        put("Asks/asked_try.m", read(os.path.join(HERE, "swift/try.m")))
        m = q.module
        named = "nonisolated let askedQuestion = %s\n" % swift(q.name)
        for f in q.sources:
            copy(os.path.join(q.folder, f), "%s/App/%s" % (m, f))
        if os.path.isdir(os.path.join(q.folder, "Resources")):
            copy(os.path.join(q.folder, "Resources"), "%s/App/Resources" % m)
        put(m + "/App/AskedQuestion.swift", named + here)
        if not alone:
            put(m + "/App/asked_log.c", '#define ASKED "%s"\n' % q.name + read(os.path.join(HERE, "swift/log.c")))
        if q.kind != "app":
            put(m + "/App/AskedApp.swift", main(q))
        language = {"SWIFT_VERSION": q.settings.get("swift", "5") + ".0"}
        if q.settings.get("isolation") != "none":
            language["SWIFT_DEFAULT_ACTOR_ISOLATION"] = "MainActor"
        if "optimized" in q.settings or any(float(s.get("limit", 60)) >= 300 for _, s in q.cases):
            language["SWIFT_OPTIMIZATION_LEVEL"] = "-O"
        newer = dict(language, IPHONEOS_DEPLOYMENT_TARGET=q.settings["ios"]) if "ios" in q.settings else language  # not for Ask.swift, which goes into a bundle with all others
        sets = dict(newer, PRODUCT_BUNDLE_IDENTIFIER=q.bundle, INFOPLIST_KEY_UIApplicationSceneManifest_Generation="YES", INFOPLIST_KEY_UILaunchScreen_Generation="YES",
                    INFOPLIST_KEY_UISupportedInterfaceOrientations="UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight")
        if os.path.exists(os.path.join(q.folder, "Info.plist")):
            copy(os.path.join(q.folder, "Info.plist"), m + "/Info.plist")
            sets["INFOPLIST_FILE"] = m + "/Info.plist"
            own = open(os.path.join(q.folder, "Info.plist"), "rb").read()
            if b"UIApplicationSceneManifest" in own or b"UIMainStoryboardFile" in own:
                del sets["INFOPLIST_KEY_UIApplicationSceneManifest_Generation"]
        if q.settings.get("scenes") == "none":
            sets.pop("INFOPLIST_KEY_UIApplicationSceneManifest_Generation", None)
        if "Bridging.h" in q.sources:
            sets["SWIFT_OBJC_BRIDGING_HEADER"] = m + "/App/Bridging.h"
        products = []
        for name, libs, _ in q.packages:
            copy(os.path.join(q.folder, "Packages", name), "%s/Packages/%s" % (m, name))
            p.packages.append("%s/Packages/%s" % (m, name))
            products += libs
        app = p.target(m, "app", m + "/App", sets, products=products)
        if q.has["Tests"]:
            copy(os.path.join(q.folder, "Tests.swift"), m + "/Tests/Tests.swift")
            put(m + "/Tests/AskedQuestion.swift", named + here)
            p.target(m + "_Tests", "unit", m + "/Tests", dict(newer, PRODUCT_BUNDLE_IDENTIFIER=q.bundle + ".tests", BUNDLE_LOADER="$(TEST_HOST)",
                     TEST_HOST="$(BUILT_PRODUCTS_DIR)/%s.app/%s" % (m, m)), needs=[app])
        if q.has["UITests"]:
            copy(os.path.join(q.folder, "UITests.swift"), m + "/UITests/UITests.swift")
            put(m + "/UITests/Asking.swift", there)
            put(m + "/UITests/asked_try.m", read(os.path.join(HERE, "swift/try.m")))
            p.target(m + "_UITests", "ui", m + "/UITests", dict(newer, PRODUCT_BUNDLE_IDENTIFIER=q.bundle + ".uitests", TEST_TARGET_NAME=m), needs=[app])
        entry = ""
        if q.has["Ask"]:
            if alone:
                copy(os.path.join(q.folder, "Ask.swift"), "Asks/Ask.swift")
            else:
                copy(os.path.join(q.folder, "Ask.swift"), m + "/Ask/Ask.swift")
                put(m + "/Ask/Asking.swift", there)
                put(m + "/Ask/asked_try.m", read(os.path.join(HERE, "swift/try.m")))
                body = "".join("        case %s: try %s.run(test, ask)\n" % (swift(t), asking(q, cs)) for t, cs, _ in q.launches())
                put(m + "/Ask/Entry.swift", "import XCTest\n\n@MainActor public func entry_%s(_ test: XCTestCase, _ name: String) throws {\n    switch name {\n%s        default: break\n    }\n}\n" % (m, body.replace("        case", "    case")))
                libraries.append(p.target(m + "_Ask", "library", m + "/Ask", dict(language, ENABLE_TESTING_SEARCH_PATHS="YES", PRODUCT_BUNDLE_IDENTIFIER=q.bundle + ".ask", SKIP_INSTALL="YES")))
                entry = "import %s_Ask\n" % m
        body = ""
        for t, cs, _ in q.launches():
            call = "try entry_%s(self, %s)" % (m, swift(t)) if entry else "try %s.run(self, %s)" % (asking(q, cs), "ask" if q.has["Ask"] else "nil")
            body += "    func %s() throws { executionTimeAllowance = %s; %s }\n" % (t, allowed(cs), call)
        put("Asks/%s.swift" % m, "import XCTest\n%s\n@MainActor final class %s: XCTestCase {\n%s}\n" % (entry, m, body))
    sets = {"PRODUCT_BUNDLE_IDENTIFIER": "dev.blinkrun.ask", "SWIFT_VERSION": "5.0", "SWIFT_DEFAULT_ACTOR_ISOLATION": "MainActor"}
    if alone:
        if one.has["Ask"]:
            sets["SWIFT_VERSION"] = one.settings.get("swift", "5") + ".0"
        sets["TEST_TARGET_NAME"] = one.module
    p.target("Asks", "ui", "Asks", sets, libraries=libraries, needs=[app] if alone else [])
    p.save()
    now |= {os.path.join(root, "Ask.xcodeproj", f) for f in ("project.pbxproj", "xcshareddata/xcschemes/Ask.xcscheme")}
    for f in was - now:
        if ".xcodeproj" not in f:
            os.unlink(f)
    for d, ds, fs in os.walk(root, topdown=False):
        if not os.listdir(d):
            os.rmdir(d)
