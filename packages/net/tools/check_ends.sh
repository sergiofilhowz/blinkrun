#!/bin/bash
# check_ends.sh [-v]: how an answer ends when its connection does, in plain and with TLS 1.3 and 1.2, with and without a word before:
# our pool (`cmd/get`) beside Chromium. Needs `kova build`, docker, openssl.
D=$(cd "$(dirname "$0")" && pwd); R=$(cd "$D/../../.." && pwd); PW=${PLAYWRIGHT_CORE:-$R/.suites/playwright-core}; T=$(mktemp -d /var/tmp/net-ends.XXXX)
P=${PORT:-18740}; S=$((P + 1))
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$T/k.pem" -out "$T/c.pem" -days 2 -subj /CN=ends 2>/dev/null
all=(); for body in until length chunks whole head line none warm; do for end in notify fin cut reset; do
  [ $end = notify -o $end = cut ] || all+=("http://127.0.0.1:$P/$body/$end")
  all+=("https://127.0.0.1:$S/$body/$end" "https://127.0.0.1:$((S + 1))/$body/$end")
done; done; for where in value name reason; do all+=("http://127.0.0.1:$P/nul-$where/fin"); done; all+=("https://127.0.0.1:$((S + 2))/shut")
python3 "$D/ends/server.py" $P $S "$T/c.pem" "$T/k.pem" > "$T/asked-ours.txt" & server=$!
trap 'kill $server 2>/dev/null; rm -rf "$T"' EXIT
until grep -q ready "$T/asked-ours.txt"; do sleep 0.1; done
for a in "${all[@]}"; do
  again=(); [[ $a = */warm/* ]] && again=(-w 400 "$a")
  got=$(ulimit -v 4000000; "$D/../kova-out/dev/get" -k -s "$a" "${again[@]}" 2>&1 | tr '\n' ' '); echo "$a ${got% }"
done > "$T/ours.txt"
docker run --rm --init --network none --memory 3g --shm-size 256m -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$PW:/pw/node_modules/playwright-core:ro" -v "$D/ends:/ends:ro" -v "$T:/keys" \
  mcr.microsoft.com/playwright:v1.58.2-noble bash -c "python3 /ends/server.py $P $S /keys/c.pem /keys/k.pem > /keys/asked-chromium.txt & until grep -q ready /keys/asked-chromium.txt; do sleep 0.1; done; node /ends/chromium.mjs http://127.0.0.1:$P/ ${all[*]}" > "$T/chromium.txt"
[ "$1" = -v ] && paste -d '|' "$T/chromium.txt" <(cut -d' ' -f2- "$T/ours.txt") | sed "s#127.0.0.1:$P##; s#127.0.0.1:$S#1.3#; s#127.0.0.1:$((S + 1))#1.2#" | column -t -s '|'
python3 -I - "$T" <<'PY'
import collections, sys
read = lambda name: dict(line.rstrip("\n").split(" ", 1) for line in open(f"{sys.argv[1]}/{name}.txt") if "://" in line)
ours, theirs = read("ours"), read("chromium")
wrong = [a for a in theirs if sorted(ours.get(a, '').split()) != sorted(theirs[a].split())]
for a in wrong:
    print(f"{a}\n  chromium {theirs[a]}\n  ours     {ours.get(a)}")
print(f"{len(theirs) - len(wrong)} of {len(theirs)} ends as in Chromium")
count = lambda way: collections.Counter(line for line in open(f"{sys.argv[1]}/asked-{way}.txt") if line.count("/") > 1)
print("asked as often:", count("ours") == count("chromium"), dict(count("ours") - count("chromium")), dict(count("chromium") - count("ours")))
sys.exit(bool(wrong))
PY
