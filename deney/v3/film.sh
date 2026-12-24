# film.sh NAME EGIM KIP: the same take from the game before and now, side by side in time
S=/tmp/claude-0/s/988608902158/scratchpad; cd $S/v4
for w in eski yeni; do d=/home/user/kiyi-drift-ios; [ $w = eski ] && d=$S/v4/tam
( env SATIR=${SATIR:-106} BOYUT=${BOYUT:-4.1} EGIM=$2 KIP="$3" OUT=$S/v4/$1_$w.rgb XDG_DATA_HOME=$(mktemp -d $S/xr.XXXX) timeout 170 xvfb-run -a -s "-screen 0 2000x1000x24" $S/Godot_v4.8-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --path $d --resolution 640x480 --script $S/v4/film.gd 2>&1 | grep -E "ERROR|at: .*gd|^OUT|\.gd:" | head -6 | sed "s/^/$1 $w /" ) & done; wait
