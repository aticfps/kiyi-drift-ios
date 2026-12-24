from PIL import Image,ImageDraw,ImageFont
import subprocess
F=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',34);f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',24)
O=(235,150,120);N=(150,220,150);G=(150,200,235)
def board(out,rows):
    im=Image.new('RGB',(1936,sum(64+b[3]-b[1] for _,_,b,_ in rows)),(18,19,22));d=ImageDraw.Draw(im);y=0
    for t,n,b,c in rows:
        d.text((28,y+32),t,font=F,fill=c,anchor='lm');y+=64
        p=Image.open(n).convert('RGB').crop(b)
        im.paste(p,(0,y));y+=b[3]-b[1]
    im.save(out)
B=(0,210,1936,810)
board('1_insan_tipleri.png',[('ŞİMDİKİ','a0.png',B,O),('ÖNERİ','a1.png',B,N),('ÖNERİ + İNCE PİKSEL (seçenek)','a2.png',B,G)])
board('2_giysiler.png',[('ŞİMDİKİ','b0.png',B,O),('ÖNERİ','b1.png',B,N)])
def wide(n):
    p=Image.open(n).convert('RGB').crop((400,200,1368,684));p=p.resize((1936,968),0).crop((0,60,1936,700));p.save('w_'+n);return 'w_'+n
W=(0,0,1936,640)
board('3_oyun_uzakligi.png',[('OYUNUN GERÇEK UZAKLIĞI (2 kat büyütülmüş): ŞİMDİKİ',wide('g0.png'),W,O),('ÖNERİ',wide('g1.png'),W,N),('ÖNERİ + İNCE PİKSEL (seçenek)',wide('g2.png'),W,G)])
w,h=968,400
p=subprocess.Popen(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','rgb24','-s','968x1320','-r','30','-i','-','-c:v','libx264','-crf','17','-pix_fmt','yuv420p','-movflags','+faststart','4_yuruyen_insanlar.mp4'],stdin=subprocess.PIPE)
base=Image.new('RGB',(968,1320),(18,19,22));d=ImageDraw.Draw(base)
for r,(t,c) in enumerate([('ŞİMDİKİ',O),('ÖNERİ',N),('ÖNERİ + İNCE PİKSEL (seçenek)',G)]):d.text((16,440*r+20),t,font=f,fill=c,anchor='lm')
fs=[open(n+'.rgb','rb') for n in ['t0','t1','t2']]
for i in range(300):
    im=base.copy()
    for r,q in enumerate(fs):im.paste(Image.frombytes('RGB',(968,484),q.read(968*484*3)).crop((0,20,968,420)),(0,440*r+40))
    p.stdin.write(im.tobytes())
p.stdin.close();print(p.wait())
