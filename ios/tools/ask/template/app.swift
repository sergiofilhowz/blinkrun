// What is asked, in a line
import SwiftUI

@main struct Whole: App {
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup { Text("Hello").onChange(of: phase) { Ask.say("phase \(phase)") } }
    }
}
