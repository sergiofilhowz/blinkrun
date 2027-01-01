#!/bin/bash
# Puts what is here where the team uses it: a change in the middle of being written harms nobody. What somebody changed over there
# is theirs: it's shown, and nothing is done until it is here too (or with --over).
set -e
here=$(cd "$(dirname "$0")" && pwd) Q=/home/sergio/.local/share/iii/claude-accounts/account-5/jobs/cda5d477/tmp/perguntas
sums() { (cd "$1" && find . -type f ! -path '*/__pycache__/*' ! -name .installed -print0 | sort -z | xargs -0 sha256sum); }
mkdir -p "$Q/.tools"
if [ -f "$Q/.tools/.installed" ] && [ "$1" != --over ] && ! diff "$Q/.tools/.installed" <(sums "$Q/.tools") >/dev/null; then
  diff -r -x __pycache__ -x .installed "$Q/.tools" "$here" && echo "the same already" || { echo "somebody changed $Q/.tools: take it over first"; exit 1; }
fi
rsync -a --delete --delay-updates --exclude __pycache__ --exclude .installed "$here/" "$Q/.tools/"
sums "$Q/.tools" > "$Q/.tools/.installed"
ln -sfn .tools/ask "$Q/ask"
cp "$here/HOWTO.md" "$Q/.HOWTO.new" && mv "$Q/.HOWTO.new" "$Q/HOWTO.md"
