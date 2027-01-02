#!/bin/bash
# Online-Test: startet einen Host und zwei Mitspieler. Aufruf: net_test.sh <godot-binary>
G=${1:-godot}; here=$(cd "$(dirname "$0")" && pwd); tmp=$(mktemp -d); port=${PORT:-7791}
run() { XDG_DATA_HOME=$tmp/$1 timeout 110 "$G" --headless --path "$here/../../Godot" --script "$here/net_test.gd" -- --role=$1 --port=$port "${@:2}" >"$tmp/$1.log" 2>&1; }
run host --host --hero=Kai & h=$!
sleep 3
run c1 --join=127.0.0.1 --hero=Yuna & a=$!
sleep 1.5
run c2 --join=127.0.0.1 --hero=Ren & b=$!
rc=0; for p in $h $a $b; do wait $p || rc=1; done
grep -hE "^(host|c1|c2) |SCRIPT ERROR|^ERROR" -A1 "$tmp"/*.log | grep -vE "^--|^NET"
rm -rf "$tmp"; exit $rc
