#!/bin/bash
# full contact solve at 19 times: every hour 1-12, every quarter 0-3, every minute step 0-14, and just before / after the quarter and hour changes.  all_times.sh OUTDIR [TIME ...]
cd "$(dirname "$0")/.."; PY=${PY:-python3}; O=$1; shift; mkdir -p $O
T="1:0.5 2:16.5 3:32.5 4:48.5 5:4.5 6:20.5 7:36.5 8:52.5 9:8.5 10:24.5 11:40.5 12:56.5 1:12.5 7:28.5 12:59.5 3:59.95 4:00.1 3:45.05 1:00.1"
[ $# -gt 0 ] && T="$*"
printf '%s\n' $T | xargs -P2 -I{} sh -c "STRIKE_TIME={} STRIKE_FAST=1.6 $PY B_strike/strike_kin.py > $O/r_{}.txt"
for t in $T; do echo "$t $(tail -1 $O/r_$t.txt) $(grep -o 'struck [0-9]* expected [0-9]*' $O/r_$t.txt | awk '{printf "%s/%s ",$2,$4}')"; done
