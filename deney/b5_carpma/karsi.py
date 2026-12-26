import subprocess,os
from PIL import Image,ImageDraw,ImageFont
import sys
S=sys.argv[1] if len(sys.argv)>1 else './'
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22) if os.path.exists('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf') else ImageFont.load_default(22)
def frames(d):
    p=S+d+'/0/';return [p+f for f in sorted(os.listdir(p)) if f.endswith('.jpg')]
def mid(a):return a.crop((a.width//2-320,0,a.width//2+320,460)) if a.width>700 else a
def side(k,start,title,slow=2):
    a=frames('e%d'%k)[start:];b=frames('n%d'%k)[start:]
    t=S+'cift%d'%k;os.makedirs(t,exist_ok=True)
    for f in os.listdir(t):os.remove(t+'/'+f)
    for i in range(min(len(a),len(b))):
        x=mid(Image.open(a[i]));y=mid(Image.open(b[i]));w,h=x.size
        o=Image.new('RGB',(w*2+8,h+44),(14,15,16));o.paste(x,(0,44));o.paste(y,(w+8,44))
        d=ImageDraw.Draw(o);d.text((12,9),'ESKİ',(170,170,165),F);d.text((w+20,9),'YENİ',(236,160,90),F);d.text((w-12,9),title,(120,122,120),F,anchor='ra')
        o.save(t+'/%04d.png'%i)
    out=S+'sayfa/%d.mp4'%k
    subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-framerate',str(30/slow if slow!=1 else 30),'-i',t+'/%04d.png','-vf','pad=ceil(iw/2)*2:ceil(ih/2)*2','-r','30','-c:v','libx264','-pix_fmt','yuv420p','-crf','23','-movflags','+faststart',out],check=True)
    return out
def sheet(k,ks):
    o=Image.new('RGB',(len(ks)*480,2*345))
    for j,d in enumerate('en'):
        f=frames(d+str(k))
        for i,q in enumerate(ks):o.paste(Image.open(f[min(q,len(f)-1)]).resize((480,345)),(i*480,j*345))
    o.save(S+'s%d.png'%k)
