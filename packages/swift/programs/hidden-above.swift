// What a class keeps to itself is no business of one below it in another file that has something of the
// same name, also where that one has its own overridden. By the rules of the language, not run on a Mac.
import Above

for one in [Base(), Middle(), Below()] {
    one.goes()
    (one as? Middle)?.own()
}
