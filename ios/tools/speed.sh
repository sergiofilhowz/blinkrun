#!/usr/bin/env bash
# What `blinkrun ios` needs of time, memory and disk, measured the same way each time:
#
#   ios/tools/speed.sh [name...]                 measures this tree's release build; without names, everything but
#                                                the packages of others, algorithms and collections
#   ios/tools/speed.sh --against <program> …     with another build of it, each run of one followed by one of the other, and
#                                                fails where this tree's needs more than a tenth more
#   ios/tools/speed.sh --list                    the names, and what each is
#
# --runs <n> (default: 5), --ios <program>, --json <file>. Numbers of two machines, or of two days, say nothing beside each
# other: compare with --against. The work is in speed.py.
exec python3 "$(dirname "${BASH_SOURCE[0]}")/speed.py" "$@"
