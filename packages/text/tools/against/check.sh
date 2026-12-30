#!/bin/bash
# Compares this package with a JavaScript engine: makes cases with a generator of this directory and runs them.
# Usage: tools/against/check.sh <chromium|node> <generator> [seed] [timezone]
set -e
cd "$(dirname "$0")/../.."
cases=$(mktemp); trap 'rm -f "$cases"' EXIT
node tools/against/run.mjs "$@" > "$cases"
kova build --release cmd/against > /dev/null
kova-out/release/against "$cases"
