import PhotosUI
import SwiftUI
import UIKit

/// The system's picker of pictures, over the app.
struct PhotosScreen: View {
    let most: Int
    @State private var open = false
    var body: some View {
        Color.yellow.opacity(0.3).ignoresSafeArea()
            .sheet(isPresented: $open) { Picker(most: most).ignoresSafeArea() }
            .onAppear { open = true }
    }
    private struct Picker: UIViewControllerRepresentable {
        let most: Int
        func makeUIViewController(context: Context) -> PHPickerViewController {
            var c = PHPickerConfiguration()
            (c.selectionLimit, c.filter) = (most, .images)
            return PHPickerViewController(configuration: c)
        }
        func updateUIViewController(_ v: PHPickerViewController, context: Context) {}
    }
}

/// What opens it: a button like any other.
struct PhotosLabelScreen: View {
    @State private var one: PhotosPickerItem?
    @State private var some: [PhotosPickerItem] = []
    var body: some View {
        VStack(spacing: 24) {
            PhotosPicker(selection: $one, matching: .images) { Label("Choose a picture", systemImage: "photo") }
            PhotosPicker(selection: $some, maxSelectionCount: 3, matching: .images) { Text("Choose some").padding().background(.yellow, in: .rect(cornerRadius: 12)) }
            PhotosPicker("With words alone", selection: $one)
            PhotosPicker(selection: $one) { Text("In a style") }.buttonStyle(.borderedProminent)
            Text("\(some.count) chosen")
        }
    }
}
