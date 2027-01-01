import AVFoundation
import SwiftUI

/// What an app and the phone ask, for the tests of the interface.
struct AskingView: View {
    @State private var heard = "nothing"
    @State private var count = 0
    @State private var asks = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        VStack(spacing: 20) {
            Text("Heard \(heard)").accessibilityIdentifier("heard")
            Text("Counted \(count)").accessibilityIdentifier("count")
            Text(phase == .active ? "Active" : "Not active").accessibilityIdentifier("phase")
            Button("Count") { count += 1 }
            Button("Ask") { asks = true }
            Button("Camera") { AVCaptureDevice.requestAccess(for: .video) { yes in Task { @MainActor in heard = yes ? "camera" : "no camera" } } }
            Button("Post") { CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName("dev.blinkrun.example.posted" as CFString), nil, nil, true) }
        }
        .alert("Sure?", isPresented: $asks) {
            Button("Yes") { heard = "yes" }
            Button("No", role: .cancel) { heard = "no" }
        }
    }
}

/// Something to scroll, and somewhere to go from it.
struct RowsView: View {
    var body: some View {
        NavigationStack {
            List(0..<200) { n in NavigationLink("Row \(n)", value: n) }
                .navigationTitle("Rows")
                .navigationDestination(for: Int.self) { Text("This is \($0)").navigationTitle("One row") }
        }
    }
}
