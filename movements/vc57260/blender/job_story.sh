#!/bin/bash
#SBATCH -p htc -q public -x scg026,scg020 -c 4 --mem=24G --gres=gpu:1 -t 0-00:25
# sbatch job_story.sh SRC OUT SAMPLES FRAMES   (FRAMES: a:b half-open, or a list 1,2,3; existing frames are skipped)
/packages/apps/blender/5.1.1/blender -b --python-exit-code 1 -P $1/film_story.py -- $2 GPU $3 $4 2>&1 | grep --line-buffered -E 'FRAME|BUILT|Error|Traceback|File |line|SystemExit'
exit ${PIPESTATUS[0]}
