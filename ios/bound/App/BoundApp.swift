import SwiftUI

/// An app whose Info.plist has what would hold for every page of the other one: domains of its own (`WKAppBoundDomains`), and whom it may speak to
/// without HTTPS.
@main struct BoundApp: App {
    var body: some Scene { WindowGroup { Text("Bound") } }
}
