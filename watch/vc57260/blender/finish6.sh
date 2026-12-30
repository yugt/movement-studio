#!/bin/bash
# wait for 480 frames, burn captions, encode
R=${VC_WORK:?set VC_WORK to a scratch folder}; H=$(cd $(dirname $0); pwd); X=$H/../../exports/whole-watch-480p.mp4; module load ffmpeg-6.0-gcc-12.1.0 2>/dev/null
for i in $(seq 260); do n=$(ls $R/w6f 2>/dev/null | grep -c '^f....\.png'); [ $n -ge 855 ] && break; [ $(squeue -h -u $USER -n watch-w6 | wc -l) = 0 ] && sleep 5 && break; sleep 5; done
n=$(ls $R/w6f | grep -c '^f....\.png'); echo frames $n; [ $n -ge 855 ] || exit 1; sleep 2
/usr/bin/python3 $H/captions.py $R/w6f - $R/w6c 1 428 & /usr/bin/python3 $H/captions.py $R/w6f - $R/w6c 428 856 & wait
ffmpeg -v error -y -framerate 30 -i $R/w6c/f%04d.png -vf "scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" -c:v libx264 -crf 18 -colorspace bt709 -color_primaries bt709 -color_trc bt709 -movflags +faststart $X && ffprobe -v error -count_packets -show_entries stream=width,height,r_frame_rate,nb_read_packets:format=duration,size -of csv=p=0 $X
