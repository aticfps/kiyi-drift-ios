# bash cekim.sh OYUN|YENI DIZIN KIM EN PLAN [VAR=..]
cd /tmp/claude-0/s/988608902158/scratchpad/v7; rm -rf f/$2; mkdir -p f/$2; m=$1; d=$2; k=$3; e=$4; p=$5; shift 5
SURE=580 bash cek.sh $m x BETIK=film BOY=640x360 KIM=$k EN=$e PLAN=$p DIZIN=$PWD/f/$d "$@" > f/$d.txt 2>&1
