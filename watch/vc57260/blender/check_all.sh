#!/bin/bash
# every acceptance check, one process at a time (about 15 min in all).  check_all.sh [--fast | --selftest] [name ...]
#   names: check toothcheck pathcheck selfcheck read_all strike_clash fits escapement motion bearings drives mesh materials finish dial
#   --fast: everything except read_all and strike_clash.  --selftest: each modules/checks script (and pathcheck) on synthetic cases.
# A check passes only if it exits 0 and says PASS. In modules/checks only FAIL lines fail; REVIEW lines are for a human. Exit status 0 = everything passed.
cd "$(dirname "$0")" || exit 2; PY=${PY:-python3}; BL=${BL:-/packages/apps/blender/5.1.1/blender}; RN=${RN:-16}
[[ $RN =~ ^[1-9][0-9]*$ ]] || { echo "RN must be an integer >= 1, got '$RN'"; exit 2; }
GEOM=(fits escapement bearings drives dial); BLEND=(motion mesh materials finish)
FAST=(check toothcheck pathcheck selfcheck "${GEOM[@]}" "${BLEND[@]}"); MODE=run
case $1 in
  --fast)     shift; [ $# -gt 0 ] || set -- "${FAST[@]}" ;;
  --selftest) shift; MODE=self; [ $# -gt 0 ] || set -- pathcheck "${GEOM[@]}" "${BLEND[@]}" ;;
  *)          [ $# -gt 0 ] || set -- "${FAST[@]}" read_all strike_clash ;;
esac
OUT=; one() { local word=$1 rc; shift; OUT=$("$@" 2>&1); rc=$?; printf '%s\n' "$OUT"; [ $rc -eq 0 ] && printf '%s\n' "$OUT" | grep -E "^(.* )?$word (PASS|FAIL)" | tail -1 | grep -q "$word PASS"; }
py() { "$PY" -B "$@"; }
bl() { "$BL" -b --factory-startup --python-exit-code 3 -P "$1" -- "${@:2}"; }
SUM=(); ALL=0; NF=0; NR_=0
for c in "$@"; do
  echo "== $c"; ok=0; all=; flag=(); [ $MODE = self ] && flag=(--selftest)
  if [[ " ${GEOM[*]} " == *" $c "* ]]; then one RESULT py "checks/$c.py" "${flag[@]}" || ok=1; all=$OUT
  elif [[ " ${BLEND[*]} " == *" $c "* ]]; then one RESULT bl "checks/$c.py" "${flag[@]}" || ok=1; all=$OUT
  elif [ $MODE = self ] && [ $c != pathcheck ]; then echo "no selftest for $c"; ok=1
  else case $c in
    check)        one RESULT py check.py A_movement B_strike C_chrono D_calendar E_case T_tourbillon || ok=1; all=$OUT ;;
    toothcheck)   one TEETH py toothcheck.py || ok=1; all=$OUT ;;
    pathcheck)    one PATH py pathcheck.py "${flag[@]}" || ok=1; all=$OUT ;;
    selfcheck)    one RESULT py T_tourbillon/selfcheck.py || ok=1; all=$OUT ;;
    read_all)     shards=0
                  for ((i = 0; i < RN; i++)); do
                    one READ py B_strike/read_all.py $i $RN || ok=1; all+=$OUT$'\n'
                    printf '%s\n' "$OUT" | grep -q "^part $i of $RN " && shards=$((shards+1))
                  done
                  echo "read_all shards reported: $shards of $RN"; [ $shards -eq $RN ] || ok=1 ;;
    strike_clash) one RESULT py B_strike/strike_clash.py || ok=1; all=$OUT ;;
    *)            echo "unknown check $c"; ok=1 ;;
  esac; fi
  f=$(printf '%s\n' "$all" | grep -cE '^(FAIL|BLOCKED|CUT|DRIVE|MOTION|CLASH|COLLISION|FLOATING|KEEP-OUT|BOUNDARY|MESH) '); r=$(printf '%s\n' "$all" | grep -c '^REVIEW ')
  [ $ok -ne 0 ] && [ $f -eq 0 ] && f=1
  NF=$((NF+f)); NR_=$((NR_+r))
  if [ $ok -eq 0 ]; then SUM+=("PASS $c  (fail $f, review $r)"); else SUM+=("FAIL $c  (fail $f, review $r)"); ALL=1; fi
done
echo "== summary"; printf '%s\n' "${SUM[@]}"
np=$(printf '%s\n' "${SUM[@]}" | grep -c '^PASS'); echo "checks: $np PASS, $((${#SUM[@]}-np)) FAIL | lines: $NF FAIL, $NR_ REVIEW"
[ $ALL -eq 0 ] && echo "ALL PASS" || echo "ALL FAIL"
exit $ALL
