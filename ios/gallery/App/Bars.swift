import SwiftUI

// Whole screens of an app: lists, bars, and what comes over them.

struct ListScreen: View {
    @State private var on = true
    @State private var one = 1
    var body: some View {
        List {
            Section("Words") { Text("First"); Text("Second"); Label("With a symbol", systemImage: "star") }
            Section { NavigationLink("Goes on") { Text("There") }; Toggle("A switch", isOn: $on); LabeledContent("Named", value: "Worth"); Picker("Fruit", selection: $one) { Text("Apple").tag(0); Text("Pear").tag(1) } } header: { Text("Controls") } footer: { Text("What is said below a section, in small letters.") }
            Section { Button("A button") {}; Button("Delete", role: .destructive) {}; HStack { Text("Left"); Spacer(); Text("right").foregroundStyle(.secondary) }; VStack(alignment: .leading) { Text("Two lines").font(.headline); Text("the second smaller").font(.subheadline).foregroundStyle(.secondary) } }
        }
    }
}
struct PlainListScreen: View {
    var body: some View {
        List { Section("First") { ForEach(0..<4) { Text("Row \($0)") } }; Section("Second") { ForEach(4..<8) { Text("Row \($0)") } }; Text("Red ground").listRowBackground(Color.red.opacity(0.2)); Text("No line").listRowSeparator(.hidden); Text("Far in").listRowInsets(EdgeInsets(top: 20, leading: 60, bottom: 20, trailing: 0)) }.listStyle(.plain)
    }
}
struct FormScreen: View {
    @State private var name = ""
    @State private var on = false
    @State private var value = 0.5
    var body: some View {
        NavigationStack {
            Form {
                Section { TextField("Name", text: $name); Toggle("Remember", isOn: $on); Slider(value: $value) }
                Section("More") { DisclosureGroup("Closed") { Text("Hidden") }; Stepper("Steps", value: .constant(2)); ProgressView(value: 0.5) }
            }
            .navigationTitle("A form")
        }
    }
}
#if !BLINKRUN_IOS
struct BarScreen: View {
    let inline: Bool
    var body: some View {
        NavigationStack {
            List(0..<20) { Text("Row \($0)") }
                .navigationTitle("Title")
                .navigationBarTitleDisplayMode(inline ? .inline : .large)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Edit") {} }
                    ToolbarItem(placement: .topBarTrailing) { Button { } label: { Image(systemName: "plus") } }
                    ToolbarItemGroup(placement: .bottomBar) { Button { } label: { Image(systemName: "trash") }; Spacer(); Button("Done") {} }
                }
        }
    }
}
struct TabsScreen: View {
    var body: some View {
        TabView {
            Text("The first").tabItem { Label("Home", systemImage: "house.fill") }
            Text("The second").tabItem { Label("Likes", systemImage: "heart") }
            Text("The third").tabItem { Label("People", systemImage: "person") }
        }
    }
}
#endif
struct SheetScreen: View {
    @State private var shown = false
    var body: some View {
        VStack { Text("What is below"); Color.orange.frame(height: 100) }
            .frame(maxHeight: .infinity, alignment: .top)
            .sheet(isPresented: $shown) { VStack(spacing: 20) { Text("A sheet").font(.title); Button("Close") {}.buttonStyle(.borderedProminent) }.presentationDetents([.medium]).presentationDragIndicator(.visible) }
            .onAppear { shown = true }
    }
}
#if !BLINKRUN_IOS
struct FullSheetScreen: View {
    @State private var shown = false
    var body: some View {
        Color.orange.ignoresSafeArea()
            .sheet(isPresented: $shown) { NavigationStack { List(0..<4) { Text("Row \($0)") }.navigationTitle("A sheet").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }; ToolbarItem(placement: .confirmationAction) { Button("Save") {} } } } }
            .onAppear { shown = true }
    }
}
#endif
struct AlertScreen: View {
    @State private var shown = false
    let one: Bool
    var body: some View {
        Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top)
            .alert("Are you sure?", isPresented: $shown) { if one { Button("OK") {} } else { Button("Cancel", role: .cancel) {}; Button("Delete", role: .destructive) {} } } message: { Text("What is gone can't be brought back, so think twice.") }
            .onAppear { shown = true }
    }
}
struct DialogScreen: View {
    @State private var shown = false
    var body: some View {
        Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top)
            .confirmationDialog("What now?", isPresented: $shown, titleVisibility: .visible) { Button("Copy") {}; Button("Delete", role: .destructive) {} } message: { Text("Choose one of these.") }
            .onAppear { shown = true }
    }
}
struct KeyboardScreen: View {
    @State private var words = "Typed"
    @FocusState private var here: Bool
    var body: some View {
        VStack { TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($here); Text("Above the keys") }.padding().frame(maxHeight: .infinity, alignment: .top).onAppear { here = true }
    }
}
struct MaterialsScreen: View {
    private let all: [(String, Material)] = [("ultraThin", .ultraThin), ("thin", .thin), ("regular", .regular), ("thick", .thick), ("ultraThick", .ultraThick), ("bar", .bar)]
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) { ForEach(0..<8) { i in HStack(spacing: 0) { Color.red; Color.white; Color.blue; Color.black; Color.green; Color.yellow }.frame(height: i % 2 == 0 ? 60 : 30) } }
            VStack(spacing: 8) { ForEach(all, id: \.0) { n, m in Text(n).frame(width: 300, height: 48).background(m, in: RoundedRectangle(cornerRadius: 12)) } }.padding(.top, 8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
#if !BLINKRUN_IOS
struct GlassScreen: View {
    var body: some View {
        ZStack(alignment: .top) {
            VStack(spacing: 0) { ForEach(0..<8) { i in HStack(spacing: 0) { Color.red; Color.white; Color.blue; Color.black; Color.green; Color.yellow }.frame(height: i % 2 == 0 ? 60 : 30) } }
            VStack(spacing: 14) {
                Text("Glass").padding().glassEffect()
                Text("Clear").padding().glassEffect(.clear)
                Text("Tinted").padding().glassEffect(.regular.tint(.orange))
                Text("Rounded").padding().glassEffect(in: RoundedRectangle(cornerRadius: 16))
                HStack { Button("Button") {}.buttonStyle(.glass); Button("Prominent") {}.buttonStyle(.glassProminent) }
            }
            .padding(.top, 8)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
#endif
#if BLINKRUN_IOS
struct BarScreen: View { let inline: Bool; var body: some View { Text("Not yet") } }
struct TabsScreen: View { var body: some View { Text("Not yet") } }
struct FullSheetScreen: View { var body: some View { Text("Not yet") } }
struct GlassScreen: View { var body: some View { Text("Not yet") } }
#endif
