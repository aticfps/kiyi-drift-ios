# pano2.py OUT "başlık" genişlik sütun "yazı|dosya" ...
import sys
from PIL import Image,ImageDraw,ImageFont
o,title,W,c,*f=sys.argv[1:];W=int(W);c=int(c)
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
im=[(x.split('|')[0],Image.open(x.split('|')[1]).convert('RGB')) for x in f]
g=14;w=(W-g*(c+1))//c;h=im[0][1].height*w//im[0][1].width;rows=(len(im)+c-1)//c
p=Image.new('RGB',(W,64+rows*(h+44)+g),(9,14,17));d=ImageDraw.Draw(p)
d.text((g,18),title,font=ImageFont.truetype(F,26),fill=(242,180,92))
for i,(t,m) in enumerate(im):
    x=g+i%c*(w+g);y=64+i//c*(h+44)
    d.text((x,y+4),t,font=ImageFont.truetype(F,18),fill=(220,214,198));p.paste(m.resize((w,h),Image.LANCZOS),(x,y+32))
p.save(o)
