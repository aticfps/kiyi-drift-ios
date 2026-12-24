# bash cek.sh OLD|NEW OUT.png VAR=..  (OLD: the repository, NEW: v5/oyun)
S=/tmp/claude-0/s/988608902158/scratchpad; D=$S/v5/oyun; Y=1; [ $1 = OLD ] && D=/home/user/kiyi-drift-ios && Y=0; o=$2; shift 2; cd $D
X=$(mktemp -d $S/xr.XXXX)
eval "$(printf "%s\n" "$@" | grep -E "^(BETIK|BOY)=")"
env YENI=$Y "$@" OUT=$S/v5/$o XDG_DATA_HOME=$X timeout 170 xvfb-run -a -s "-screen 0 2400x1200x24" $S/Godot_v4.8-stable_linux.x86_64 --rendering-driver opengl3 --audio-driver Dummy --path . --resolution ${BOY:-1936x968} --script $S/v5/${BETIK:-sergi}.gd 2>&1 | grep -E "ERROR|gd:|gdshader|^OUT" | head -9; rm -rf $X
