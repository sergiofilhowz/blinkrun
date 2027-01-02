# The tests of other people's packages

They were written against Apple's Swift, so each that fails is something that ours lacks. `tools/suites.sh` fetches the packages
at these versions, runs their tests and compares how many pass with what is written here. No package is changed to make it pass.

None of these tests compares pictures: what swift-html and swift-argument-parser keep to compare with is text. Charts, lottie-ios,
swift-markdown-ui and swift-snapshot-testing do compare them, and have no row yet. Until `MTLCreateSystemDefaultDevice()` gives a
device and a filter's `inputExtent` may be a `CGRect`, older versions of swift-snapshot-testing find every two pictures equal when
`perceptualPrecision` is below 1, so that a test of theirs that passes shows nothing.

| Package | Version | Tests | Pass | Fail | Why |
|---|---|---:|---:|---:|---|
| [BigInt](https://github.com/attaswift/BigInt) | v6.0.1 | 211 | 211 | 0 | |
| [CodableCSV](https://github.com/dehesa/CodableCSV) | 0.6.7 | 60 | 60 | 0 | |
| [Codextended](https://github.com/JohnSundell/Codextended) | 0.3.0 | 10 | 10 | 0 | |
| [combine-schedulers](https://github.com/pointfreeco/combine-schedulers) | 1.2.2 | 24 | 24 | 0 | |
| [CombineExt](https://github.com/CombineCommunity/CombineExt) | 1.9.0 | 196 | 196 | 0 | |
| [CoreStore](https://github.com/JohnEstropia/CoreStore) | 9.3.0 | 126 | 125 | 1 | It makes classes at run time (`objc_registerClassPair`), which isn't there |
| [CryptoSwift](https://github.com/krzyzanowskim/CryptoSwift) | 1.10.0 | 212 | 212 | 0 | About one key in 150 of `testRSAExternalRepresentationPrivate` fails, as on an iPhone: the package writes a zero too many before a number, and Apple refuses such a key too |
| [DeepDiff](https://github.com/onmyway133/DeepDiff) | 2.3.3 | 52 | 52 | 0 | |
| [Difference](https://github.com/krzysztofzablocki/Difference) | 1.1.0 | 26 | 26 | 0 | |
| [DifferenceKit](https://github.com/ra1028/DifferenceKit) | 1.3.0 | 40 | 40 | 0 | |
| [Expression](https://github.com/nicklockwood/Expression) | 1.13.11 | 664 | 664 | 0 | |
| [Files](https://github.com/JohnSundell/Files) | 4.3.0 | 65 | 64 | 1 | It writes in the folder that the program runs in, which is `/` for an app, in Apple's simulator too |
| [GRDB.swift](https://github.com/groue/GRDB.swift) | v7.12.1 | 2902 | 2871 | 0 | `testReadBlockIsolationStartingWithWrite` fails now and then: GRDB's `read` asks for the schema's version before the test has it wait, which is when it is settled what it sees, so a row has to be written before that. 31 skip themselves, nearly all since they want the package built with an SQLite of its own |
| [Hero](https://github.com/HeroTransitions/Hero) | 1.6.4 | 5 | 5 | 0 | |
| [Ink](https://github.com/JohnSundell/Ink) | 0.6.0 | 116 | 116 | 0 | |
| [ObjectMapper](https://github.com/tristanhimmelman/ObjectMapper) | 4.4.3 | 178 | 176 | 2 | Two fail with Apple's as well: in Swift 5 `try? mapper.map(JSON:)` takes the one that gives an optional, and that one raises an exception in a debug build |
| [PathKit](https://github.com/kylef/PathKit) | 1.0.1 | 1 | 1 | 0 | |
| [Plot](https://github.com/JohnSundell/Plot) | 0.14.0 | 198 | 198 | 0 | |
| [PromiseKit](https://github.com/mxcl/PromiseKit) | 8.2.0 | 169 | 169 | 0 | |
| [Rainbow](https://github.com/onevcat/Rainbow) | 4.2.2 | 139 | 139 | 0 | |
| [ReSwift](https://github.com/ReSwift/ReSwift) | 6.1.1 | 59 | 59 | 0 | |
| [Splash](https://github.com/JohnSundell/Splash) | 0.16.0 | 169 | 169 | 0 | |
| [SQLite.swift](https://github.com/stephencelis/SQLite.swift) | 0.18.0 | 499 | 496 | 0 | Two classes make more tests as they start, so 501 are run. 5 of them skip themselves: they want FTS5 and the R-tree to be switched on |
| [Stencil](https://github.com/stencilproject/Stencil) | 0.15.1 | 124 | 124 | 0 | |
| [swift-algorithms](https://github.com/apple/swift-algorithms) | 1.2.1 | 212 | 212 | 0 | |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | 1.8.2 | 558 | 513 | 45 | They run the examples as processes of a Mac: for iOS the helper that does it isn't whole, with Apple's compiler either |
| [swift-asn1](https://github.com/apple/swift-asn1) | 1.8.1 | 121 | 121 | 0 | |
| [swift-atomics](https://github.com/apple/swift-atomics) | 1.3.1 | 1972 | 1972 | 0 | |
| [swift-clocks](https://github.com/pointfreeco/swift-clocks) | 1.1.2 | 19 | 19 | 0 | |
| [swift-collections](https://github.com/apple/swift-collections) | 1.7.8 | 949 | 937 | 12 | They are exit tests, which Apple's compiler refuses for an iPhone: there none of `DequeTests` and `HashTreeCollectionsTests` is compiled, as the package keeps them from Android only |
| [swift-concurrency-extras](https://github.com/pointfreeco/swift-concurrency-extras) | 1.4.3 | 27 | 27 | 0 | |
| [swift-custom-dump](https://github.com/pointfreeco/swift-custom-dump) | 1.7.3 | 113 | 111 | 2 | One dumps what Apple's `Color` has inside; the other makes an `NSNumber()`, which at Apple's is no object where the type says that there is one |
| [swift-format](https://github.com/swiftlang/swift-format) | 604.0.0 | 970 | 969 | 0 | One is skipped by the package itself |
| [swift-html](https://github.com/pointfreeco/swift-html) | 0.5.0 | 11 | 11 | 0 | |
| [swift-http-types](https://github.com/apple/swift-http-types) | 1.9.0 | 51 | 51 | 0 | |
| [swift-identified-collections](https://github.com/pointfreeco/swift-identified-collections) | 1.1.1 | 40 | 40 | 0 | |
| [swift-log](https://github.com/apple/swift-log) | 1.18.0 | 187 | 187 | 0 | |
| [swift-markdown](https://github.com/apple/swift-markdown) | 0.9.0 | 300 | 300 | 0 | |
| [swift-nonempty](https://github.com/pointfreeco/swift-nonempty) | 0.5.0 | 15 | 15 | 0 | |
| [swift-numerics](https://github.com/apple/swift-numerics) | 1.1.1 | 19 | 19 | 0 | `testPolar` takes numbers at random and fails in one run of 150: the smallest lengths leave too few digits for the angle it asks back, whoever computes it |
| [swift-overture](https://github.com/pointfreeco/swift-overture) | 0.5.0 | 84 | 84 | 0 | |
| [swift-protobuf](https://github.com/apple/swift-protobuf) | 1.44.0 | 1116 | 1116 | 0 | |
| [swift-service-context](https://github.com/apple/swift-service-context) | 1.5.1 | 2 | 2 | 0 | |
| [swift-syntax](https://github.com/swiftlang/swift-syntax) | 604.0.0 | 3546 | 3546 | 0 | |
| [swift-system](https://github.com/apple/swift-system) | 1.9.1 | 98 | 98 | 0 | |
| [swift-tagged](https://github.com/pointfreeco/swift-tagged) | 0.10.0 | 38 | 38 | 0 | |
| [SwiftCSV](https://github.com/swiftcsv/SwiftCSV) | 0.10.0 | 42 | 42 | 0 | |
| [SwiftFormat](https://github.com/nicklockwood/SwiftFormat) | 0.64.8 | 7129 | 7127 | 2 | They ask `git` who wrote a file, which the package does only on a Mac, Linux and Windows |
| [SwiftSoup](https://github.com/scinfu/SwiftSoup) | 2.15.1 | 1883 | 1855 | 5 | Five look at when an app's own class below `NSArray` or `NSString` is asked or let go of, once it has become a Swift array or text: ours takes over at once what is in it. 23 are skipped by the package itself |
| [SwiftyBeaver](https://github.com/SwiftyBeaver/SwiftyBeaver) | 2.1.1 | 219 | 219 | 0 | |
| [SwiftyJSON](https://github.com/SwiftyJSON/SwiftyJSON) | 5.0.2 | 146 | 146 | 0 | |
| [Swinject](https://github.com/Swinject/Swinject) | v2.10.0 | 172 | 172 | 0 | |
| [SWXMLHash](https://github.com/drmohundro/SWXMLHash) | 8.1.1 | 109 | 109 | 0 | |
| [Then](https://github.com/devxoul/Then) | 3.0.0 | 7 | 7 | 0 | |
| [XMLCoder](https://github.com/CoreOffice/XMLCoder) | 0.18.2 | 334 | 333 | 1 | It wants no `URL` of a text of two lines |
| [Yams](https://github.com/jpsim/Yams) | 6.4.1 | 218 | 218 | 0 | |

## Packages that compare pictures

`ios/tools/pictures.sh` runs these, and measures each picture that a test refused. "Off" is the share of a picture's pixels in which
red, green or blue differs by more than 25 of 255. A test fails as soon as one pixel of one of its pictures does, so how many pass says
little; the sizes say more. Letters can't be equal: our font isn't San Francisco unless one gives it with `--system-font`. Of a picture
with words some is always off, and those under 1% are mostly that.

| Package | Version | Tests that pass | that fail | Pictures off by more than 5% | 1 to 5% | under 1% | of another size | with none to compare with |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| lottie-ios | 4.6.1 | 46 | 4 | 1 | 68 | 47 | 0 | 0 |
| Charts | 5.1.0 | 14 | 58 | 0 | 3 | 49 | 0 | 0 |
| swift-markdown-ui | 2.4.1 | 49 | 52 | 13 | 23 | 16 | 0 | 0 |
| swift-snapshot-testing | 1.19.7 | 75 | 20 | 4 | 5 | 44 | 24 | 0 |

lottie-ios draws each of its animations at some moments with two engines, nearly 2,000 pictures in all. Six tests of Charts have no
picture in its repository. Those of swift-snapshot-testing were taken on iOS 13 and on several phones.
