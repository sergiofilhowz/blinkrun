# What is guessed here

What we know only from Apple's documentation, until Apple's simulator has said so. The question is `ios-charts-minds` [gamecenter].

- `authenticateHandler` is called once, at the next turn of the main queue, without a page to show and with `.notAuthenticated`; Apple's may come later, show a
  page to sign in, or say `.cancelled`
- Every question of who isn't signed in gets `.notAuthenticated`, with these words, on the main queue
- What the local player says of itself before signing in: empty names, no identifiers
- `GKAccessPoint` isn't seen and has no frame while nobody is signed in; `trigger` does nothing
- `GKMatchmakerViewController` is nil for who isn't signed in; `GKMatch.send` of a match without anybody throws
- How many players a match may have

Not there: the pages of Game Center (`GKGameCenterViewController`, the turn-based matchmaker), which say `unready` when they are shown; a banner, which is said
once in the log. Not written: challenges, `GKVoiceChat`, hosted matches' servers, game activities.
