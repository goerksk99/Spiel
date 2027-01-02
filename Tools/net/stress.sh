#!/bin/bash
# Belastungstest mit vielen echten Mitspielern. Aufruf: stress.sh <godot-binary> [Anzahl 1-11] [Sekunden]
G=${1:-godot}; n=${2:-5}; secs=${3:-15}; here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d); port=${PORT:-7795}
run() { XDG_DATA_HOME=$tmp/$1 timeout 110 "$G" --headless --path "$here/../../Godot" --script "$here/stress.gd" -- --role=$1 --port=$port --clients=$n --seconds=$secs "${@:2}" >"$tmp/$1.log" 2>&1; }
run host --host & pids=$!
sleep 3
for i in $(seq "$n"); do run "c$i" --join=127.0.0.1 & pids="$pids $!"; sleep 0.5; done
rc=0; for p in $pids; do wait $p || rc=1; done
grep -hE "^STRESS|SCRIPT ERROR" -A1 "$tmp"/*.log | grep -E "STRESS|ERROR"
rm -rf "$tmp"; exit $rc
