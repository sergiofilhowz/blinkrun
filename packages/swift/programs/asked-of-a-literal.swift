// What is asked of something in a literal is known before what it is compared with
print(["x"].first?.isEmpty == false, ["x"].first?.isEmpty != true, [1].first?.signum() == 1, ["xy"].first?.count == 2)
print([2: "x"][2]?.isEmpty == false, "x".first?.isLetter == true, [1].first == 1, ["x"].last ?? "y" == "x")
if ["x"].first?.isEmpty == false { print("not empty") }
let some = ["x"].first?.hashValue == "x".hashValue; print(some)
print([1.5, 2].last?.rounded() == 2, [[1], [2, 3]].last?.count == 2, [[1: "a"]].first?[1]?.count == 1, [("a", 1)].first?.0.count == 1)
print(["b", "a"].sorted().first?.uppercased() == "A", [3, 1].min()?.description == "1", [0x41].first?.nonzeroBitCount == 2, ["x": [1]]["x"]?.first == 1)
print(["x"].first?.isEmpty.description == "false", [nil, 1].last??.magnitude == 1, [1, 2.5].first?.description == "1.0")
let u: UInt8 = 1, d = 1.5, c: Character = "x", o: Int? = 1, i = 1
print([[1]].first?[0] == u, [1].first == u, [[1]].first?.first == u, [[1, 2]].first?[0] == d, [[1, 2]].first?.max() == d)
print(["a": 1]["a"] == u, ["a": [1]]["a"]?[0] == u, ["x"].first == c, [["x"]].first?[0] == c, [["x"]].first?.contains(c) == true)
print([nil, 1].last == o, [nil, 1].last! == o, [[i]][0].first == i, [[i], [i]][0].max() == i, [[1]][0].first == nil)
