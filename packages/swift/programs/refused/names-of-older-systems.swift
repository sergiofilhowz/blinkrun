// ways: --oldest=17.0
// Of two modules' types of one name the one is meant that isn't over for the systems that the
// program is for.
import Back
import Front

func bound(_ bound: Bound<Int>) {
    bound.new()
    bound.old() // refused: value of type 'Bound<Int>' has no member 'old'
}

func whole(_ bound: Back.Bound<Int>) {}

func seen(_ seen: Seen) {
    seen.old()
}
