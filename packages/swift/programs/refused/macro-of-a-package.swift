// A macro that a program of its package makes, which isn't run here. It is called as the protocol is
// that it makes a type conform to, and what it would add is missed by others without a word.
@attached(extension, conformances: Askable) @attached(member, names: named(Cases), named(all))
public macro Askable() = #externalMacro(module: "AskMacros", type: "AskableMacro")
public protocol Askable {}
func ask<T: Askable>(_ it: T) {}

@Askable enum Side { case up, down } // refused: external macro implementation type 'AskMacros.AskableMacro' could not be found for macro 'Askable'; plugins aren't run here

func all() {
    ask(Side.up)
    print(Side.up[0], Side.all)
    let it: Side.Cases? = nil
}
