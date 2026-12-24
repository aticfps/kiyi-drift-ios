import subprocess,sys
from PIL import Image,ImageDraw,ImageFont
V='/tmp/claude-0/s/988608902158/scratchpad/v3/'
import glob
F=[f for f in glob.glob('/usr/share/fonts/**/*Bold*.ttf',recursive=True) if 'DejaVuSans-Bold' in f or 'LiberationSans-Bold' in f][0]
b=ImageFont.truetype(F,34);m=ImageFont.truetype(F,26);W,H=1280,480
def plate(title,sub):
    im=Image.new('RGB',(1280,720),(18,19,22));d=ImageDraw.Draw(im)
    d.text((640,40),title,font=b,fill=(240,235,220),anchor='mm');d.text((640,84),sub,font=m,fill=(160,160,155),anchor='mm')
    for x,t,c in [(275,'ESKİ',(200,190,170)),(640,'ŞİMDİKİ',(230,140,110)),(1035,'YENİ ÖNERİ',(140,215,140))]:
        d.text((x,672),t,font=m,fill=c,anchor='mm')
    return im
out=sys.argv[1];jobs=[]
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','1280x720','-r','60','-i','-','-c:v','libx264','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart',out],stdin=subprocess.PIPE)
for n,t in [('t1','DÜZ YOLDA YÜRÜYÜŞ'),('t2','YOKUŞ YUKARI'),('t3','YOKUŞ AŞAĞI'),('t4','KOŞU')]:
    raw=open(V+n+'.rgb','rb').read();c=len(raw)//(W*H*3)
    for sub,rep,upto in [('normal hız',1,c),('3 kat yavaş',3,c//3)]:
        base=plate(t,sub)
        for i in range(upto):
            im=base.copy();im.paste(Image.frombytes('RGB',(W,H),raw[i*W*H*3:(i+1)*W*H*3]).crop((320,105,960,365)).resize((1280,520),0),(0,110));q=im.tobytes()
            for _ in range(rep):p.stdin.write(q)
p.stdin.close();p.wait()
