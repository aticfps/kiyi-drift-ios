import sys
from PIL import Image,ImageDraw,ImageFont
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
f=ImageFont.truetype(F,26);s=ImageFont.truetype(F,20)
out,title,*r=sys.argv[1:]
t=[r[i:i+2] for i in range(0,len(r),2)];w,h=960,480
o=Image.new('RGB',(w*2+8,64+(len(t)+1)//2*(h+8)),(15,16,20));d=ImageDraw.Draw(o);d.text((20,16),title,font=f,fill=(240,232,214))
for k,(p,c) in enumerate(t):
    x=k%2*(w+8);y=64+k//2*(h+8);o.paste(Image.open(p).convert('RGB').resize((w,h)),(x,y))
    l=d.textlength(c,font=s);d.rectangle((x+10,y+10,x+26+l,y+42),fill=(15,16,20));d.text((x+18,y+14),c,font=s,fill=(240,232,214))
o.save(out)
