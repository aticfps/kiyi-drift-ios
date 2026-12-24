# bash kars.sh NAME VAR=..: one comparison take -> v3/NAME.rgb (1280x480)
S=/tmp/claude-0/s/988608902158/scratchpad; cd $S/v3/oyun; n=$1; shift
env SATIR=106 BOYUT=4.1 SN=3 EGIM=0 HIZ=2 "$@" OUT=$S/v3/$n.rgb XDG_DATA_HOME=$(mktemp -d $S/xr.XXXX) timeout 170 xvfb-run -a -s "-screen 0 2000x1000x24" $S/Godot_v4.8-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --path . --resolution 1280x480 --script res://kars.gd 2>&1 | grep -E "ERROR|at: .*gd|^OUT|\.gd:" | head -12
ls -la $S/v3/$n.rgb
