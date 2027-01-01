import XCTest

/// Functions of real numbers to their last bit, and numbers read from texts at the edges of what there is.
final class RealTests: XCTestCase {
    func check(_ name: String, _ f: (Double) -> Double, _ all: [(UInt64, UInt64)]) {
        for (x, y) in all { XCTAssertEqual(f(Double(bitPattern: x)), Double(bitPattern: y), "\(name)(\(Double(bitPattern: x)))") }
    }
    func check(_ name: String, _ f: (Double, Double) -> Double, _ all: [(UInt64, UInt64, UInt64)]) {
        for (x, y, z) in all { XCTAssertEqual(f(Double(bitPattern: x), Double(bitPattern: y)), Double(bitPattern: z), "\(name)(\(Double(bitPattern: x)), \(Double(bitPattern: y)))") }
    }

    func testFunctions() {
        check("sin", { sin($0) }, [(0xbfd7105ee30e76c0, 0xbfd69165f6708df4), (0xc0099364c246b91b, 0x3fac56a5f41fd25b), (0x3fe38f9606ae8188, 0x3fe25d813f1d5369), (0x3fbea158efbd5f3a, 0x3fbe8ea6beba1ed4), (0x3f98abb7218b84fc, 0x3f98ab1ab8a403a4), (0xbcec490bbc398bae, 0xbcec490bbc398bae)])
        check("cos", { cos($0) }, [(0xc0114de809344434, 0xbfd81d066b64c8dd), (0xc014a86005b01ba9, 0x3fdbf48dbfbbb467), (0xc00113daed96b8ac, 0xbfe11a80d0e4ed57), (0x40442e2fe6ee9af4, 0xbfec62c356c97703), (0xbfeaf51b89d58423, 0x3fe54d133365354a), (0x3fd515be2433868d, 0x3fee476ea63bb39d)])
        check("tan", { tan($0) }, [(0x400526f0d1b16900, 0xbfe1619699126209), (0x400cbe72fefe5528, 0x3fdf06af8bcbc3f5), (0xc0199fd900b87214, 0xbfbfa03ba9141753), (0xc00a1c3b60031615, 0xbfbf7019df2c7078), (0xbf951b6f9b4d0f23, 0xbf951c338be53487), (0x4218643fa8088376, 0xbfdc816d207c43b8)])
        check("asin", { asin($0) }, [(0x3fd19b092e295f38, 0x3fd1d5e83aa55a05), (0xbfe8cca530dac768, 0xbfec5fb9a8d43908), (0xbfa90c65e867e6e0, 0xbfa90ef5725c3709), (0xbfecb5b87d3f69de, 0xbff1d046b966229d), (0x3fe92ae64707f724, 0x3fecf693b9f99fb4), (0x3fddf242af56fbd0, 0x3fdf29cbceba5b23)])
        check("acos", { acos($0) }, [(0x3fdba166d69d46a4, 0x3ff1fd811d25c590), (0x3fc3764f0b77af30, 0x3ff6b0c4a75cf6a8), (0xbfe1429f4dd11c84, 0x40011fbe7f9f557f), (0xbfb74158e1b52f00, 0x3ffa9694612a640e), (0x3fe4b0d9fb5e9344, 0x3febc4239d59e500), (0x3fe1af076b233666, 0x3fef878cfc57d813)])
        check("atanh", { atanh($0) }, [(0xbfd341dbc3854ffc, 0xbfd3df483a77d9b5), (0xbfb65dbed9665300, 0xbfb66c618fad193e), (0x3fefc0606a3a218c, 0x400630523c80df10), (0x3fca33ce43dc8408, 0x3fca93ee230fab13), (0x3fe0fe2b21f1047e, 0x3fe2ee2bcbe67b00), (0xbfe21a7d6ca6fde4, 0xbfe484ec0d7affbd)])
        check("atan", { atan($0) }, [(0xbff9e1478b616e8a, 0xbff045efb520a2d1), (0x403ea957b056271d, 0x3ff89c70fbb12a30), (0x3f824d77268f6189, 0x3f824d573827403c), (0x3fd97c64c9753c51, 0x3fd84105ee8231b2), (0xbfb867f5bc54f342, 0xbfb855221a17a663), (0x3fc5cf7de1711807, 0x3fc59a6057e44a98)])
        check("asinh", { asinh($0) }, [(0x402a55f523c3c949, 0x400a2dcead29b17f), (0x3fad5cd8efe6c0dc, 0x3fad58bbae467139), (0x3fbb16e11a4811cc, 0x3fbb0a0080afc93b), (0xc07d4fe2a0c13545, 0xc01b5ffc46c3f3c2), (0xbf8e5d5bbac1e6c5, 0xbf8e5d12d42a7c25), (0x3ffef879beaec0b4, 0x3ff6a1bd5afc6983)])
        check("cbrt", { cbrt($0) }, [(0x400c027edc90f18f, 0x3ff84ba7e542bad1), (0xc06daacad2706cc5, 0xc018c3fd87e17555), (0xbfec8fb566ee0888, 0xbfeecf6201296516), (0x3f81988ec4798087, 0x3fca375cbbafa500), (0x40377bdd76ee847b, 0x4006e8cc38ebff30), (0xbfa643d61c9bf9b3, 0xbfd68186518c2da5)])
        check("erf", { erf($0) }, [(0x4016dab22b8b5d5d, 0x3feffffffffffffa), (0xbfb4c28a2676fd33, 0xbfb75fb2478c274a), (0xc0482dd1738a0801, 0xbff0000000000000), (0xc0638c674db14530, 0xbff0000000000000), (0xbf9ed452c7e6833d, 0xbfa1636bf063b5d6), (0xc040b1ac458d96a3, 0xbff0000000000000)])
        check("erfc", { erfc($0) }, [(0xc04eafc00be83d19, 0x4000000000000000), (0x401891de33bb247e, 0x3c5133aa767d27c9), (0xbf9162dc24e80118, 0x3ff04e7719acd3aa), (0xc05f05644b7ec5b2, 0x4000000000000000), (0x3f7db3aff6f86fdd, 0x3fefbcf89dae57d8), (0xbf7155fdb59caf43, 0x3ff0138fb4ed4da2)])
        check("tanh", { tanh($0) }, [(0xbfc67e7374184463, 0xbfc643e559285c22), (0xc016b13496169140, 0xbfefffce716df146), (0xbfb8bef1e76b9817, 0xbfb8ab49985ac60c), (0xc064af328566c740, 0xbff0000000000000), (0xc0380169c9b3825f, 0xbff0000000000000), (0xbf8842c4235c10f5, 0xbf884279c4fab336)])
        check("exp", { exp($0) }, [(0xc0357a6126d646fd, 0x3e00272ba7b37c5e), (0xc029ef778ff8e790, 0x3ec39551c58dab8d), (0xc0402a0ca848bad0, 0x3d04883f002d4003), (0x407b0f7b435b4950, 0x66f8efcd28e3f2ab), (0x407877a0ee807250, 0x633b81498acec6a5), (0x408203f61ee1f24a, 0x73ea1d177c503b0d)])
        check("exp2", { exp2($0) }, [(0xbff8a4be787f6300, 0x3fd6015b7f00854f), (0xc0303e2ac052a3b7, 0x3eeb0ae5a18ab00e), (0xc02ac22f50cfdb84, 0x3f189a3d26bece64), (0xc0820bf3cb08b07b, 0x1bd6b8999ed1dabc), (0xc081e77d629da14e, 0x1c20b921e71627ae), (0x406d0135c5dd9b18, 0x4e706cc74969f776)])
        check("expm1", { expm1($0) }, [(0x40326f755d732fae, 0x419831ec7f269197), (0x4020cffe66ccf748, 0x40b179e4b49ae8bc), (0xc027a754bfccd7b4, 0xbfeffff0ada2da36), (0x40702b631590e9c6, 0x5742ec4d230e9f27), (0x40773a0ab7619038, 0x6171b21316b77c2d), (0xc077052c95c3611f, 0xbff0000000000000)])
        check("sinh", { sinh($0) }, [(0x404343850ed67c14, 0x4357f97a9c923ab9), (0x402d43c4975df678, 0x4131449e06563c96), (0x403c3f70828c9124, 0x426af6d94435a81c), (0x40840f388210f556, 0x79c0cab428271d5b), (0x407e86429afa66c0, 0x6be83edee5332bed), (0x4074ecec34b79d64, 0x5e1048a427ffaf42)])
        check("cosh", { cosh($0) }, [(0x4040c948d7da504c, 0x42e5a128f00732b8), (0xc0172f54415a3410, 0x406490e6e6ffbda9), (0x40433cabce118a64, 0x4356b9b935080540), (0x403fe6dfc74cbb40, 0x42c04691674b0a6e), (0xc081f882e2268cfe, 0x73b8f71922dc654e), (0x40817d4cad3076fc, 0x7255709d59c6d94c)])
        check("__exp10", { __exp10($0) }, [(0xc0406a2dc949af04, 0x391ec0f1c47474f7), (0x4027d5f4025f93ec, 0x426816e82418390b), (0xc02fd15a05b67fe2, 0x3ca1c681c44f6195), (0x403a8bb0cb446d20, 0x4572294a87bb4e0a), (0xc044199a62c8d6d0, 0x3795fc044be9b916), (0x4064a18172716438, 0x62335a3474baef95)])
        check("log", { log($0) }, [(0x3feb590c1d0e745c, 0xbfc41bcc2b6bbb36), (0x4009cd9831a60231, 0x3ff2bca251430c4d), (0x3fcc4f5cd53ce020, 0xbff8241afd6a4c59), (0x406e74756ea5b10d, 0x4015fb95e5736584), (0x3e3756c4ade56ddd, 0xc03307d48677d0a4), (0x3f0c707a27112331, 0xc023a4e017c11d86)])
        check("log2", { log2($0) }, [(0x3ffbec4b690cd6f2, 0x3fe9b5510b81c172), (0x400eaf36331f26aa, 0x3fff07ec699bd049), (0x400f43379b7eb3a3, 0x3fff763a772b8718), (0x41fa1bccfd8cac63, 0x40405a6d0d5db084), (0x40e34b8935a98361, 0x402e8a5262cb2485), (0x3f8d6cb9cbd434f8, 0xc0187bf2e1b04d7b)])
        check("log10", { log10($0) }, [(0x4001f62044e0441b, 0x3fd67ae523e512e1), (0x4004fee273ae8de3, 0x3fdad189c06382e8), (0x40063c3b815ae256, 0x3fdc69b879d8ea40), (0x4030010f7a6022fd, 0x3ff34489337a39a7), (0x40b1b375def90d84, 0x400d3ff9cf329acc), (0x4083677fee04872d, 0x400658297a9bdc46)])
        check("log1p", { log1p($0) }, [(0x3ffdcfd234204720, 0x3ff0d4ccac48cea0), (0x3fede9e1aa20c504, 0x3fe51ec09dac001e), (0x4002f43016996746, 0x3ff36f59768778ea), (0x425f80919a3210bc, 0x403b045e306ef0d7), (0x3e6f979a168b7e71, 0x3e6f979a06f33a19), (0x3db3f56efb47f8b0, 0x3db3f56efb473183)])
        check("tgamma", { tgamma($0) }, [(0x403a11e1ef56682e, 0x453016e71bc08694), (0x40141191cf63ace0, 0x4038a10ba0f8514c), (0x4063e381c90e46fe, 0x7a2c76230b2032b7), (0x4064ac9793dc2d50, 0x7d0eaf2afad87074), (0xc01aaa3dd2b033f2, 0xbf56eaecb5daca82), (0x404a75baf1e814f4, 0x4e016b5d336eb6ff)])
        check("__sinpi", { __sinpi($0) }, [(0x4005d1bf5a478648, 0x3fe82cb0785513f8), (0x400b06149eb141f2, 0xbfedad551ce6abc2), (0xc0070b924cb5b5f6, 0xbfd77039eaf820d0), (0xbfe08b183f902670, 0xbfeff4591aae3bfb), (0xbfdc086f44d73650, 0xbfef652ad2e58a3a), (0xc00c8494f5e846ae, 0x3fef57296dad9a63)])
        check("__cospi", { __cospi($0) }, [(0xc008756f320810b0, 0xbfef7b706a419297), (0xbfe3b186a39615b8, 0xbfd6b3949ad5b1e7), (0xc00049c480b993e8, 0x3fefcb9b91eff96b), (0xc009118a5a8a62dc, 0xbfed3957414f19a1), (0x400d3ba5b5f0555e, 0x3fddcab6ff396af2), (0xbff2a2f0daffe790, 0xbfebcea076638646)])
        check("__tanpi", { __tanpi($0) }, [(0x3fe68aa1f471ee00, 0xbff56402015ca69d), (0xc0024bb47a1371b4, 0xbff439d6a8018b1b), (0xc00bc4e85245cb18, 0xc02600d214cc2ed7), (0x3ff46d4923bd33f0, 0x3ff2ef6819f84dbe), (0x3fb3023f63fa2000, 0x3fce699ec479e470), (0x4002ee917c8970d4, 0x4001f0f5ced3c578)])
        check("j0", { j0($0) }, [(0xc029cf6402e9c208, 0x3fc982b636a02d7c), (0x401ac84300f882a0, 0x3fd237878dea864c), (0xc036c1f7dbb89c6c, 0xbfc5664a0d07b6e4), (0xc007c9bbfc205f30, 0xbfd00f5c4881442e), (0xc00b61b4ff6dd330, 0xbfd79189cc265852), (0x4037c339a5be6638, 0xbfb74f5b1ba5784a)])
        check("j1", { j1($0) }, [(0x3ff97809cb17d320, 0x3fe235d0af5fb50e), (0xc029ff78e2fa459e, 0x3fb20eb4e7791875), (0x40075d07d7fd7070, 0x3fd78fe90d77bfa0), (0x402fffdcbc98d3b0, 0x3fb72773d67df6c1), (0xbf9b44f6f7a6a000, 0xbf8b44588cb9fce3), (0xc039f69a8c0c191e, 0xbf831ab0ab71fb1f)])
        check("y0", { y0($0) }, [(0x40281ff98e6c7ebc, 0xbfcc51beab5923f9), (0x4022e2f03dff3a5d, 0x3fc75c0249598510), (0x4029b68d13e13a04, 0xbfbb8bd51a0791ca), (0x401db8859cbd79d4, 0x3fb94f7854da974d), (0x4025ac05cca11889, 0xbfc1dfa9507a6984), (0x4024e3b58d767881, 0xbfabe59ca640bb85)])
        check("pow", { pow($0, $1) }, [(0x4009ef47198eae7c, 0x402776d847052bd8, 0x412e018f1ce70e41), (0x4011a21e49cfe430, 0xc0330a529b6e85dc, 0x3d6304d31349d994), (0x3ffc8d36927d354e, 0x3ffdd601dafb2950, 0x40078e3b29213f8c), (0x403e6af273618429, 0x3f97f01842690a5f, 0x3ff154668e5af838), (0x3fdcac47fdcfa31c, 0x4003333333333333, 0x3fc2a2601ab89760), (0x3fd4a6817d8fafca, 0x4003333333333333, 0x3fb0f3df6a15b2a1)])
        check("atan2", { atan2($0, $1) }, [(0xc060f56816e77af8, 0xbfda148f01cf3af8, 0xbff92e48e56abab0), (0x3ff617fe6b8ec1ce, 0xc050788dd06f9941, 0x4008f7105df60a3d), (0x3f619f121fc3d747, 0xbfa34c8a90a3e997, 0x4008ad3c32190143), (0x403a14b6e14b5d13, 0x3fd242369c0b7a09, 0x3ff8f52dba25a665), (0x3faaf5f56253c577, 0xbfc76f685e5841a1, 0x4006e46fbb026628), (0x408348fe8f5eedb0, 0xbffb528960cecd80, 0x3ff92d50d8b0490c)])
        check("hypot", { hypot($0, $1) }, [(0xc0374b4f43dd17b2, 0xbfa4c0ac269983ae, 0x40374b51937dc07d), (0x4026d3c49259a309, 0xbfefea0b2c83b0c7, 0x4026ea08e414933a), (0xc098e41fc9e9893b, 0xc051a9400fbe8347, 0x4098ea62fed014b3), (0x4007396bfb9401bc, 0xc0002ef8cbc92e0b, 0x400c4e88ba08f87c), (0x4068ea8f2eb205aa, 0x3f56c08dd611ec59, 0x4068ea8f2eb49e7f), (0x408c10b4c2231859, 0x3f579aa52e1d2fc7, 0x408c10b4c223400d)])
    }

    func testEdges() {
        XCTAssertEqual(sin(-0.0).sign, .minus)
        XCTAssertTrue(sin(Double.infinity).isNaN && log(-1.0).isNaN && pow(-8.0, 1.0 / 3.0).isNaN)
        XCTAssertEqual(pow(-2.0, 3.0), -8)
        XCTAssertEqual(pow(0.0, -1.0), .infinity)
        XCTAssertEqual(log(0.0), -.infinity)
        XCTAssertEqual(exp(-745.0), 5e-324)
        XCTAssertEqual(exp(-746.0), 0)
        XCTAssertEqual(atan2(-0.0, -1.0), -Double.pi)
        XCTAssertEqual(log10(1000.0), 3)
        XCTAssertEqual(log2(0.125), -3)
        XCTAssertEqual(pow(10.0, 15.0), 1e15)
        XCTAssertEqual(hypot(3.0, 4.0), 5)
        XCTAssertTrue(hypot(3e200, 4e200).isFinite)
        XCTAssertEqual(fmod(-7.5, 2), -1.5)
        XCTAssertEqual(remainder(7.5, 2), -0.5)
    }

    func testRead() {
        XCTAssertEqual((" 12.5px" as NSString).doubleValue, 12.5)
        XCTAssertEqual(("\n1" as NSString).doubleValue, 0)
        XCTAssertEqual(("٣" as NSString).integerValue, 3)
        XCTAssertEqual(("1e400" as NSString).doubleValue, .infinity)
        XCTAssertTrue(("-001" as NSString).boolValue)
        XCTAssertFalse(("--1" as NSString).boolValue)
        let f = NumberFormatter()
        XCTAssertNil(f.number(from: "1e400"))
        XCTAssertNil(f.number(from: "4.9e-324"))
        XCTAssertEqual(f.number(from: "-0.0")?.stringValue, "0")
    }
}
