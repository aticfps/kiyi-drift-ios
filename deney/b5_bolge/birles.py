import subprocess,sys
from PIL import Image,ImageDraw,ImageFont
import glob
F=sys.argv[2]  # a bold font
f1=ImageFont.truetype(F,26);f2=ImageFont.truetype(F,30)
SC=[('f1','Kola nişan: balta',150,0),('f2','Bacağa nişan: piyade tüfeği',210,0),('f3','Başa nişan: tırpan',170,0),('f4','Nişan düğmesi: bacaklar',190,1)]
W,H=960,1180
def frame(s,title,k,full):
    im=Image.new('RGB',(W,H),(14,14,16));d=ImageDraw.Draw(im)
    d.text((W/2,36),title,font=f2,fill=(240,190,90),anchor='mm')
    for j,(x,t) in enumerate((('e','ESKİ'),('y','YENİ'))):
        p=Image.open(f'{s}{x}/0/{k:04d}.jpg').convert('RGB')
        y=72+j*554
        if full:p=p.resize((960,345),Image.LANCZOS);y+=100
        else:p=p.crop((240,0,1040,460)).resize((960,552),Image.NEAREST if 0 else Image.LANCZOS)
        im.paste(p,(0,y));d.rectangle((10,y+p.height-46,110,y+p.height-10),fill=(0,0,0));d.text((60,y+p.height-28),t,font=f1,fill=(255,255,255),anchor='mm')
    return im
def write(out,scs):
    p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','30','-i','-','-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=subprocess.PIPE)
    for s,t,n,full in scs:
        for k in range(n):p.stdin.write(frame(s,t,k,full).tobytes())
    p.stdin.close();p.wait()
i=int(sys.argv[1])
write(f'sohbet/s{i}.mp4',[SC[i]])
