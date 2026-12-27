#!/bin/sh
# tests/sheet.sh out.png level time [level time ...]  -> contact sheet
o=$1; shift; d=$(mktemp -d); a=""; f=""; n=0
while [ $# -gt 1 ]; do a="$a $1 $2 $d/$n.png"; f="$f -i $d/$n.png"; n=$((n+1)); shift 2; done
"$(dirname "$0")/gd.sh" tests/shot_view.gd $a | grep -E "ERROR|at:" | head -20
ffmpeg -y -loglevel error $f -filter_complex "hstack=$n,scale=2000:-1" "$o"
