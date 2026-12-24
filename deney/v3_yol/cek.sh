# bash cek.sh OYUN|YENI OUT.png VAR=..
S=/tmp/claude-0/s/988608902158/scratchpad; D=$S/v8/oyun; [ $1 = OYUN ] && D=/home/user/kiyi-drift-ios; o=$2; shift 2; cd $D
X=$(mktemp -d $S/xr.XXXX); eval "$(printf "%s\n" "$@" | grep -E "^(BETIK|BOY)=")"
env "$@" OUT=$S/v8/$o XDG_DATA_HOME=$X timeout ${SURE:-100} xvfb-run -a -s "-screen 0 2400x1200x24" $S/Godot_v4.8-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --path . --resolution ${BOY:-960x480} --script $S/v8/${BETIK:-resim}.gd 2>&1 | grep -E "ERROR|gd:|gdshader|^OUT|error" | head -12; rm -rf $X
