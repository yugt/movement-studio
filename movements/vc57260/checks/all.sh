#!/bin/bash
#SBATCH -p htc -q public -c 12 --mem=48G -t 0-00:12 -J checks
cd "${1:?}" && export BLENDER="${BLENDER:-/packages/apps/blender/5.1.1/blender}" PATH=$HOME/.local/bin:$PATH && node checks/all.mjs -j 12
