enum E: Error { case a, b }
func t() throws(E) { throw .a }
do { try t() } catch { let x: Int = error } // refused
do { try t(); throw E.a } catch { let x: Int = error } // refused
do throws(E) { throw .b } catch { let x: Int = error } // refused
let c = { () throws(E) in throw E.a }
