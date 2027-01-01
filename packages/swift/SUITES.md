# The tests of other people's packages

They were written against Apple's Swift, so each that fails is something that ours lacks. `tools/suites.sh` fetches the packages
at these versions, runs their tests and compares how many pass with what is written here. No package is changed to make it pass.

| Package | Version | Tests | Pass | Fail | Why |
|---|---|---:|---:|---:|---|
| [swift-algorithms](https://github.com/apple/swift-algorithms) | 1.2.1 | 212 | 212 | 0 | |
| [swift-collections](https://github.com/apple/swift-collections) | 1.7.8 | 949 | 937 | 12 | They are exit tests, which Apple's compiler refuses for an iPhone: there none of `DequeTests` and `HashTreeCollectionsTests` is compiled, as the package keeps them from Android only |
| [swift-numerics](https://github.com/apple/swift-numerics) | 1.1.1 | 19 | 19 | 0 | |
