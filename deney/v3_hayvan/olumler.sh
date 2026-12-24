S=/tmp/claude-0/s/988608902158/scratchpad; cd $S/v7/oyun; i=0; rm -f $S/v7/olum/*.dat
for k in 0,0.1,1 2,2.1,3 8,9,10 6,6.1,11 12,12.1,13 13.1,4,5 5.1,7,7.1; do i=$((i+1)); [ $i = 5 ] && wait; KIM=$k OUT=$S/v7/olum/$i.dat timeout 150 $S/Godot_v4.8-stable_linux.x86_64 --headless --path . --fixed-fps 60 --script $S/v7/olum.gd 2>&1 | grep -E "OUT|ERROR|gd:" | head -14 & done; wait
