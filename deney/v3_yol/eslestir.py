# eslestir.py OUT title old new caption_old caption_new [old new ..]
import sys
from PIL import Image,ImageDraw,ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
f=ImageFont.truetype(F,26);s=ImageFont.truetype(F,20)
out,title,*r=sys.argv[1:]
rows=[r[i:i+4] for i in range(0,len(r),4)]
w,h=960,480;H=64+len(rows)*(h+8)
o=Image.new('RGB',(w*2+8,H),(15,16,20));d=ImageDraw.Draw(o);d.text((20,16),title,font=f,fill=(240,232,214))
for k,(a,b,ca,cb) in enumerate(rows):
    y=64+k*(h+8)
    for x,p,c in((0,a,ca),(w+8,b,cb)):
        o.paste(Image.open(p).convert('RGB').resize((w,h)),(x,y))
        t=d.textlength(c,font=s);d.rectangle((x+10,y+10,x+26+t,y+42),fill=(15,16,20));d.text((x+18,y+14),c,font=s,fill=(240,232,214))
o.save(out)
