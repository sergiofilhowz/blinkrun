# What is guessed here

What we know only from Apple's documentation, until Apple's simulator has said so. A line that was measured is struck out, with what came of it.
The question is `ios-charts-media`; the case is in brackets.

- The words behind the names of properties (`MPMediaItemPropertyArtist` is "artist") and of `MPNowPlayingInfoProperty…` [names]
- What commands are before an app says anything: all enabled, skips of 10 seconds, ratings from 0 to 1 [commands]
- `nowPlayingInfo` is nil at first and gives back what was put in; `playbackState` stays what it was set to [now]
- A query of who was not asked yet, and of who said no, has no `items` at all (nil); allowed, an empty list [library]
- The words of the system's question [library]
- A player of the system: `.stopped`, no item, `indexOfNowPlayingItem` is `NSNotFound`, `repeatMode` and `shuffleMode` `.default`; the error of
  `prepareToPlay` [player]
- `MPVolumeView` shows nothing in a simulator and has no children that are spoken [volume]
- `MPMediaPropertyPredicate`, `canFilter(byProperty:)`: which properties can be filtered [library]

Not there: buttons of a headset and of the lock screen (nobody presses them, so a command's handlers are never called), and the sheet to choose songs in
(`MPMediaPickerController`), which says `unready` when it is shown. `MPMusicPlayerController.play()` says once in the log that there is no Music.
