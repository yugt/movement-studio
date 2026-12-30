#!/bin/bash
#SBATCH -p htc -q public -c 4 --mem=12G -t 0-00:20 -J sc
S=${VC_WORK:?}/sc; T=$(mktemp -d /tmp/scXXXX); export APPTAINER_CACHEDIR=$T/cache APPTAINER_TMPDIR=$T/tmp; mkdir -p $T/cache $T/tmp $T/out; cd $T
[ -f $S/sc2.sif ] || { apptainer build --fakeroot $T/sc.sif $S/sc.def > $S/build2.log 2>&1; echo "BUILD EXIT $?"; cp $T/sc.sif $S/sc2.sif; }
sed "s#OUTDIR#OUTDIR#" $S/clips.scd > $T/clips.scd; export APPTAINERENV_OUTDIR=$T/out APPTAINERENV_QT_QPA_PLATFORM=offscreen APPTAINERENV_HOME=$T
timeout 240 apptainer exec -B $T $S/sc2.sif sclang $T/clips.scd < /dev/null 2>&1 | tail -40
mkdir -p $S/clips; cp $T/out/*.wav $S/clips/; ls -la $S/clips; echo SCDONE
