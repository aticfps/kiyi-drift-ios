# bash yer.sh NEW? tag n out extra..
S=/tmp/claude-0/s/988608902158/scratchpad; read _ _ x z _ < <(grep "^$2 $3 " $S/v8/yerler.txt); w=$1; o=$4; shift 4
bash $S/v8/cek.sh $w $o X=$x Z=$z "$@"
