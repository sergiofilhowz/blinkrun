# What isn't measured in Photos and PhotosUI

Asked in `ios-charts-library` (the library by values) and `ios-charts-pickers` (the picker), which aren't answered yet.

| What | What we do | Why |
|---|---|---|
| numbers of `limitExceeded`, `photoAnimation`, `smartAlbumScreenRecordings`, of the kinds of iOS 26 and 27 | 3307, 64, 220, in the order of the documentation | not in the documentation |
| a new album or folder at the top | goes behind the others, albums before folders | asked |
| which changes the phone's own collections allow | none | asked |
| an edit without words of its app (`adjustmentData`) | is taken | asked: Photos may refuse it |
| the question before an edit or its way back | isn't asked | asked: its words |
| `changeDetails(for:)` of a kind that the step has nothing of | empty sets | may be an error |
| names in the cloud | `identifierNotFound` | there is no account |
| results for what was chosen before (`preselectedAssetIdentifiers`) | an empty item provider | said at WWDC 2021 |
| the picker for several, in the page, in one line; its marks, its collections, its search | the first page is as in Apple's picture, the rest is ours; collections, search and the order say `unready` | asked |
| the words on top of the picker ("Private Access to Photos") | until they are closed, then never | asked |
