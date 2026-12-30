#!/bin/sh
# Runs an ES module with the library's Node shims in place of Node's own modules.
exec node --experimental-vm-modules --expose-internals --no-warnings "$(dirname "$0")/shims.ts" "$@"
