#!/bin/bash
# sbatch job_strike.sh SRC OUT SAMPLES FRAMES
/packages/apps/blender/5.1.1/blender -b --python-exit-code 1 -P $1/film_strike.py -- $2 GPU $3 $4 2>&1 | grep --line-buffered -E 'FRAME|BUILT|Error|line|SystemExit'
