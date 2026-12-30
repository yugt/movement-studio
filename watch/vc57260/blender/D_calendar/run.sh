#!/bin/sh
cd "$(dirname "$0")" && timeout 100 python3 gen_shapes.py | grep -v '^c\?feet' ; cd .. && timeout 200 python3 check.py D_calendar 2>&1 | head -60
