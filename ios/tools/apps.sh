#!/usr/bin/env bash
# Runs other people's apps, each at the commit below, and prints the rows of the table in ios/APPS.md: what `check` finds, whether the
# first screen comes, and how many tests pass. Nothing of an app is run but by blinkrun, which keeps it without a network.
#
# The macros of an app's packages are programs that run while it is only being checked. So this works only where all that it starts is
# shut in, which it takes to be so where there is no network at all: `LONGE=… ios/tools/whole.sh apps`.
#
#   ios/tools/apps.sh [name...]      IOS=<binary>, by default the one that packages/ios builds for release;
#                                    APPS=<folder>, where the apps are fetched to; OUT=<folder>, for the pictures and what was said;
#                                    JOBS=<how many processes at once>, by default 4; LIMIT=<seconds for a step>, by default 300;
#                                    DO="check shot test", or some of them;
#                                    FETCH=1 only fetches them and their packages, and prints where each is
set -u
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
ios=${IOS:-$PWD/packages/ios/kova-out/release/ios}
from=${APPS:-$HOME/.cache/blinkrun/ios/apps}
out=${OUT:-$HOME/.cache/blinkrun/apps}
steps=${DO:-check shot test}
limit=${LIMIT:-300}
if [ -z "${FETCH:-}" ] && grep -v '|' /proc/net/dev | grep -qv '^ *lo:'; then
    echo "apps.sh: there is a network here, and other people's macros would run with it in reach. FETCH=1 only fetches; the rest is for LONGE=… ios/tools/whole.sh apps" >&2
    exit 2
fi
mkdir -p "$from" "$out"

# name | repository | commit | project | target, where there are several
apps='
food-truck | apple/sample-food-truck | 3954a769e99f3cc53297d94f2b960ceb2665b3d6 | Food Truck.xcodeproj | Food Truck
backyard-birds | apple/sample-backyard-birds | 1843d5655bf884b501e2889ad9862ec58978fdbe | Backyard Birds.xcodeproj | Backyard Birds
countries | nalexn/clean-architecture-swiftui | 9eca97b8cfff96a14084b564b1fefd949c93d232 | CountriesSwiftUI.xcodeproj |
image-search | denissimon/iOS-MVVM-Clean-Architecture | ca615607e29c762df4ea54fd657e3cb58fafabcd | ImageSearch.xcodeproj |
feeds4u | EvgenyKarkan/Feeds4U | 847193e1d9afabdb98ae11eebf4f6bcc9f723ecf | iFeed/iFeed.xcodeproj |
epoxy | airbnb/epoxy-ios | aaf4016583215975f213d5659230b4d4c2707621 | Epoxy.xcworkspace |
charts | jordibruin/Swift-Charts-Examples | 5134bcfff65ce169ef0b23412d95daef383ea537 | Swift Charts Examples.xcodeproj |
metropolist | alexislours/metropolist | 6e73a4a7d007b4f0a13b2aeba0c95863b224aa89 | metropolist/metropolist.xcodeproj |
pocketdex | brillcp/PocketDex | a2ab35d5513e4e27d83f6988c0525a5a8aba98fb | PokedexUI.xcodeproj |
petnote | XunMengWinter/PetNote-oss | ed28632f49470b05c40a291edd8323b495946b66 | mymx-oss.xcodeproj |
unwrap | twostraws/Unwrap | dc43a07b6324281990cf7672db8a53226f212ded | Unwrap.xcodeproj |
project39 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project39/Project39.xcodeproj |
onboard | ollitapa/OnBoard | 7ee36dd21763964ccd629f2685d3c8e4c7caa186 | OnBoard.xcodeproj |
strength-training | danielkuhlwein/strength-training | bc1cee57ab077d94c2d5229d4a1276126906c5a7 | strength-training.xcodeproj | strength-training
hws-01 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project1/WeSplit.xcodeproj |
hws-02 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project2/GuessTheFlag.xcodeproj |
hws-03 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project3/ViewsAndModifiers/ViewsAndModifiers.xcodeproj |
hws-04 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project4/BetterRest.xcodeproj |
hws-05 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project5/WordScramble.xcodeproj |
hws-06 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project6/Animations.xcodeproj |
hws-07 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project7/iExpense.xcodeproj |
hws-08 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project8/Moonshot.xcodeproj |
hws-09 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project9/Navigation.xcodeproj |
hws-10 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project10/CupcakeCorner.xcodeproj |
hws-11 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project11/Bookworm.xcodeproj |
hws-12 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project12/SwiftDataProject.xcodeproj |
hws-13 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project13/Instafilter.xcodeproj |
hws-14 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project14/Bucketlist.xcodeproj |
hws-15 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project15/AccessibilitySandbox.xcodeproj |
hws-16 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project16/HotProspects.xcodeproj |
hws-17 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project17/Flashzilla.xcodeproj |
hws-18 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project18/LayoutAndGeometry.xcodeproj |
hws-19 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project19/SnowSeeker.xcodeproj |
hws-20 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | SwiftUI/project20/Drawing.xcodeproj |
classic-01 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project1/Project1.xcodeproj |
classic-02 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project2/Project2.xcodeproj |
classic-03 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project3/Project1.xcodeproj |
classic-04 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project4/Project4.xcodeproj |
classic-05 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project5/Project5.xcodeproj |
classic-06a | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project6a/Project2.xcodeproj |
classic-06b | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project6b/Project6b.xcodeproj |
classic-07 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project7/Project7.xcodeproj |
classic-08 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project8/Project8.xcodeproj |
classic-09 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project9/Project7.xcodeproj |
classic-10 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project10/Project10.xcodeproj |
classic-11 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project11/Project11.xcodeproj |
classic-12a | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project12a/Project10.xcodeproj |
classic-12b | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project12b/Project10.xcodeproj |
classic-13 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project13/Project13.xcodeproj |
classic-14 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project14/Project14.xcodeproj |
classic-15 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project15/Project15.xcodeproj |
classic-16 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project16/Project16.xcodeproj |
classic-17 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project17/Project17.xcodeproj |
classic-18 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project18/Project18.xcodeproj |
classic-19 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project19/Project16.xcodeproj |
classic-20 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project20/Project20.xcodeproj |
classic-21 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project21/Project21.xcodeproj |
classic-22 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project22/Project22.xcodeproj |
classic-23 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project23/Project17.xcodeproj |
classic-25 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project25/Project25.xcodeproj |
classic-26 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project26/Project26.xcodeproj |
classic-27 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project27/Project27.xcodeproj |
classic-28 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project28/Project28.xcodeproj |
classic-29 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project29/Project29.xcodeproj |
classic-30 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project30-files/Project30.xcodeproj |
classic-31 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project31/Project31.xcodeproj |
classic-32 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project32/Project32.xcodeproj |
classic-33 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project33/Project33.xcodeproj |
classic-34 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project34/Project34.xcodeproj |
classic-36 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/project36/Project36.xcodeproj |
classic-37 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/Project37/Project37.xcodeproj |
classic-38 | twostraws/HackingWithSwift | e33c441213883dceb93c33f35744d45f3663a7b4 | Classic/Project38/Project38.xcodeproj |
simple-news | twostraws/simple-swiftui | e24d0442acf4a1ad7d624e4653bca75485296a10 | SimpleNews/SimpleNews.xcodeproj |
simple-scores | twostraws/simple-swiftui | e24d0442acf4a1ad7d624e4653bca75485296a10 | SimpleScores/SimpleScores.xcodeproj |
simple-todo | twostraws/simple-swiftui | e24d0442acf4a1ad7d624e4653bca75485296a10 | SimpleToDo/SimpleToDo.xcodeproj |
alamofire | Alamofire/Alamofire | e2b7fd322870326a017e5612c99d66862e4256d2 | Alamofire.xcworkspace | iOS Example
rxexample | ReactiveX/RxSwift | 3e33f90c1bcd3cdea25bdb49bd4a594a50c3ab84 | Rx.xcworkspace | RxExample-iOS
snapkit | SnapKit/SnapKit | 250529bec615066185ff328984855101820fcbee | Example-iOS/Example-iOS.xcodeproj |
kingfisher | onevcat/Kingfisher | a8614e55f96601a3ab51efb94006fc8f1e9ea31b | Kingfisher.xcworkspace | Kingfisher-Demo
lottie | airbnb/lottie-ios | a68408ea8ead3c41b123a06c0b07a750b1d8ceea | Example/Example.xcodeproj |
dgcharts | ChartsOrg/Charts | 1bad5469f57628782110b05996d4fa00473abf06 | Charts.xcworkspace | ChartsDemo-iOS-Swift
eureka | xmartlabs/Eureka | 028ef8e3191a256b8f6b8bb6b9496efcb0762dbc | Example.xcodeproj | Example
panel-samples | scenee/FloatingPanel | de51f81e938d0a04a073582c69f13eaae10dc7cb | FloatingPanel.xcworkspace | Samples
panel-maps | scenee/FloatingPanel | de51f81e938d0a04a073582c69f13eaae10dc7cb | FloatingPanel.xcworkspace | Maps
panel-maps-swiftui | scenee/FloatingPanel | de51f81e938d0a04a073582c69f13eaae10dc7cb | FloatingPanel.xcworkspace | Maps-SwiftUI
panel-stocks | scenee/FloatingPanel | de51f81e938d0a04a073582c69f13eaae10dc7cb | FloatingPanel.xcworkspace | Stocks
panel-swiftui | scenee/FloatingPanel | de51f81e938d0a04a073582c69f13eaae10dc7cb | FloatingPanel.xcworkspace | SamplesSwiftUI
messagekit | MessageKit/MessageKit | 305fb9ccfb80829951db13562a1e665ae2e7bed5 | Example/ChatExample.xcodeproj | ChatExample
skeleton | Juanpe/SkeletonView | 30c92f0992888e7b249e788405ac31e2103f5c69 | SkeletonVIew.xcworkspace | iOS Example
swiftmessages | SwiftKickMobile/SwiftMessages | c0ff6c65bfc00e6a707957cb7069988c5cde2a30 | Demo/Demo.xcodeproj |
swiftmessages-ui | SwiftKickMobile/SwiftMessages | c0ff6c65bfc00e6a707957cb7069988c5cde2a30 | SwiftUIDemo/SwiftUIDemo.xcodeproj |
horizon | airbnb/HorizonCalendar | 6f8494b88c49cf82055a1d072a76a7f5e6fd5206 | Example/HorizonCalendarExample.xcworkspace |
tca-todos | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | Todos
tca-studies | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | SwiftUICaseStudies
tca-uikit | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | UIKitCaseStudies
tca-search | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | Search
tca-memos | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | VoiceMemos
tca-speech | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | SpeechRecognition
tca-tictactoe | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | TicTacToe
tca-syncups | pointfreeco/swift-composable-architecture | e8f70e576f5cd4ab6031ad0f5ef4364606ebdc06 | Examples/Examples.xcodeproj | SyncUps
nuke | kean/Nuke | 47dd2d081fad169f46e99615c9a0a81aba1d4423 | Nuke.xcodeproj | NukeDemo
pulse | kean/Pulse | 37b4702fced8a829d5af29a13f9e48666885ea52 | Demo/Pulse.xcodeproj | Pulse Demo iOS
vortex | twostraws/Vortex | 6c01f073c48bc718fed1a97e859eee7bd9914cb8 | Sandbox/Sandbox.xcodeproj |
netnewswire | Ranchero-Software/NetNewsWire | 0a1d250688ee7bb25c4c1bc3c6a2222a3138267a | NetNewsWire.xcodeproj | NetNewsWire-iOS
movies | Dimillian/MovieSwiftUI | 72eb4ae7117fbf893be533c9a277c47a7287d87e | MovieSwift/MovieSwift.xcodeproj | MovieSwift
syncups | pointfreeco/syncups | 170bc1ad7b0ec1e64606d7c45c54456a0f26b04c | SyncUps.xcodeproj | SyncUps
introspect | siteline/swiftui-introspect | 44764c65c92dbe558c3cdcd5ad94bb5818e7fd75 | SwiftUIIntrospect.xcworkspace | Showcase
popup | exyte/PopupView | 59e78e1a15f9cb00e325e4dd9df654a480d21b44 | PopupExample/PopupExample.xcodeproj |
reactorkit-swiftui | ReactorKit/ReactorKit | 1b234e51b5158b425580fb71a41750d3e2623681 | Examples/SwiftUICounter/SwiftUICounter.xcodeproj |
differencekit | ra1028/DifferenceKit | 02ca1968b10305d4d6771f4005a7ce2c507a8539 | DifferenceKit.xcworkspace |
deckkit | danielsaidi/DeckKit | b047760fd863ddd3218670627ebeb3f84dcc472c | Demo/Demo.xcodeproj |
calendarkit | richardtop/CalendarKit | d9fb304409e9bc9888068b58827b14adcdfca851 | CalendarKitDemo/CalendarApp.xcodeproj |
markdown | gonzalezreal/swift-markdown-ui | 8371aeb32f35795a9e559029fb08613355733626 | Examples/Demo/Demo.xcodeproj |
'

trim() { sed 's/^ *//; s/ *$//' <<<"$1"; }

# One commit without its history, and nothing that its settings would have git run
fetch() {
    local folder=$1 repository=$2 commit=$3
    [ "$(git -C "$folder" rev-parse HEAD 2>/dev/null)" = "$commit" ] && return 0
    mkdir -p "$folder"
    git -C "$folder" init -q &&
        git -C "$folder" -c core.hooksPath=/dev/null fetch -q --depth 1 "https://github.com/$repository.git" "$commit" &&
        git -C "$folder" -c core.hooksPath=/dev/null -c advice.detachedHead=false -c filter.lfs.smudge=cat -c filter.lfs.process= \
            -c filter.lfs.required=false checkout -q -f FETCH_HEAD
}

# Whether a picture shows something between the status bar and the home bar. An app can end well and have shown nothing.
shows() {
    python3 -I - "$1" <<'END'
import struct, sys, zlib

data = open(sys.argv[1], "rb").read()
at, packed = 8, b""
while at < len(data):
    size, kind = struct.unpack(">I4s", data[at : at + 8])
    body = data[at + 8 : at + 8 + size]
    if kind == b"IHDR":
        wide, high, depth, colour = struct.unpack(">IIBB", body[:10])
    elif kind == b"IDAT":
        packed += body
    at += size + 12
assert depth == 8 and colour in (2, 6)
step = 3 if colour == 2 else 4
raw, row = zlib.decompress(packed), bytearray(wide * step)
seen = set()
for y in range(high):
    start = y * (wide * step + 1)
    how, line = raw[start], bytearray(raw[start + 1 : start + 1 + wide * step])
    for i in range(len(line)):
        a = line[i - step] if i >= step else 0
        b, c = row[i], row[i - step] if i >= step else 0
        if how == 1:
            line[i] = (line[i] + a) & 255
        elif how == 2:
            line[i] = (line[i] + b) & 255
        elif how == 3:
            line[i] = (line[i] + (a + b) // 2) & 255
        elif how == 4:
            pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
            line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
    row = line
    if high * 7 // 100 < y < high * 95 // 100:
        seen.update(line[i : i + 3].hex() for i in range(0, len(line), step))
        if len(seen) > 1:
            sys.exit(0)
sys.exit(1)
END
}

one() {
    local name=$1 repository=$2 commit=$3 project=$4 target=$5
    local folder=$from/$(basename "$repository") log=$out/$name
    fetch "$folder" "$repository" "$commit" || {
        echo "| $name | not fetched |"
        return
    }
    # The keys that an author keeps to themselves: the same placeholders that the author's own checks put there.
    [ "$name" = onboard ] && printf 'TRAFIKLAB_REALTIME_KEY=placeholder\nTRAFIKLAB_RESROBOT_KEY=placeholder\n' >"$folder/OnBoard/Secrets.env"
    local at="$folder/$project" which=() check=- shot=- tests=-
    [ -n "$target" ] && which=(--target "$target")
    if [ -n "${FETCH:-}" ]; then
        # It reads the project, for which it fetches the packages, and ends before anything is compiled: its folder can't be made.
        timeout -k 5 "$limit" "$ios" test "$at" "${which[@]}" --output /proc/nowhere >"$log.fetch" 2>&1 </dev/null
        grep -qE '/proc/nowhere|has no tests for an iPhone' "$log.fetch" || tail -2 "$log.fetch" >&2
        echo "$folder"
        return
    fi
    if [[ " $steps " == *" check "* ]]; then
        timeout -k 5 "$limit" "$ios" check "$at" "${which[@]}" --output "$log.out" >"$log.check" 2>&1 </dev/null
        check=$(sed -n 's/.* bod[a-z]*, \([0-9]*\) problems\{0,1\} (.*/\1/p' "$log.check" | tail -1)
        check=${check:-cannot be read}
    fi
    if [[ " $steps " == *" shot "* ]]; then
        BLINKRUN_NETWORK=off timeout -k 5 "$limit" "$ios" shot "$at" "wait 2" "${which[@]}" --offline --output "$log.out" -o "$log.png" \
            >"$log.shot" 2>&1 </dev/null
        local code=$?
        shot="yes"
        if [ "$code" -ne 0 ]; then shot="no ($code)"; elif ! shows "$log.png"; then shot="empty"; fi
    fi
    if [[ " $steps " == *" test "* ]]; then
        BLINKRUN_NETWORK=off timeout -k 5 "$limit" "$ios" test "$at" "${which[@]}" --unit --offline -j "${JOBS:-4}" --output "$log.out" \
            >"$log.test" 2>&1 </dev/null
        local passed all
        passed=$(sed -n 's/^  \([0-9]*\) passed (.*/\1/p' "$log.test" | tail -1)
        all=$(sed -n 's/^Running \([0-9]*\) tests.*/\1/p' "$log.test" | head -1)
        tests="${passed:-0} of ${all:-?}"
        grep -q "has no tests for an iPhone" "$log.test" && tests="has none"
    fi
    echo "| [$name](https://github.com/$repository) | ${commit:0:7} | $check | $shot | $tests |"
}

while IFS='|' read -r name repository commit project target; do
    name=$(trim "$name")
    [ -n "$name" ] || continue
    if [ $# -gt 0 ] && [[ " $* " != *" $name "* ]]; then continue; fi
    one "$name" "$(trim "$repository")" "$(trim "$commit")" "$(trim "$project")" "$(trim "$target")"
done <<<"$apps"
[ -n "${FETCH:-}" ] || echo "$out"
