# bash dort.sh OUT "W tag n [VAR..]" x4
cd /tmp/claude-0/s/988608902158/scratchpad/v8; o=$1; shift; i=0
for q in "$@"; do set -- $q; w=$1; t=$2; n=$3; shift 3; bash yer.sh $w $t $n d_$i.png "$@" & i=$((i+1)); done; wait
/usr/local/bin/python3 - $o $i <<'P'
import sys
from PIL import Image
im=[Image.open('d_%d.png'%k).convert('RGB') for k in range(int(sys.argv[2]))]
w,h=im[0].size;o=Image.new('RGB',(w*2,h*((len(im)+1)//2)))
for i,m in enumerate(im):o.paste(m,(i%2*w,i//2*h))
o.save(sys.argv[1])
P
