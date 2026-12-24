import re,json
from PIL import Image,ImageDraw,ImageFont
t=open('oyun/life/feats.gd').read()
A=[json.loads('['+m+']') for m in re.findall(r'^\t\[("[a-z]+","[a-z]+",.*?)\]\]?,?$',t,re.M)]
assert len(A)==50,len(A)
G={"way":"KEŞİF","live":"HAYATTA KALMA","car":"ARAÇ","build":"İNŞAAT","dead":"ÖLÜLER","rare":"NADİR OLAYLAR","story":"HİKÂYE"}
F='/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf';f=lambda n,b='-Bold':ImageFont.truetype(F%b,n)
sh=Image.open('oyun/art/feats.png').convert('RGBA');T=[(127,148,155),(217,154,69),(212,81,61)]
W=2000;cw=(W-60)//4;ch=92
rows=sum((sum(a[1]==g for a in A)+3)//4 for g in G)
p=Image.new('RGB',(W,90+rows*(ch+8)+len(G)*44+10),(9,14,17));d=ImageDraw.Draw(p)
d.text((16,18),"50 BAŞARIM",font=f(28),fill=(242,180,92))
x=330
for n,c in zip(["KOLAY","ZOR","NADİR"],T):
    d.rectangle((x,26,x+6,50),fill=c);d.text((x+14,28),n,font=f(17),fill=(220,214,198));x+=130
d.text((x+10,28),"GİZLİ olanlar oyunda soru işareti görünür",font=f(17,''),fill=(139,151,148))
y=74
for g in G:
    d.text((16,y+10),G[g],font=f(18),fill=(139,151,148));y+=40
    L=[(i,a) for i,a in enumerate(A) if a[1]==g]
    for n,(i,a) in enumerate(L):
        x=12+n%4*(cw+12);yy=y+n//4*(ch+8);c=T[a[4]-1]
        d.rectangle((x,yy,x+cw,yy+ch),fill=(18,25,29));d.rectangle((x,yy,x+4,yy+ch),fill=c)
        ic=sh.crop((i%10*32,i//10*32,i%10*32+32,i//10*32+32)).resize((64,64),Image.NEAREST);p.paste(ic,(x+12,yy+14),ic)
        d.text((x+88,yy+10),a[2],font=f(17),fill=(230,224,208))
        if a[5]:d.text((x+cw-52,yy+ch-20),"GİZLİ",font=f(12),fill=(212,81,61))
        r='';o=[]
        for w in a[3].split():
            if d.textlength((r+' '+w).strip(),font=f(14,''))>cw-104:o.append(r);r=w
            else:r=(r+' '+w).strip()
        o.append(r)
        for k,l in enumerate(o):d.text((x+88,yy+36+k*19),l,font=f(14,''),fill=(160,170,166))
    y+=(len(L)+3)//4*(ch+8)
p.save('a/2_liste.png')
