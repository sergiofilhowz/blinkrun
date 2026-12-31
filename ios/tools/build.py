#!/usr/bin/env python3
"""Builds an iPhone app's code, and its tests, for Linux, with Blinkrun's modules in the place of Apple's.

    build.py PLAN.json [open] [own] [app]        all three when none is named

It takes three builds, each on its own: next to Blinkrun's modules an open package would take their Darwin, Network and os
for Apple's (`canImport(Darwin)`). PLAN.json, with paths from its own folder:

    {
      "out": "build",
      "open": "open",                            a package of the open ones the app uses, swift-crypto (3 or later) among them,
                                                 whose own target is named Open and needs them all
      "flags": ["-I", "maps"],                   what else swiftc is told, as for a module map of the app's own
      "targets": [
        {"name": "App", "path": "../app/App", "isolation": "MainActor", "features": ["InferIsolatedConformances"]},
        {"name": "AppTests", "path": "../app/AppTests", "isolation": "MainActor", "needs": ["App"], "runs": true}
      ]
    }

Each target is first copied to OUT/app by adapt.py; "exclude" names files that are left out. OUT/app/run is a link to the
program of the last target that runs: test.py runs it.
"""
import argparse
import filecmp
import glob
import json
import os
import re
import shutil
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
IOS = os.path.dirname(HERE)
JOBS = str(os.cpu_count())


def swift(folder, scratch, **more):
    subprocess.run(['swift', 'build', '-j', JOBS, '--disable-sandbox', '-debug-info-format', 'none', '--scratch-path', scratch, '-Xcc', f'-I{IOS}/include'], cwd=folder, env={**os.environ, **more}, check=True)


def products(scratch):
    found = glob.glob(f'{scratch}/out/Products/Debug-linux-*')
    if not found:
        raise SystemExit(f'nothing is built in {scratch} yet')
    return found[0]


def settle(scratch, out):
    """Copies what was built to OUT/modules, and leaves alone what is the same as before: the app is only compiled again for
    a module whose face changed, and only linked again for the rest."""
    made, there = products(scratch), os.path.join(out, 'modules')
    for folder, _, files in os.walk(made):
        for file in files:
            if file.endswith(('.swiftmodule', '.swiftdoc', '.o')):
                a = os.path.join(folder, file)
                b = os.path.join(there, os.path.relpath(a, made))
                if not (os.path.exists(b) and filecmp.cmp(a, b, False)):
                    os.makedirs(os.path.dirname(b), exist_ok=True)
                    shutil.copyfile(a, b)
    return there


def maps(scratch):
    """The C modules of the open packages: their own maps, and those that the build made for the ones without."""
    own = [m for m in glob.glob(f'{scratch}/checkouts/*/**/include/module.modulemap', recursive=True) if not re.search('/(Tests|Benchmarks|Examples)/', m)]
    made = glob.glob(f'{scratch}/out/Intermediates.noindex/GeneratedModuleMaps-linux-*/*.modulemap')
    # Those of Swift's modules name the header made for Objective-C, which is no use here.
    made = [m for m in made if '-Swift.h' not in open(m, encoding='utf-8').read()]
    return [word for m in sorted(own + made) for word in ('-Xcc', f'-fmodule-map-file={m}')] + [word for m in sorted(own) for word in ('-Xcc', f'-I{os.path.dirname(m)}')]


def package(plan, there, own, opened):
    say = json.dumps
    flags = ['-suppress-warnings', '-gline-tables-only', '-I', own, '-I', products(opened), '-I', f'{IOS}/modules/zlib', *maps(opened), *plan.get('flags', [])]
    objects = [o for place in (own, products(opened)) for o in sorted(glob.glob(place + '/*.o')) if os.path.basename(o) != 'Open.o']
    lines = []
    for one in plan['targets']:
        settings = ['.define("BLINKRUN_IOS")', '.define("DEBUG")', '.enableUpcomingFeature("BareSlashRegexLiterals")', '.unsafeFlags(flags)']
        settings += ['.defaultIsolation(MainActor.self)'] if one.get('isolation') == 'MainActor' else []
        settings += [f'.enableUpcomingFeature({say(f)})' for f in one.get('features', [])]
        # An app's own `main` keeps out of the way of its tests'.
        settings += [] if one.get('runs') else [f'.unsafeFlags(["-Xfrontend", "-entry-point-function-name", "-Xfrontend", {say(one["name"] + "_main")}])']
        parts = [f'name: {say(one["name"])}', f'dependencies: {say(one.get("needs", []))}', f'path: {say(one["name"])}', f'exclude: {say(one.get("exclude", []))}', f'swiftSettings: [{", ".join(settings)}]']
        lines.append(f'    .{"executableTarget" if one.get("runs") else "target"}({", ".join(parts)}{", linkerSettings: [.unsafeFlags(objects)]" if one.get("runs") else ""}),')
    text = '\n'.join(['// swift-tools-version: 6.2', '// Written by build.py.', 'import PackageDescription', f'let flags = {say(flags)}', f'let objects = {say(["-use-ld=lld", "-lz", "-lstdc++", *objects])}', 'let package = Package(name: "App", targets: [', *lines, '], swiftLanguageModes: [.v5])', ''])
    place = os.path.join(there, 'Package.swift')
    if not os.path.exists(place) or open(place, encoding='utf-8').read() != text:
        with open(place, 'w', encoding='utf-8') as f:
            f.write(text)


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument('plan')
    ask.add_argument('parts', nargs='*', choices=['open', 'own', 'app', []])
    ask = ask.parse_args()
    with open(ask.plan, encoding='utf-8') as f:
        plan = json.load(f)
    base = os.path.dirname(os.path.abspath(ask.plan))
    out, parts = os.path.join(base, plan.get('out', 'build')), ask.parts or ['open', 'own', 'app']
    opened, own, app = (os.path.join(out, name) for name in ('open', 'own', 'app'))
    if 'open' in parts:
        swift(os.path.join(base, plan['open']), opened)
    if 'own' in parts:
        swift(IOS, own, BLINKRUN_OPEN=products(opened))
    if 'app' in parts:
        os.makedirs(app, exist_ok=True)
        subprocess.run([sys.executable, '-B', f'{HERE}/adapt.py', app, *(f'{t["name"]}={os.path.join(base, t["path"])}' for t in plan['targets'])], check=True)
        package(plan, app, settle(own, out), opened)
        program, runs = os.path.join(out, 'program'), [t['name'] for t in plan['targets'] if t.get('runs')]
        # The build doesn't know of the objects it is told to link: without the program, it links.
        for old in (o for name in runs for o in glob.glob(f'{program}/out/Products/Debug-linux-*/{name}')):
            os.remove(old)
        swift(app, program)
        if runs:
            link = os.path.join(app, 'run')
            if os.path.lexists(link):
                os.remove(link)
            os.symlink(os.path.join(products(program), runs[-1]), link)


if __name__ == '__main__':
    main()
