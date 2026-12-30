#!/bin/bash
# sbatch job.sh SRC OUT SAMPLES FRAMES
/packages/apps/blender/5.1.1/blender -b --python-exit-code 1 -P $1/film.py -- $2 GPU $3 $4 2>&1 | grep --line-buffered -E 'FRAME|BUILT|Error|line|SystemExit'
