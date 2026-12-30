#!/bin/bash
#SBATCH -p htc -q public -c 4 --mem=24G -t 0-00:12 -J export
cd "${1:?}" && "${BLENDER:-/packages/apps/blender/5.1.1/blender}" -b --factory-startup --python-exit-code 3 -P tools/export.py 2>&1 | grep -v "^Info\|^Read" | cut -c1-300
