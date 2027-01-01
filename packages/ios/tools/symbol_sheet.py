#!/usr/bin/env python3
"""Shows our drawings of the system's symbols, and says which symbols have none:

    python3 packages/ios/tools/symbol_sheet.py sheet.png [--columns 10] [--cell 80] [--size 30] [--weight 4] [--mode mono] NAME…
    python3 packages/ios/tools/symbol_sheet.py --missing [NAME…]

A sheet has the names side by side; with a cell of more than 70 points what each is called is below it. Names can be read from standard input
too, with `-`. The weight goes from 1, the thinnest, to 9. The mode is mono, palette (what is in front red, then blue, then yellow), tiers
(one colour, weaker towards the back) or multicolour. Without names, --missing goes through all there are. Symbols without a drawing are
shown by a plain frame of their size.

It runs a small test with the program that is built (kova-out/release/ios) and the modules of this checkout.
"""
import argparse
import os
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
PACKAGE = '''// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "Sheet", platforms: [.iOS(.v18)], products: [.library(name: "Sheet", targets: ["Sheet"])], targets: [.target(name: "Sheet"), .testTarget(name: "SheetTests", dependencies: ["Sheet"])])
'''
TEST = '''import XCTest
@_spi(Modules) import UIKit

final class SheetTests: XCTestCase {
    let asked = try! String(contentsOfFile: "FOLDER/asked", encoding: .utf8).split(separator: "\\n").map { $0.split(separator: " ").map(String.init) }
    @MainActor func testMissing() throws {
        try asked[1].filter { Symbol.isKnown($0) && !Symbol($0).isDrawn }.joined(separator: "\\n").write(toFile: "FOLDER/out", atomically: true, encoding: .utf8)
    }
    @MainActor func testSheet() throws {
        let e = asked[0], names = asked[1], columns = Int(e[0])!, cell = CGFloat(Double(e[1])!), words = cell > 70, high = cell + (words ? 14 : 0)
        var c = UIImage.SymbolConfiguration(pointSize: CGFloat(Double(e[2])!), weight: UIImage.SymbolWeight(rawValue: Int(e[3])!)!)
        switch e[4] {
        case "palette": c = c.applying(UIImage.SymbolConfiguration(paletteColors: [.systemRed, .systemBlue, .systemYellow]))
        case "tiers": c = c.applying(UIImage.SymbolConfiguration(hierarchicalColor: .systemBlue))
        case "multicolour": c = c.applying(UIImage.SymbolConfiguration.preferringMulticolor())
        default: break
        }
        let f = UIGraphicsImageRendererFormat()
        (f.scale, f.opaque) = (2, true)
        let room = CGSize(width: CGFloat(columns) * cell, height: CGFloat((names.count + columns - 1) / columns) * high)
        try UIGraphicsImageRenderer(size: room, format: f).pngData { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: room))
            for (k, n) in names.enumerated() {
                let r = CGRect(x: CGFloat(k % columns) * cell, y: CGFloat(k / columns) * high, width: cell, height: high)
                if (k % columns + k / columns) % 2 == 0 { UIColor(white: 0.96, alpha: 1).setFill(); ctx.fill(r) }
                if let i = UIImage(systemName: n, withConfiguration: c) { i.draw(at: CGPoint(x: r.midX - i.size.width / 2, y: r.minY + (cell - i.size.height) / 2)) }
                if words { (n as NSString).draw(in: CGRect(x: r.minX + 2, y: r.maxY - 22, width: cell - 4, height: 22), withAttributes: [.font: UIFont.systemFont(ofSize: 7.5), .foregroundColor: UIColor.darkGray]) }
            }
        }.write(to: URL(fileURLWithPath: "FOLDER/out"))
    }
}
'''


def run(test, settings, names):
    with tempfile.TemporaryDirectory(prefix='sheet') as folder:
        for path, text in {'Package.swift': PACKAGE, 'Sources/Sheet/Sheet.swift': 'let empty = 0\n', 'Tests/SheetTests/SheetTests.swift': TEST.replace('FOLDER', folder),
                           'asked': f'{settings}\n{" ".join(names)}\n'}.items():
            path = os.path.join(folder, path)
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, 'w', encoding='utf-8') as f:
                f.write(text)
        env = {**os.environ, 'BLINKRUN_IOS_LIBRARY': os.path.join(ROOT, 'ios'), 'BLINKRUN_NETWORK': 'off'}
        said = subprocess.run([os.path.join(ROOT, 'packages/ios/kova-out/release/ios'), 'test', folder, f'SheetTests/{test}', '--offline', '--output', os.path.join(folder, 'result')], env=env, capture_output=True, text=True)
        try:
            with open(os.path.join(folder, 'out'), 'rb') as f:
                return f.read()
        except FileNotFoundError:
            sys.exit(said.stdout + said.stderr)


def all_names():
    with open(os.path.join(ROOT, 'packages/ios/symbols/sizes.txt'), encoding='utf-8') as f:
        return [line.split()[0] for line in f if line.startswith(' ')]


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('names', nargs='*')
    p.add_argument('--missing', action='store_true')
    p.add_argument('--columns', type=int, default=10)
    p.add_argument('--cell', type=float, default=80)
    p.add_argument('--size', type=float, default=30)
    p.add_argument('--weight', type=int, default=4)
    p.add_argument('--mode', choices=['mono', 'palette', 'tiers', 'multicolour'], default='mono')
    a = p.parse_intermixed_args()
    names = [n for w in a.names for n in (sys.stdin.read().split() if w == '-' else [w])]
    if a.missing:
        print(run('testMissing', '-', names or all_names()).decode())
    elif len(names) < 2:
        p.error('where the sheet goes, and names')
    else:
        with open(names[0], 'wb') as f:
            f.write(run('testSheet', f'{a.columns} {a.cell} {a.size} {a.weight} {a.mode}', names[1:]))
