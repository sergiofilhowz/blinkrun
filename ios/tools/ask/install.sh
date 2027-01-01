#!/bin/bash
# Puts what is here where the team uses it: a change in the middle of being written harms nobody.
set -e
here=$(cd "$(dirname "$0")" && pwd) Q=${1:-/home/sergio/.local/share/iii/claude-accounts/account-5/jobs/cda5d477/tmp/perguntas}
mkdir -p "$Q/.tools"
rsync -a --delay-updates --exclude __pycache__ "$here/" "$Q/.tools/"
ln -sfn .tools/ask "$Q/ask"
cp "$here/HOWTO.md" "$Q/.HOWTO.new" && mv "$Q/.HOWTO.new" "$Q/HOWTO.md"
