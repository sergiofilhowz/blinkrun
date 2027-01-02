# Asking Apple's simulator

`Q=/home/sergio/.local/share/iii/claude-accounts/account-5/jobs/cda5d477/tmp/perguntas`. One question is one folder there, and
its answer comes back into it. All questions that are ready go into the next round together (Xcode 27.3, iPhone 17, portrait, light, en_US,
the clock at 9:41). A round starts when the Mac mini has a slot, half an hour or so; until then whatever gets ready still goes along.

    $Q/ask new ios-uikit-tables          # makes the folder from a template: also --uikit, --func, --app, --ask, --tests, --uitests
    … write Question.swift …
    $Q/ask check ios-uikit-tables        # in your worktree: whether it's complete, and the types of every line, Ask.swift's too, by your own build; takes no time.
                                         # What it names is a mistake of yours or something that we don't have yet; neither stops the question
    $Q/ask try ios-uikit-tables          # in your worktree: the same question with your own build, into ours/
    touch $Q/ios-uikit-tables/ready      # complete: it goes along with the next round
    $Q/ask compare ios-uikit-tables      # ours/ against answer/: lines, trees, pixels
    $Q/ask list                          # all questions, what they ask and how far they are. Look here before you ask

Name the folder `<branch>-<name>`, with letters, digits and hyphens. Every question is an app and a module of its own, so its types can be
called whatever you like. **Put cases that belong together into one question**: a case costs some
2 to 7 seconds, a wait costs half an hour.

## What is in the folder

| File | |
|---|---|
| `Question.swift` | what is asked, in one of the four shapes below. More `.swift`, `.m`, `.h`, `.c` files may be beside it (`Bridging.h` is the bridging header) |
| `Ask.swift` | optional: `func ask(_ app: XCUIApplication, _ answer: Answer) throws`, which acts on the app from outside |
| `Tests.swift` | optional: `XCTestCase`s (or `@Test`s) that run inside the question's app |
| `UITests.swift` | optional: whole `XCTestCase`s that open the app themselves, for questions about XCUITest itself |
| `Resources/` | optional: asset catalogs, storyboards, xibs, strings, pictures, data models, fonts. They are in `Bundle.main` |
| `Packages/<Name>/` | optional: Swift packages as source; the app links all their libraries |
| `Info.plist` | optional: keys besides the ones that Xcode makes |
| `ready` | empty; you make it when the rest is complete |

`Question.swift` has one of these, and only the first two can be joined with the third:

- `struct Question: View`: it's the root of a `WindowGroup`.
- `class Question: UIViewController`: it's the root of a window, with UIKit's life cycle and no SwiftUI.
- `func question() async throws`: it runs in the app once its window is there. (As a method of your `class Question: UIViewController` it's asked of the one on the screen.) It may return a `String` or `[String]`, which
  goes into the answer. Beside a view or a controller, it runs a second after that is shown.
- `@main`: a whole app of your own.

In it:

    Ask.name                     // which case this is (see `cases`)
    Ask.say("\(frame)")          // a line of <case>.txt; it's there even if the app crashes right after
    Ask.file("x.json")           // a URL in the answer's folder, to write what you like
    Ask.window                   // the UIWindow

In `Ask.swift` the app is already open, as its case asks, and `answer` is where things go:

    func ask(_ app: XCUIApplication, _ answer: Answer) throws {
        answer.look("before")              // the screen (<case>-before.png) and the tree of its elements (.json and .tree)
        app.buttons["More"].tap()
        answer.look("after")
        answer.say("\(app.buttons.count)") // a line of <case>.ask.txt
    }

Without `Ask.swift` there is a picture and a tree of each case, once it is still; a `question()` alone has no picture.

## Settings

Lines at the top of `Question.swift` (all optional). The first line of plain comment says what you ask, for `list`.

    // How a list insets its rows
    // cases: plain, grouped, night(dark), arabic(locale=ar_EG, turn=left)
    // settle: 1.5          seconds until the picture; if not said, as soon as nothing moves any more, half a second to 1.5
    // limit: 60            seconds for each case, then it's stopped and the next goes on; never more than 300
    // dark                 for all cases, as are:
    // turn: left           left, right; the phone is held sideways before the app opens
    // locale: pt_BR
    // text: AX3            XS, S, M, L, XL, XXL, XXXL, AX1 … AX5
    // optimized            compiled with -O, for much counting; so is what has a limit of 300 or more
    // args: -Key value     arguments of the app
    // swift: 6             the language's mode, 5 if not said
    // ios: 27.0            the oldest iOS that the app is for, 26.0 if not said: for what is "only available in iOS 26.4 or newer"
    // keyboard: any        it opens the keyboard, but the answer doesn't depend on how that looks, its language or its suggestions: it isn't kept back (see below)
    // scenes: none         no UIApplicationSceneManifest; nor is one made when your Info.plist has it or a UIMainStoryboardFile
    // isolation: none      without it everything is on the main actor, as in ios/example
    // together             cases share a launch of the app, one after the other: see below
    // apart                each case opens the app anew
    // quiet                it measures time: nothing else runs beside it. So it is anyway if it has an animation or a display link; `quiet: no` if its time doesn't matter

**Cheap and dear.** What costs at Apple's is opening an app: 4 to 7 seconds. So cases share a launch where they can, up to 12 of them, each with a new
window (or, for a `View`, a new one in the same window) and nothing of the one before on the screen: then a picture costs 2 seconds and a `func question()` next
to nothing. They do so by themselves if there is no `Ask.swift`, no `@main`, no `static var` or global `var`, no shared object, no `exit` or `fatalError`, and if they ask for
the same phone (`dark`, `turn`, `locale`, `text`, `args`). If you have such a `static var` but set it back for each case, or an `Ask.swift` whose cases leave nothing behind, say
`// together`: it's four times as fast. If cases must not know of each other for another reason, say `// apart`.

One that crashes or hangs costs the others nothing either way. What an app wrote or was allowed stays from case to case, and is gone with the next round. A round
is some 15 minutes for everybody; who has waited longest comes first, and a quarter of it is for what takes no more than 15 seconds. Lines are better written as they are found (`Ask.say`) than all at the end: then a part is an
answer too. Please keep to 15 cases in a question, and mark ready what you need next.

**Two phones, and time.** Two simulators, the second a copy of the first, share the questions; a question stays on one. Pictures, trees and measures are the same on both, to the pixel.
What goes by the clock isn't: how far an animation is when it's looked at, how many pictures a second come out. So `quiet` ones run when the other phone is done.
Even then others build on that machine: a series of pictures may have a hole of a second, so take times from what the app itself writes down, and ask twice
before you build on one of them.

**Since 18:13 on 2027-01-01 the phones are not in en_US.** They are in the region en-BR, with the languages en-BR and pt-BR; a mistake of ours, to be put right. Your app is still opened with en-US and
en_US: its dates, numbers and words are right, and so were all words of UIKit and SwiftUI that we looked at ("AutoFill", "Vertical scroll bar"). But **the bar says 09:41 instead of 9:41**, and the keyboard's
suggestions are missing at times. Don't take either for Apple's rule, nor a Portuguese word of the system. An answer from such a phone begins with the line `region en-BR, pt-BR: …` in `log.txt`.
Until then these are kept back (nothing to do for you, they keep their place): what types into fields or opens the keyboard, and what shows things that the system writes: permissions, share sheets,
file and photo pickers, the paste button, mail, and web pages with fields for dates or times. (Other web pages go: they have the app's language and region, as measured
in `ios-ask-web`; only those fields follow the phone, "28 Feb 2027" and "15:30".) So is what uses `typeKey`: after it a phone shows no keyboard of its own any more.
**If only your lines count** (who has the focus, what was typed) and not how the keyboard looks, what language it has or whether suggestions or a hint lie over
it, write `// keyboard: any` at the top and touch `ready`: then it goes with the next round. The same if it only looks for a field and opens no keyboard at all.
It doesn't help with `typeKey`, nor with what shows the system's own screens.

## What comes back

`$Q/<name>/answer/`: what you wrote, pictures, trees; `cases.txt` with how each case went (and whether all its pictures are the same: then a touch may have reached nobody; at Apple's none does in the status bar); `log.txt` with what the app and its tests printed; `tests.txt` with each test, whether it
passed and why not; `crash.txt` if the app crashed; `failed.txt` if it didn't compile or didn't run, in the words of Apple's compiler. `answer/` appears
at once. Of a long question a part may come first: `list` says "partly answered", and the rest follows with the next round. To ask again, change the files and `touch ready` once more: the old answer stays until the new one replaces it. If only some cases
are wanted again, `$Q/ask again <name> <case> …`: that is cheap, and the rest of the answer stays as it is. To take a
question back, delete `ready`.

A whole project can be asked too (an app with its tests): put it into `Project/` and, into `settings.txt`, `project: X.xcodeproj`, `scheme: X` and,
if not all tests, `only: XTests/SomeTests, XTests/Other/testOne`. Back come `tests.txt` and `log.txt`.

Nothing of the owner's, no secrets, no network, no code of strangers that hasn't a free licence. Something is missing or broken here: tell
the one of `ios-ask`, by a file `$Q/<name>/help.txt`.
