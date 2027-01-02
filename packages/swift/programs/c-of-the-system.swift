// A module in C hands on what its headers include, by its own name and by the module's.
import rooms

enum Inside {
    typealias FTS = rooms.FTS
    typealias About = rooms.stat
}

var one = Inside.About()
one.st_size = 12
print(room_of(&one), MemoryLayout<Inside.FTS>.size == MemoryLayout<FTS>.size)
print(MemoryLayout<rooms.glob_t>.size == MemoryLayout<glob_t>.size, rooms.stat("/", &one), stat("/", &one))
