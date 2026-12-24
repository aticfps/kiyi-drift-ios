from PIL import Image,ImageDraw,ImageFont
import os,shutil,glob
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',24);s=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',20)
shutil.rmtree('film',ignore_errors=True);os.mkdir('film');n=0
def sahne(t,four,a=0,b=None,yavas=1):
    global n
    L=[sorted(glob.glob('f/%s/*.jpg'%d)) for d,_ in four];m=min(b or 9999,max(map(len,L)))
    for i in range(a,m):
        o=Image.new('RGB',(1280,772),(15,16,20));dr=ImageDraw.Draw(o);dr.text((18,11),t,font=f,fill=(240,232,214))
        for k,(d,name) in enumerate(four):
            x=640*(k%2);y=52+360*(k//2)
            o.paste(Image.open(L[k][min(i,len(L[k])-1)]),(x,y))
            dr.rectangle((x+8,y+8,x+20+dr.textlength(name,font=s),y+38),fill=(15,16,20));dr.text((x+14,y+11),name,font=s,fill=(255,214,120) if 'YENİ' in name or 'ESKİ' not in name else (170,175,185))
        dr.line((640,52,640,772),fill=(15,16,20),width=3);dr.line((0,412,1280,412),fill=(15,16,20),width=3)
        for k in range(yavas):o.save('film/%05d.jpg'%n,quality=93);n+=1
H='yürüme, tırıs, dörtnala';D='bakınma, otlama, yatma, kendine özgü hareket, vurulup düşme'
for h,a in [(H,'A'),(D,'B')]:
    sahne('ESKİ - YENİ: '+h,[('e%s0'%a,'Geyik ESKİ'),(a+'0','Geyik YENİ'),('e%s3'%a,'Kurt ESKİ'),(a+'3','Kurt YENİ')])
    sahne('ESKİ - YENİ: '+h,[('e%s13'%a,'İnek ESKİ'),(a+'13','İnek YENİ'),('e%s8'%a,'Ayı ESKİ'),(a+'8','Ayı YENİ')])
sahne('YENİ: '+H,[('A2','Yaban domuzu'),('A9','Tilki'),('A10','Köpek'),('A11','Kedi')])
sahne('YENİ: '+D,[('B2','Yaban domuzu'),('B9','Tilki'),('B10','Köpek'),('B11','Kedi')])
sahne('YENİ: '+H,[('A6','Koyun'),('A12','Keçi'),('A1','Tavşan'),('A7','Tavuk')])
sahne('YENİ: '+D,[('B6','Koyun'),('B12','Keçi'),('B1','Tavşan'),('B7','Horoz')])
sahne('YENİ: koşarken vurulma',[('T0','Geyik'),('T3','Kurt'),('T13','İnek'),('T2','Yaban domuzu')])
sahne('YENİ: aynısı yarı hızda',[('T0','Geyik'),('T3','Kurt'),('T13','İnek'),('T2','Yaban domuzu')],50,110,2)
sahne('YENİ: kuşlar, yürüme, yemlenme, uçuş',[('K4','Keklik'),('K5','Ördek')])
print(n,n/30.)
