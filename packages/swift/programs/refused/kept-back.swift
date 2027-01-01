// What a module has for those only that import it with `@_spi(…)` is hidden from others: its names are free
import Shop
enum Status { case ready }
func now() -> Status { .ready }
func visit(_ d: Door) -> Int {
    _ = d.unlock() // refused
    return d.knock() + d.key // refused
}
