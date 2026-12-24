# four close pictures at once: bash coklu.sh ISIM "KIM1|KIM2|.." EN
cd /tmp/claude-0/s/988608902158/scratchpad/v7; IFS='|' read -ra K <<< "$2"; i=0
for k in "${K[@]}"; do i=$((i+1)); BOY=${B:-1200x600} BETIK=${BT:-sira} bash cek.sh YENI $1$i.png "KIM=$k" EN=$3 BETIK=${BT:-sira} BOY=${B:-1200x600} & done; wait
python3 -I - $1 $i <<'P'
import sys
from PIL import Image
n=int(sys.argv[2]);im=[Image.open('/tmp/claude-0/s/988608902158/scratchpad/v7/%s%d.png'%(sys.argv[1],i+1)).convert('RGB') for i in range(n)]
w,h=im[0].size;c=2 if n>1 else 1;o=Image.new('RGB',(w*c,h*((n+c-1)//c)))
for i,m in enumerate(im):o.paste(m,(w*(i%c),h*(i//c)))
o.save('/tmp/claude-0/s/988608902158/scratchpad/v7/%s.png'%sys.argv[1])
P
