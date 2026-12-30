#!/bin/bash
#SBATCH -p htc -q public -c 40 --mem=80G -t 0-00:15 -J cad
cd "${1:?}" && CADLOG=${CADLOG:-} PYTHONPATH=cad build/cadvenv/bin/python -B cad/check.py "${@:2}"
