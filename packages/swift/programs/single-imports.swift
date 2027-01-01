// What is imported by itself comes before what whole modules have by that name.
import Shapes
import Kept
import func Files.open

print(open("a"), home().depth, Path("/a/b/c").depth)
print(Dot() is any Shapes.Path)
