// `~=` of the program's own, which take a list beside one of what is in it.

enum Platform { case phone, watch, desk }
enum Product { case app, tests, library }

private func ~= (all: [Product], one: Product) -> Bool { all.contains(one) }
private func ~= (all: [Platform], one: Platform) -> Bool { all.contains(one) }

func flags(_ platform: Platform, _ product: Product) -> String {
    switch (platform, product) {
    case ([.phone, .watch], .app): return "small app"
    case (.desk, [.tests, .library]): return "desk, no app"
    case ([.phone], [.tests]): return "phone tests"
    default: return "other"
    }
}

enum Stroke: Equatable { case letter(Character), enter, escape }
func ~= <T: Equatable>(all: [T], one: T) -> Bool { all.contains(one) }

func what(_ key: Stroke) -> String {
    switch key {
    case [.enter, .escape]: return "ends"
    case .letter("a"): return "a"
    case .letter: return "letter"
    default: return "?"
    }
}

func patternsByLists() {
    print(flags(.phone, .app), flags(.watch, .app), flags(.desk, .library), flags(.phone, .tests), flags(.watch, .tests), separator: "; ")
    print(what(.enter), what(.escape), what(.letter("a")), what(.letter("b")))
    switch 7 {
    case [1, 2, 3]: print("few")
    case [5, 7]: print("some")
    default: print("none")
    }
}
patternsByLists()
