// ways: --language=6
// What the macros of SwiftUI, Observation and SwiftData say of what they stand at, in the words of
// Apple's compiler
import SwiftUI
import SwiftData
import Observation

@Model final class Note { var a = 1; init() {} }
struct N01 { @Query var notes: [Note], more: [Note] } // refused: @Query can only be applied to a 'var' declaration with a simple name (from macro 'Query ')
struct N02 { @Query let notes: [Note] } // refused: cannot expand accessor macro on variable declared with 'let'
struct N03 { @Query var notes: [Note] = [] }
extension EnvironmentValues { @Entry var n04 = 1, n05 = 2 } // refused: accessor macro 'Entry()' can only apply to a single variable
extension EnvironmentValues { @Entry let n06 = 1 } // refused: '@Entry' can only be applied to a 'var' declaration (from macro 'Entry ')
extension EnvironmentValues { @Entry static var n07 = 1 } // refused: '@Entry' cannot be applied to a static member (from macro 'Entry ')
extension EnvironmentValues { @Entry var n08: Int { 1 } } // refused: '@Entry' can only be applied to a stored property (from macro 'Entry ')
extension EnvironmentValues { @Entry var n09: Int } // refused: Property missing a default value (from macro 'Entry ')
extension EnvironmentValues { @Entry var n10: Int? }
extension FocusedValues { @Entry var n11 = 1 } // refused: Property missing a type annotation (from macro 'Entry ')
extension FocusedValues { @Entry var n12: Int } // refused: custom 'FocusedValues' entry must be Optional (from macro 'Entry ')
extension FocusedValues { @Entry var n13: Int? = 1 } // refused: default value for custom 'FocusedValues' entry must be 'nil' (from macro 'Entry ')
extension EnvironmentValues { @Entry var (n14, n15) = (1, 2) } // refused: accessor macro 'Entry()' can only apply to a single variable
struct N16 { @Entry var a = 1 } // refused: '@Entry' macro can only attach to var declarations inside extensions of EnvironmentValues, ContainerValues, Transaction, or FocusedValues (from macro 'Entry ')
@Observable final class N20 { var a = 1, b = 2 } // refused: accessor macro 'ObservationTracked()' can only apply to a single variable
@Observable final class N21 { var (e, f) = (5, 6) }
@Observable final class N22 { @ObservationIgnored var c = 3, d = 4 } // refused: accessor macro 'ObservationIgnored()' can only apply to a single variable
@Observable final class N23 { lazy var c = 3 } // refused: 'lazy' cannot be used on a computed property
@Observable final class N24 { @ObservationIgnored lazy var c = 3; let g = 1, h = 2 }
@Observable struct N25 { var a = 1 } // refused: '@Observable' cannot be applied to struct type 'N25' (from macro 'Observable ')
@Observable final class N26 { var a: Int } // refused: class 'N26' has no initializers
@Observable final class N27 { @State var a = 1 }
@Observable enum N28 { case a }
@Observable actor N29 { var a = 1 } // refused: '@Observable' cannot be applied to actor type 'N29' (from macro 'Observable ')
@Model final class N30 { var a = 1, b = 2; init() {} } // refused: accessor macro '_PersistedProperty()' can only apply to a single variable
@Model final class N31 { @Transient var c = 3, d = 4; init() {} }
@Model final class N32 { @Attribute(.unique) var c = 3, d = 4; init() {} } // refused: accessor macro '_PersistedProperty()' can only apply to a single variable
@Model final class N33 { var a: Int; init() { a = 1 } }
@Model final class N34 { lazy var a = 1; init() {} } // refused: 'lazy' cannot be used on a computed property
@Model struct N35 { var a = 1 } // refused: '@Model' cannot be applied to struct type 'N35' (from macro 'Model ')
@Model final class N36 { var a = 1 } // refused: @Model requires an initializer be provided for 'N36' (from macro 'Model ')
