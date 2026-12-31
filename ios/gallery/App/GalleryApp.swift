import SwiftUI
import UIKit

/// One screen at a time, chosen from outside: what it looks like here is compared with what it looks like on Apple's simulator.
@main
struct GalleryApp: App {
    var body: some Scene {
        WindowGroup { Gallery(name: ProcessInfo.processInfo.environment["SCREEN"] ?? "text") }
    }
}

struct Gallery: View {
    let name: String
    var body: some View {
        Text(verbatim: name)
        #if !BLINKRUN_IOS
            .task { if ProcessInfo.processInfo.environment["MEASURE"] != nil { Measures.write() } }
        #endif
    }
}
