# bash cek.sh BETIK SIZE VAR=.. : runs a script of v10 in the copy with a screen
S=/tmp/claude-0/s/988608902158/scratchpad; cd ${YER:-$S/v10/oyun}; b=$1; r=$2; shift 2; X=$(mktemp -d $S/xr.XXXX)
env DIR=$S/v10/a "$@" XDG_DATA_HOME=$X timeout ${SURE:-105} xvfb-run -a -s "-screen 0 2400x1200x24" $S/Godot_v4.8-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --path . --resolution $r --script $S/v10/$b.gd 2>&1 | grep -E "ERROR|gd:|gdshader|^OUT" | head -${N:-12}; rm -rf $X
