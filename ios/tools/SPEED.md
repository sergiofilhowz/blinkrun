# Time, memory and size, join by join

Written by `ios/tools/whole.sh --note`. Tests, time and memory are those of `ios/example`; what comes after them is measured against
the program of the line above, both over the same tests at the same moment. Seconds of two lines don't compare: the machine does other work too.
Check is the processor's time for every line of two projects, and at rest what an app has of memory that nobody touches (`speed.sh check idle`).

| Date | What came in | Tests | Time | Memory of a process | Program | Check | At rest | Against the line above |
|---|---|---:|---:|---:|---:|---:|---:|---|
| 2027-01-01 13:59 | ios-stage-1 of January 1, 2027 | 247 | 22.7s | 115 MB | 28.9 MB | | | |
| 2027-01-01 14:16 | store, text, uikit, net, data, actors, speed, ask, xctest | 254 | 33.4s | 117 MB | 29.1 MB | | | +2.2 % processor, -0.9 % memory, +0.7 % size |
| 2027-01-01 14:32 | stage-1, apps, ask, net, uikit, xctest, symbols, graphics, text | 300 | 48.1s | 129 MB | 32.2 MB | | | +2.2 % processor, +5.1 % memory, +10.7 % size GROWN |
| 2027-01-01 15:07 | pixels, actors, store, uikit, apps, speed, text, stage-1 | 354 | 41.8s | 137 MB | 34.4 MB | | | -56.1 % processor, +4.3 % memory, +6.8 % size GROWN |
| 2027-01-01 15:27 | symbols, text, net, boards, speed, actors, ask, graphics | 371 | 41.3s | 125 MB | 34.3 MB | | | +8.9 % processor, -2.6 % memory, -0.2 % size GROWN |
| 2027-01-01 16:24 | suites, apps, boards, charts, store, graphics, net, xctest, uikit, data, symbols, speed, ask, stage-1 | 486 | 24.5s | 141 MB | 37.1 MB | | | +12.8 % processor, -2.0 % memory, +8.1 % size GROWN |
| 2027-01-01 20:08 | stage-1 and all branches, up to net 3038dc9e, text 9ce15625, speed 190b5e7b | 964 | 46.1s | 322 MB | 67.0 MB | | | +9.3 % processor, -9.8 % memory, +80.5 % size GROWN |
| 2027-01-01 21:35 | up to stage-1 b215690d, actors ba7100e6, apps 44152089, charts 6e0cfa0a, graphics 8504a42f, net 86f5d71b, pixels e41aaaad, speed e8538c40, store 875a8d29, suites a9b024da, text 02cb8bd0, uikit 28edaaca, web 051e7381 | 1122 | 55.7s | 340 MB | 69.2 MB | | | -0.2 % processor, +3.9 % memory, +3.3 % size |
| 2027-01-01 23:02 | up to stage-1 409dfa75, actors 6a8eaac4, ask 9276b16c, charts 7759a5f9, data fdca68a8, graphics c79debdd, speed a13ef17d, store d189aa73, text fd3b82c3, web de2ab0f8 | 1295 | 1.1m | 395 MB | 70.7 MB | | | -0.4 % processor, +0.8 % memory, +2.1 % size |
| 2027-01-02 00:59 | up to stage-1 33786247, actors a1fe3ef1, apps 632a2053, ask 3da1440b, charts 25a85c13, data 0c5101d7, graphics 4765685d, net 0fc6bd04, pixels 1c1e177c, speed 29c6aea3, store 47c8b413, suites 69c6e188, symbols 9203d5db, text 88b7f822, uikit d69bc485, web 2f3cb3cd, xctest 7c44c223 | 1490 | 44.4s | 379 MB | 72.3 MB | 0.28 s | 48 MB | +12.5 % processor, +2.9 % memory, +1.7 % size, +0.0 % check, +2.2 % at rest GROWN |
| 2027-01-02 01:16 | up to stage-1 33786247, actors a4714c6b, apps 632a2053, ask cab5edec, charts f31825dc, data db82d728, graphics bdbea1e2, net 0fc6bd04, pixels 8dedd075, store 19b1fda1, suites 69c6e188, symbols 4b9d9ce1, text 88b7f822, uikit 05541247, web 2f3cb3cd, xctest 5a112fd4 | 1547 | 30.9s | 376 MB | 72.4 MB | 0.29 s | 48 MB | +1.1 % processor, -0.9 % memory, +0.2 % size, +7.4 % check, +0.5 % at rest GROWN |
| 2027-01-02 01:43 | up to stage-1 dfb3af54, actors a4714c6b, apps 632a2053, ask cab5edec, charts d3176a1c, data db82d728, foundation d09d1fde, graphics bdbea1e2, js 3aefec85, net 0fc6bd04, pixels 8dedd075, speed ff3aef42, store 93bfba39, suites 69c6e188, symbols a7a79954, text af44e1a9, uikit 05541247, web 2f3cb3cd, xctest 5a268f1a | 1633 | 35.4s | 381 MB | 72.9 MB | 0.33 s | 48 MB | +2.9 % processor, -6.1 % memory, +0.6 % size, +6.5 % check, +1.0 % at rest GROWN |
| 2027-01-02 02:04 | up to stage-1 dfb3af54, actors a4714c6b, apps 632a2053, ask cab5edec, charts ede9b134, data dd6eb9fc, foundation d09d1fde, graphics bdbea1e2, js 3aefec85, net 0fc6bd04, pixels 8dedd075, speed a171712a, store 3c20081b, suites 69c6e188, symbols a7a79954, text af44e1a9, uikit fb81dbd9, web 2f3cb3cd, xctest 5a268f1a | 1680 | 35.2s | 399 MB | 73.5 MB | 0.35 s | 49 MB | -0.2 % processor, -7.9 % memory, +0.9 % size, +2.9 % check, +1.5 % at rest |
