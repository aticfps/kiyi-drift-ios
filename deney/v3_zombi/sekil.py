import json,sys
from PIL import Image,ImageDraw
d=json.load(open(sys.argv[1]));N=14;step=int(sys.argv[3]) if len(sys.argv)>3 else 5
L=[(0,1),(1,2),(2,13),(1,3),(1,4),(3,5),(4,6),(5,14),(6,15),(0,7),(0,8),(7,9),(8,10),(9,11),(10,12),(11,16),(12,17)]
W=230;H=210;o=Image.new('RGB',(W*7,H*2*len(d)),'white');D=ImageDraw.Draw(o)
for r,(n,fr) in enumerate(d.items()):
    for k in range(N):
        i=min(k*step,len(fr)-1);p=fr[i];X=W*(k%7);Y=H*(2*r+k//7)
        s=95;c=lambda v:(X+W*.5-(v[2])*s-(0),Y+H-20-v[1]*s)
        D.line((X,Y+H-20,X+W,Y+H-20),fill=(150,150,150));D.text((X+4,Y+4),'%s %.2f'%(n,i/60),fill=(0,0,0))
        for a,b in L:
            col=(200,40,40) if a in(3,5,7,9,11) or b in (3,7) else (30,60,190) if a in(4,6,8,10,12) or b in(4,8) else (0,0,0)
            D.line(c(p[a])+c(p[b]),fill=col,width=4)
o.save(sys.argv[2])
