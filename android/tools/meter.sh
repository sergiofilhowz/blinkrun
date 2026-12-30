#!/bin/bash
# meter.sh LABEL command...: the time, the CPU and the peak of memory of all that the command starts (a cgroup of its own; needs a systemd user session)
L=$1; shift; U=kova-meter-$$-$RANDOM
S=$(date +%s.%N)
systemd-run --user --scope --quiet --unit=$U -p MemoryAccounting=yes -p MemoryMax=${MAX:-8G} bash -c '"$@"; r=$?; g=/sys/fs/cgroup$(cut -d: -f3 /proc/self/cgroup); echo "METER cpu_us=$(awk "/usage_usec/{print \$2}" $g/cpu.stat) peak=$(cat $g/memory.peak) anon_now=$(awk "/^anon /{print \$2}" $g/memory.stat)" >&2; exit $r' _ "$@" 2> >(tee /tmp/$U.err >&2)
R=$?; E=$(date +%s.%N); sleep 0.1
awk -v l="$L" -v s=$S -v e=$E -v r=$R '/^METER/{split($2,c,"=");split($3,p,"=");printf "%s: %.1f s, %.1f s of CPU, peak %.0f MB (with the cache of files), exit %d\n", l, e-s, c[2]/1e6, p[2]/1048576, r}' /tmp/$U.err; rm -f /tmp/$U.err
exit $R
