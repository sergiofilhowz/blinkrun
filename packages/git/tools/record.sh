#!/bin/bash
# Writes src/testdata anew: what git's own server answers for a small repository that has a bit of everything, and one that
# lies in it. The tests answer with it, and need no git.
#   tools/record.sh            Python 3 and git 2.40 or newer
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_SYSTEM=/dev/null
export GIT_AUTHOR_NAME=Someone GIT_AUTHOR_EMAIL=someone@example.com GIT_AUTHOR_DATE='2026-01-02T03:04:05Z'
export GIT_COMMITTER_NAME=Someone GIT_COMMITTER_EMAIL=someone@example.com GIT_COMMITTER_DATE='2026-01-02T03:04:05Z'
cd "$work"

git init -q -b main part
(cd part && mkdir src && echo 'int part(void) { return 1; }' > src/part.c && git add . && git commit -qm part)
part=$(git -C part rev-parse HEAD)

git init -q -b main whole
cd whole
mkdir -p Sources/Whole/deep Tools
echo '// swift-tools-version: 5.9' > Package.swift
echo 'hello' > Sources/Whole/a.swift
echo 'hello' > Sources/Whole/deep/same.swift
: > Sources/Whole/empty
seq 1 4000 > Sources/Whole/long.txt
(seq 1 2000; echo changed; seq 2001 4000) > Sources/Whole/longer.txt
printf 'um café\n' > 'Sources/Whole/um café.txt'
printf '#!/bin/sh\n' > Tools/run.sh && chmod +x Tools/run.sh
ln -s ../Sources/Whole/a.swift Tools/link
git add .
git commit -qm one
git tag 0.9.0
git update-index --add --cacheinfo "160000,$part,Parts/part"
printf '[submodule "part"]\n\tpath = Parts/part\n\turl = ../part.git\n' > .gitmodules
git add .gitmodules
git commit -qm two
git tag -a 1.0.0 -m 'the first'
git tag v1.1.0-beta.1
whole=$(git rev-parse HEAD)
cd ..

ask() { # repository, file to write; the question on stdin
  GIT_PROTOCOL=version=2 git -c uploadpack.allowFilter=false upload-pack --stateless-rpc "$1" > "$2"
}
line() { printf '%04x%s\n' $((${#1} + 5)) "$1"; }
out=$here/src/testdata
{ line '# service=git-upload-pack'; printf 0000; GIT_PROTOCOL=version=2 git upload-pack --http-backend-info-refs whole; } > "$out/greeting"
{ line command=ls-refs; printf 0001; line peel; line 'ref-prefix refs/tags/'; printf 0000; } | ask whole "$out/refs"
get() { line command=fetch; printf 0001; line no-progress; line ofs-delta; line 'deepen 1'; line "want $1"; line 'done'; printf 0000; }
get "$whole" | ask whole "$out/whole"
get "$part" | ask part "$out/part"
get 0123456789012345678901234567890123456789 | ask whole "$out/none" 2> /dev/null || true
echo "$whole $part" > "$out/ids"
python3 "$here/tools/late.py" "$out/late"
ls -l "$out"
