# The tests of other people's packages

They were written against Apple's Swift, so each that fails is something that ours lacks. `tools/suites.sh` fetches the packages
at these versions, runs their tests and compares how many pass with what is written here. No package is changed to make it pass.

| Package | Version | Tests | Pass | Fail | Why |
|---|---|---:|---:|---:|---|
| [Codextended](https://github.com/JohnSundell/Codextended) | 0.3.0 | 10 | 10 | 0 | |
| [DeepDiff](https://github.com/onmyway133/DeepDiff) | 2.3.3 | 52 | 52 | 0 | |
| [Difference](https://github.com/krzysztofzablocki/Difference) | 1.1.0 | 26 | 26 | 0 | |
| [DifferenceKit](https://github.com/ra1028/DifferenceKit) | 1.3.0 | 40 | 40 | 0 | |
| [Plot](https://github.com/JohnSundell/Plot) | 0.14.0 | 198 | 198 | 0 | |
| [swift-algorithms](https://github.com/apple/swift-algorithms) | 1.2.1 | 212 | 212 | 0 | |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | 1.8.2 | 558 | 513 | 45 | They run the examples as processes of a Mac: for iOS the helper that does it isn't whole, with Apple's compiler either |
| [swift-asn1](https://github.com/apple/swift-asn1) | 1.8.1 | 121 | 121 | 0 | |
| [swift-atomics](https://github.com/apple/swift-atomics) | 1.3.1 | 1972 | 1972 | 0 | |
| [swift-collections](https://github.com/apple/swift-collections) | 1.7.8 | 949 | 937 | 12 | They are exit tests, which Apple's compiler refuses for an iPhone: there none of `DequeTests` and `HashTreeCollectionsTests` is compiled, as the package keeps them from Android only |
| [swift-concurrency-extras](https://github.com/pointfreeco/swift-concurrency-extras) | 1.4.3 | 27 | 27 | 0 | |
| [swift-custom-dump](https://github.com/pointfreeco/swift-custom-dump) | 1.7.3 | 112 | 110 | 2 | One dumps what Apple's `Color` has inside; the other makes an `NSNumber()`, which at Apple's is no object where the type says that there is one |
| [swift-http-types](https://github.com/apple/swift-http-types) | 1.9.0 | 51 | 51 | 0 | |
| [swift-identified-collections](https://github.com/pointfreeco/swift-identified-collections) | 1.1.1 | 40 | 40 | 0 | |
| [swift-log](https://github.com/apple/swift-log) | 1.18.0 | 187 | 187 | 0 | |
| [swift-markdown](https://github.com/apple/swift-markdown) | 0.9.0 | 300 | 300 | 0 | |
| [swift-numerics](https://github.com/apple/swift-numerics) | 1.1.1 | 19 | 19 | 0 | `testPolar` takes numbers at random and fails in one run of 150: the smallest lengths leave too few digits for the angle it asks back, whoever computes it |
| [swift-system](https://github.com/apple/swift-system) | 1.9.1 | 98 | 98 | 0 | |
| [SwiftyJSON](https://github.com/SwiftyJSON/SwiftyJSON) | 5.0.2 | 146 | 146 | 0 | |
| [SWXMLHash](https://github.com/drmohundro/SWXMLHash) | 8.1.1 | 109 | 109 | 0 | |
| [Yams](https://github.com/jpsim/Yams) | 6.4.1 | 218 | 218 | 0 | |
