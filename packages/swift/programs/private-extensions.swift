// What a `private extension` has isn't there for another file of its module
import Shelves
print(Shelf(books: ["a", "b"]).all()); print(Shelf(books: []).own())
