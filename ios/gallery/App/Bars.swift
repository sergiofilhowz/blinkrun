import SwiftUI
import UIKit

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
struct BareBarScreen: View { var body: some View { NavigationStack { List(0..<20) { Text("Row \($0)") } } } }
struct BarItemsScreen: View {
    var body: some View {
        NavigationStack {
            List(0..<20) { Text("Row \($0)") }
                .navigationTitle("A title that is long")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItemGroup(placement: .topBarLeading) { Button { } label: { Image(systemName: "star") }; Button { } label: { Image(systemName: "heart") } }
                    ToolbarItem(placement: .confirmationAction) { Button("Done", systemImage: "checkmark") {} }
                    ToolbarItemGroup(placement: .bottomBar) { Button { } label: { Image(systemName: "square.and.arrow.up") }; Button { } label: { Image(systemName: "folder") }; Spacer(); Text("Said"); Spacer(); Button { } label: { Image(systemName: "trash") } }
                }
        }
    }
}
struct PushedScreen: View {
    @State private var path = [1]
    var body: some View {
        NavigationStack(path: $path) {
            List(0..<20) { NavigationLink("Row \($0)", value: $0) }
                .navigationTitle("The first")
                .navigationDestination(for: Int.self) { n in
                    ScrollView { VStack(alignment: .leading, spacing: 12) { ForEach(0..<30) { Text("Line \($0) of the screen \(n)") } }.padding() }.navigationTitle("Number \(n)").navigationBarTitleDisplayMode(.inline)
                }
        }
    }
}
struct ScrolledScreen: View {
    var body: some View {
        NavigationStack {
            ScrollViewReader { p in
                List(0..<40) { Text("Row \($0)").id($0) }.onAppear { p.scrollTo(12, anchor: .top) }
            }
            .navigationTitle("Title")
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button { } label: { Image(systemName: "plus") } } }
        }
    }
}
struct TabsMoreScreen: View {
    @State private var at = 1
    var body: some View {
        TabView(selection: $at) {
            Text("The first").tabItem { Label("Home", systemImage: "house") }.tag(0)
            NavigationStack { List(0..<30) { Text("Row \($0)") }.navigationTitle("Letters") }.tabItem { Label("Letters", systemImage: "envelope") }.tag(1).badge(3)
            Text("The third").tabItem { Label("People", systemImage: "person") }.tag(2)
            Text("The fourth").tabItem { Label("Settings", systemImage: "gear") }.tag(3)
        }
        .tint(.orange)
    }
}
struct PagesScreen: View {
    var body: some View {
        VStack(spacing: 0) {
            TabView { ForEach(0..<4) { Text("Page \($0)").font(.largeTitle).frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.teal) } }.tabViewStyle(.page)
            TabView { Text("One of two").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.yellow); Text("Two") }.tabViewStyle(.page(indexDisplayMode: .never)).frame(height: 200)
        }
    }
}
struct KeyBarScreen: View {
    @State private var words = ""
    @FocusState private var here: Bool
    var body: some View {
        VStack { TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($here); Text("Above the keys") }
            .padding().frame(maxHeight: .infinity, alignment: .top)
            .toolbar { ToolbarItemGroup(placement: .keyboard) { Button { } label: { Image(systemName: "chevron.up") }; Button { } label: { Image(systemName: "chevron.down") }; Spacer(); Button("Done") {} } }
            .onAppear { here = true }
    }
}
struct KeysScreen: View {
    let kind: UIKeyboardType
    @State private var words = ""
    @FocusState private var here: Bool
    var body: some View {
        VStack { TextField("Name", text: $words).textFieldStyle(.roundedBorder).focused($here).keyboardType(kind).submitLabel(kind == .default ? .search : .return); Text("Above the keys") }.padding().frame(maxHeight: .infinity, alignment: .top).onAppear { here = true }
    }
}
struct MenuScreen: View {
    @State private var fruit = 1
    var body: some View {
        VStack(spacing: 24) {
            Menu("Open") {
                Button("Copy", systemImage: "doc.on.doc") {}
                Button("Rename") {}
                Divider()
                Toggle("Pinned", isOn: .constant(true))
                Menu("More") { Button("Inside") {} }
                Button("Delete", systemImage: "trash", role: .destructive) {}
            }
            Picker("Fruit", selection: $fruit) { Text("Apple").tag(0); Text("Pear").tag(1); Text("Plum").tag(2) }
            Text("Held").padding().background(Color.yellow).contextMenu { Button("Copy") {}; Button("Delete", role: .destructive) {} }
            HStack { Button("Bordered") {}.buttonStyle(.bordered); Button("Prominent") {}.buttonStyle(.borderedProminent); Button("Plain") {} }
            Color.teal.frame(height: 200)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }
}
struct PopoverScreen: View {
    @State private var shown = false
    var body: some View {
        VStack(spacing: 24) { Text("Over it"); Button("From here") { shown = true }.popover(isPresented: $shown) { Text("In a popover").padding().presentationCompactAdaptation(.popover) }; Color.teal.frame(height: 200) }
            .frame(maxHeight: .infinity, alignment: .top)
            .onAppear { shown = true }
    }
}
struct MixedBarScreen: View {
    var body: some View {
        NavigationStack {
            Text("All of it").frame(maxWidth: .infinity, maxHeight: .infinity).background(Color.yellow)
                .navigationTitle("Mixed").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) { Button("Close", systemImage: "xmark") {} }
                    ToolbarItemGroup(placement: .topBarTrailing) { Button("Edit") {}; Button { } label: { Image(systemName: "plus") }; Button { } label: { Image(systemName: "ellipsis") } }
                    ToolbarItemGroup(placement: .bottomBar) { Button("One") {}; Button("Two") {}.disabled(true) }
                }
        }
    }
}
struct PrincipalScreen: View {
    var body: some View {
        NavigationStack {
            VStack { Text("Top"); Spacer(); Text("Bottom") }
                .toolbar {
                    ToolbarItem(placement: .principal) { VStack { Text("Two").font(.headline); Text("lines").font(.caption) } }
                    ToolbarItem(placement: .primaryAction) { Button("Delete", role: .destructive) {} }
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) {} }
                }
        }
    }
}
struct ManyTabsScreen: View {
    let count: Int
    private let all = ["star", "folder", "trash", "bell", "gear", "house"]
    var body: some View { TabView { ForEach(0..<count, id: \.self) { n in List(0..<30) { Text("Row \($0)") }.tabItem { Label("Tab \(n)", systemImage: all[n]) } } } }
}
struct ScrolledBareScreen: View {
    var body: some View { ScrollViewReader { p in List(0..<40) { Text("Row \($0)").id($0) }.onAppear { p.scrollTo(12, anchor: .top) } } }
}
struct TallSheetScreen: View {
    @State private var shown = false
    var body: some View {
        VStack { Text("What is below"); Color.orange.frame(height: 100) }.frame(maxHeight: .infinity, alignment: .top)
            .sheet(isPresented: $shown) { VStack { Text("At the top"); Spacer(); Text("At the bottom") }.frame(maxWidth: .infinity).background(Color.yellow.opacity(0.3)) }
            .onAppear { shown = true }
    }
}
struct AskingScreen: View {
    @State private var shown = false
    @State private var words = ""
    let many: Bool
    var body: some View {
        Color.teal.frame(height: 300).frame(maxHeight: .infinity, alignment: .top)
            .alert(many ? "Which of them?" : "A name", isPresented: $shown) { if many { Button("First") {}; Button("Second") {}; Button("Cancel", role: .cancel) {} } else { TextField("Name", text: $words); Button("Save") {}; Button("Cancel", role: .cancel) {} } }
            .onAppear { shown = true }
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
struct SheetScreen: View {
    @State private var shown = false
    var body: some View {
        VStack { Text("What is below"); Color.orange.frame(height: 100) }
            .frame(maxHeight: .infinity, alignment: .top)
            .sheet(isPresented: $shown) { VStack(spacing: 20) { Text("A sheet").font(.title); Button("Close") {}.buttonStyle(.borderedProminent) }.presentationDetents([.medium]).presentationDragIndicator(.visible) }
            .onAppear { shown = true }
    }
}
struct FullSheetScreen: View {
    @State private var shown = false
    var body: some View {
        Color.orange.ignoresSafeArea()
            .sheet(isPresented: $shown) { NavigationStack { List(0..<4) { Text("Row \($0)") }.navigationTitle("A sheet").toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") {} }; ToolbarItem(placement: .confirmationAction) { Button("Save") {} } } } }
            .onAppear { shown = true }
    }
}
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
