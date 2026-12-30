#!/bin/bash
# all story checks: one Blender per shot, in parallel on one Slurm node. usage: bash chk_story.sh [shot id ...]   (a missing result counts as FAIL)
#SBATCH -p htc -q public -c 16 --mem=48G -t 0-00:20 -J chkS
W=${W:-${VC_WORK:?set VC_WORK to a scratch folder}/r6/F}; L=$W/chk_story; BL=/packages/apps/blender/5.1.1/blender
if [ -z "$SLURM_JOB_ID" ] || [ "$SLURM_JOB_NAME" != chkS ]; then
  [ -f $W/src/story.json ] && [ -f $W/src/film_story.py ] || { echo "FAIL story (src/story.json or src/film_story.py missing)"; exit 1; }
  rm -rf $L; mkdir -p $L
  sbatch --wait -o $L/job.log ${VC_WORK:?set VC_WORK to a scratch folder}/r6/chk_story.sh "$@" >/dev/null || true
  cat $L/summary.txt 2>/dev/null || { echo "FAIL story (job produced no summary, see $L/job.log)"; exit 1; }
  grep -q '^STORY PASS' $L/summary.txt; exit
fi
export OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 PYTHONDONTWRITEBYTECODE=1
ids=("$@"); [ ${#ids[@]} -gt 0 ] || mapfile -t ids < <(python3 -c "import json;[print(s['id']) for s in json.load(open('$W/src/story.json'))['shots']]")
run="$BL -b --factory-startup --python-exit-code 1 -t 1 -P $W/src/checks/story.py --"
printf '%s\n' selftest "${ids[@]}" | RUN="$run" L="$L" xargs -P 14 -d '\n' -I{} bash -c 'a=$1; [ "$a" = selftest ] && a=--selftest; $RUN "$a" > "$L/$1.log" 2>&1' _ {}
{ bad=0
  for i in selftest "${ids[@]}"; do
    grep -E '^(FAIL|REVIEW) ' "$L/$i.log"
    if grep -q "^RESULT $i PASS" "$L/$i.log"; then :; else bad=$((bad+1)); grep -q "^RESULT $i FAIL" "$L/$i.log" || echo "FAIL $i (no result, see "$L/$i.log")"; fi
  done
  [ $bad -eq 0 ] && echo "STORY PASS (${#ids[@]} shots + selftest)" || echo "STORY FAIL ($bad of $((${#ids[@]}+1)) parts)"
} > $L/summary.txt
