# The pictures of the achievements: 32 x 32 pixels each, drawn as flat shapes and lit from the
# upper left by one rule, so that they all belong together. Writes art/feats.png.
import sys
from PIL import Image, ImageDraw
N=32
RAMP={ # dark, middle, light
 'b':('#8b8674','#c9c2ab','#f1ebd6'), # bone
 's':('#3f4f58','#6f838b','#a9bcc0'), # steel
 'd':('#141d22','#233038','#35464f'), # dark
 'w':('#4a3222','#7a5535','#a87a4c'), # wood
 'a':('#a8651f','#e59b3a','#ffd383'), # amber
 'e':('#7c2820','#c84735','#f0795a'), # ember
 'g':('#28402f','#46684a','#6f9468'), # leaf
 'n':('#1e3546','#356079','#6598ad'), # water, night
 'i':('#6f93a6','#a9cbd6','#e6f5f6'), # ice
 'v':('#4b5440','#767d5c','#a3a780'), # drab
}
class I:
    def __init__(s): s.m=[[None]*N for _ in range(N)]; s.k=0; s.over=[]
    def _put(s,c,f):
        im=Image.new('1',(N,N)); f(ImageDraw.Draw(im)); s.k+=1; p=im.load()
        for y in range(N):
            for x in range(N):
                if p[x,y]: s.m[y][x]=(c,s.k)
        return s
    def P(s,c,*q): return s._put(c,lambda d:d.polygon([(q[i],q[i+1]) for i in range(0,len(q),2)],fill=1))
    def R(s,c,x,y,x2,y2): return s._put(c,lambda d:d.rectangle([x,y,x2,y2],fill=1))
    def O(s,c,x,y,x2,y2): return s._put(c,lambda d:d.ellipse([x,y,x2,y2],fill=1))
    def L(s,c,w,*q): return s._put(c,lambda d:d.line([(q[i],q[i+1]) for i in range(0,len(q),2)],fill=1,width=w,joint='curve'))
    def A(s,c,w,x,y,x2,y2,a,b): return s._put(c,lambda d:d.arc([x,y,x2,y2],a,b,fill=1,width=w))
    def X(s,x,y,x2,y2): # cut out
        for yy in range(y,y2+1):
            for xx in range(x,x2+1): s.m[yy][xx]=None
        return s
    def dots(s,c,t,*q):
        for i in range(0,len(q),2): s.over.append((q[i],q[i+1],RAMP[c][t]))
        return s
    def out(s):
        im=Image.new('RGBA',(N,N)); p=im.load()
        g=lambda x,y:s.m[y][x] if 0<=x<N and 0<=y<N else None
        for y in range(N):
            for x in range(N):
                v=g(x,y)
                if v is None: continue
                t=1
                if g(x-1,y)!=v and g(x,y-1)!=v or g(x,y-1)!=v: t=2
                if g(x,y+1)!=v or g(x+1,y)!=v and g(x,y-1)==v: t=0
                p[x,y]=tuple(int(RAMP[v[0]][t][i:i+2],16) for i in (1,3,5))+(255,)
        for x,y,c in s.over:
            if 0<=x<N and 0<=y<N: p[x,y]=tuple(int(c[i:i+2],16) for i in (1,3,5))+(255,)
        # A dark line around the whole.
        q=im.copy(); r=q.load()
        for y in range(N):
            for x in range(N):
                if p[x,y][3]==0 and any(0<=x+a<N and 0<=y+b<N and p[x+a,y+b][3] for a,b in((1,0),(-1,0),(0,1),(0,-1))): r[x,y]=(8,13,16,255)
        return q
def pine(i,x,y,h,c='g'):
    i.R('w',x-1,y-3,x,y)
    for k in range(3): i.P(c,x-1,y-h+k*h//4, x-3-k*1,y-h+k*h//4+h//3, x+2+k*1,y-h+k*h//4+h//3)
def house(i,x,y,w,h,c='b',r='e'):
    i.R(c,x,y-h,x+w,y); i.P(r,x-2,y-h,x+w//2,y-h-w//2,x+w+2,y-h)
def man(i,x,y,c='e',h='b'):
    i.R('n',x-2,y-6,x-1,y); i.R('n',x+1,y-6,x+2,y); i.R(c,x-3,y-13,x+3,y-6); i.O(h,x-2,y-18,x+2,y-14)
def zed(i,x,y):
    i.R('d',x-2,y-6,x-1,y); i.R('d',x+1,y-6,x+2,y); i.R('v',x-3,y-13,x+3,y-6); i.O('g',x-3,y-18,x+1,y-14); i.R('g',x-7,y-12,x-3,y-11)
def flame(i,x,y,s=1.):
    f=lambda *q:[int(round(x+v*s)) if k%2==0 else int(round(y+v*s)) for k,v in enumerate(q)]
    i.P('e',*f(-6,0,-7,-6,-3,-10,-3,-14,0,-18,1,-12,4,-14,7,-6,6,0)); i.P('a',*f(-3,0,-4,-5,0,-10,3,-5,3,0))
def car(i,x,y,c='s'):
    i.P(c,x,y-4,x+2,y-8,x+7,y-8,x+9,y-13,x+18,y-13,x+21,y-8,x+25,y-7,x+25,y-3,x,y-3); i.P('n',x+9,y-9,x+11,y-12,x+17,y-12,x+19,y-9)
    for q in(x+5,x+20): i.O('d',q-3,y-6,q+3,y); i.R('s',q-1,y-4,q+1,y-2)
def moon(i,x,y,r): i.O('b',x-r,y-r,x+r,y+r)
def mast(i,x,y,h):
    i.L('s',1,x-4,y,x,y-h); i.L('s',1,x+4,y,x,y-h)
    for k in range(1,5): i.L('s',1,x-4+k*4//5,y-h*k//5,x+4-k*4//5,y-h*k//5)
    i.R('e',x-1,y-h-2,x+1,y-h)
def radio(i,x=5,y=27):
    i.L('s',1,x+18,y-15,x+22,y-25); i.R('w',x,y-15,x+21,y); i.O('d',x+2,y-12,x+11,y-3); i.R('a',x+13,y-12,x+19,y-9); i.R('b',x+14,y-6,x+16,y-4); i.R('b',x+18,y-6,x+19,y-4)
def sheet(i,x,y,w,h,c='b'): i.R(c,x,y,x+w,y+h)
def bolt(i,x,y): i.P('a',x+4,y,x-3,y+10,x+1,y+10,x-2,y+20,x+7,y+7,x+3,y+7,x+7,y)
F={}
def f(n):
    def w(fn): i=I(); fn(i); F[n]=i
    return w
@f('edge')
def _(i): pine(i,6,26,20); pine(i,13,28,16); i.P('w',12,30,17,20,20,20,27,30); house(i,20,18,8,6)
@f('waters')
def _(i):
    for k,c in enumerate('nsin'): i.L(c,3,3,8+k*6,8,6+k*6,13,8+k*6,18,6+k*6,23,8+k*6,28,6+k*6)
@f('pass')
def _(i): i.P('s',2,28,11,9,16,17,22,5,30,28); i.P('i',11,9,7,17,11,15,14,18,16,17); i.P('i',22,5,17,14,21,12,24,15,26,13); i.L('w',2,12,28,17,23,14,20,19,17)
@f('seasons')
def _(i):
    i.R('d',15,14,17,29); i.R('w',14,14,17,29)
    i.P('g',16,16,4,16,5,7,10,3,16,3); i.P('a',16,3,22,3,27,7,28,12,16,12); i.P('e',16,12,28,12,27,18,22,20,16,20); i.P('i',16,20,8,20,4,16,16,16)
@f('plane')
def _(i): i.P('b',3,18,7,14,24,14,28,17,24,20,6,20); i.P('s',12,17,18,17,12,28,8,28); i.P('s',3,17,2,8,5,8,9,14); i.P('s',13,14,17,14,14,8,12,8); i.dots('n',1,12,16,15,16,18,16,21,16); i.L('g',1,24,30,25,22); i.L('g',1,27,30,27,23); i.L('g',1,3,30,4,24)
@f('train')
def _(i): i.L('w',1,2,28,30,28); i.R('e',4,8,27,24); i.R('b',4,15,27,17); i.R('n',7,10,12,14); i.R('n',19,10,24,14); i.R('d',14,10,17,24); i.O('d',6,22,12,28); i.O('d',19,22,25,28)
@f('hatch')
def _(i): i.P('s',3,24,16,18,29,24,16,30); i.P('d',7,24,16,20,25,24,16,28); i.P('v',7,23,7,9,16,5,16,19); i.O('s',9,10,14,16); i.X(11,12,12,14)
@f('city')
def _(i): moon(i,24,7,4); i.R('d',2,12,9,29); i.R('n',10,6,17,29); i.R('d',18,14,24,29); i.R('n',25,18,30,29); i.dots('a',2,12,10,15,14,12,18,21,18,4,16,7,20,27,22); i.dots('e',1,15,24)
@f('night')
def _(i): moon(i,23,8,5); pine(i,7,28,18); pine(i,25,29,12); flame(i,16,28,.55); i.L('w',2,11,29,21,29)
@f('wetfire')
def _(i):
    flame(i,16,26,.95); i.L('w',2,8,28,24,28); i.L('w',2,10,29,22,25)
    for x,y in((4,4),(9,8),(25,5),(28,12),(4,15),(27,20)): i.L('i',1,x,y,x-1,y+3)
@f('bite')
def _(i): i.P('b',9,2,22,2,21,30,11,30); i.L('i',4,8,12,23,8); i.L('i',4,8,18,23,14); i.L('i',4,9,24,22,20); i.dots('e',1,14,12,15,12,16,11,18,13,15,14,16,13,17,16); i.dots('e',0,15,13,17,12,14,13)
@f('bread')
def _(i):
    i.O('w',3,14,28,28); i.R('w',4,21,27,27); i.O('a',4,12,27,24)
    for x in(9,14,19): i.L('w',1,x,20,x+3,14)
    i.L('a',1,27,12,24,3); i.dots('a',2,23,4,26,5,23,7,26,8)
@f('winter')
def _(i):
    house(i,9,27,13,9,'w','i'); i.R('a',14,21,17,24); i.R('w',19,8,21,14); i.R('i',2,27,29,29); i.dots('i',2,4,6,9,3,14,6,27,5,28,13,4,15,24,2,3,22)
@f('dark')
def _(i): i.O('d',2,2,29,29); i.P('b',6,16,11,11,20,11,25,16,20,21,11,21); i.O('n',12,12,19,20); i.R('d',15,14,17,18); i.dots('b',2,14,13)
@f('year')
def _(i): i.R('b',4,6,27,28); i.R('e',4,6,27,11); i.R('s',9,3,10,8); i.R('s',21,3,22,8); [i.R('d',7+x*5,14+y*4,9+x*5,15+y*4) for x in range(4) for y in range(3)]; i.L('e',2,20,23,24,27); i.L('e',2,24,23,20,27)
@f('cold')
def _(i): i.P('i',2,14,8,11,12,15,20,12,30,15,30,29,2,29); i.P('n',9,17,14,15,22,17,24,24,15,27,8,23); i.O('b',13,8,19,15); i.R('d',13,7,19,9); i.L('b',2,11,20,7,15)
@f('start')
def _(i): i.A('s',3,3,3,17,17,0,360); i.P('s',14,15,17,13,28,24,28,28,24,28,23,25,20,25,20,22); i.O('a',19,3,28,12); i.dots('a',2,30,3,31,8,24,1)
@f('patch')
def _(i): car(i,3,26,'s'); i.R('e',5,19,10,22); i.R('v',20,19,25,22); i.R('a',12,14,20,15)
@f('drop')
def _(i): i.R('e',4,10,18,28); i.R('e',6,6,12,9); i.X(8,7,10,8); i.L('b',2,7,13,15,25); i.L('b',2,15,13,7,25); i.L('s',2,16,10,21,6); i.P('a',25,12,29,19,28,23,23,23,22,19)
@f('oneeye')
def _(i): i.R('d',2,2,29,29); i.P('a',13,15,29,6,29,25,13,20); car(i,-12,24,'s'); i.O('a',10,15,14,19)
@f('ice')
def _(i): i.P('i',2,29,11,8,20,8,30,29); i.L('s',2,8,29,13,17,12,8); i.L('s',2,22,29,17,17,18,8); i.dots('i',2,4,5,9,2,25,4,28,10,2,12)
@f('slide')
def _(i): i.A('d',3,2,6,28,38,190,300); i.A('d',3,8,12,28,38,190,300); i.P('e',17,4,25,3,30,12,29,16,21,17,16,8); i.P('n',19,8,25,7,27,11,21,12)
@f('miles')
def _(i): i.O('s',3,4,28,29); i.O('d',6,7,25,26); i.L('e',2,16,17,22,10); i.R('b',10,20,21,24); i.dots('d',0,12,22,15,22,19,22); i.dots('b',2,8,16,10,11,15,9,23,17)
@f('roof')
def _(i): i.P('w',2,16,16,5,30,16,27,18,16,9,5,18); i.R('w',6,18,7,29); i.R('w',25,18,26,29); i.R('n',9,23,24,28); i.O('b',10,20,14,24)
@f('smoke')
def _(i): house(i,5,29,17,9,'b','w'); i.R('s',18,8,21,16); i.O('s',19,3,25,8); i.O('s',23,0,29,5); i.R('a',10,23,14,26)
@f('siege')
def _(i): i.R('w',9,4,22,29); [i.R('a',6,y,25,y+2) for y in(8,15,22)]; i.dots('d',0,7,9,24,9,7,16,24,16,7,23,24,23); i.P('g',0,14,4,12,5,14,1,18); i.P('g',31,20,27,18,26,20,30,24)
@f('lamp')
def _(i): i.O('a',7,3,24,20); i.O('b',11,7,20,16); i.R('s',12,20,19,26); i.R('d',13,27,18,28); i.L('e',1,13,18,14,12,17,12,18,18)
@f('store')
def _(i): i.R('w',2,16,29,18); i.R('w',2,28,29,29); [i.R(c,x,8,x+5,15) or i.R('s',x,7,x+5,8) for x,c in((3,'e'),(11,'a'),(19,'g'))]; [i.O('w',x,21,x+6,27) for x in(2,9,16,23)]
@f('pane')
def _(i): i.R('w',4,3,27,29); i.R('n',7,6,14,15); i.R('a',17,6,24,15); i.R('a',7,18,14,26); i.R('a',17,18,24,26); i.L('b',1,17,26,24,18)
@f('solder')
def _(i): i.R('g',2,16,22,29); i.R('d',5,19,11,25); i.R('d',15,22,19,26); i.L('a',1,11,20,17,20,17,22); i.L('a',1,8,25,8,28); i.L('s',2,17,19,22,12); i.L('e',5,22,12,29,3); i.O('s',10,8,14,12); i.O('s',12,2,17,7); i.dots('a',2,16,18,18,20,15,19)
@f('unheard')
def _(i): zed(i,12,29); man(i,23,29,'d','b'); i.L('s',2,15,15,19,17)
@f('runner')
def _(i): i.L('v',4,11,8,17,15); i.O('g',6,3,12,9); i.L('v',3,17,15,10,20,12,28); i.L('v',3,17,15,24,19,29,16); i.L('g',2,12,10,4,14,2,20); i.L('g',2,13,10,20,8,25,12); i.dots('e',2,7,6,9,6)
@f('horde')
def _(i): [zed(i,x,24-(x%3)) for x in(6,14,22,29)]; i.P('g',0,31,3,20,9,24,13,19,19,25,25,20,31,24,31,31); i.dots('b',2,14,27,17,27)
@f('ghost')
def _(i): [i.L('s',1,x,4,x,29) for x in(3,9,22,28)]; i.L('s',1,0,9,31,9); i.L('s',1,0,20,31,20); i.X(12,8,19,28); i.P('d',13,29,13,16,15,9,17,9,19,16,19,29); i.R('e',2,12,10,17)
@f('shell')
def _(i): i.R('e',11,6,20,21); i.R('a',11,22,20,28); i.R('d',10,29,21,30); i.P('e',11,6,13,3,18,3,20,6)
@f('peace')
def _(i): i.L('w',3,20,3,14,24); i.P('s',13,4,24,2,27,9,17,11); i.P('g',2,30,5,22,8,27,11,20,14,27,18,21,21,27,25,20,30,30); i.O('a',4,17,8,21); i.O('b',23,15,27,19)
@f('heli')
def _(i): i.L('s',2,3,7,29,7); i.R('d',15,8,17,11); i.O('v',6,10,21,22); i.L('v',3,18,15,29,13); i.R('v',27,9,29,15); i.O('n',7,12,13,19); i.L('d',2,6,25,21,25); i.P('a',10,23,16,23,20,31,4,31)
@f('crate')
def _(i): i.P('e',4,12,8,4,16,2,24,4,28,12); i.L('b',1,5,12,11,20); i.L('b',1,27,12,21,20); i.R('w',9,20,23,30); i.L('a',1,9,25,23,25); i.L('a',1,16,20,16,30)
@f('bolt')
def _(i): i.P('s',1,10,5,4,13,5,18,2,27,5,30,10); bolt(i,14,9); man(i,26,31)
@f('wolves')
def _(i): i.P('s',5,3,12,9,20,9,27,3,28,15,24,21,19,29,13,29,8,21,4,15); i.P('b',12,18,16,14,20,18,19,28,13,28); i.P('d',13,22,19,22,17,25,15,25); i.dots('a',2,10,15,11,15,11,16,21,15,22,15,21,16); i.dots('d',0,7,7,8,8,25,7,24,8)
@f('voice')
def _(i): radio(i); i.A('a',1,20,-2,32,9,130,330)
@f('haven')
def _(i): i.R('w',2,14,29,29); [i.P('w',x,14,x+2,10,x+4,14) for x in range(2,28,5)]; i.R('d',12,17,20,29); i.R('a',14,20,18,29); house(i,12,10,8,4,'b','e')
@f('static')
def _(i): i.L('s',1,1,16,6,16); i.L('b',2,6,16,8,10,11,23,14,4,17,28,20,9,23,20,25,16,31,16); i.dots('e',2,14,4)
@f('relay')
def _(i): i.P('g',0,31,9,24,22,24,31,31); mast(i,16,25,19); i.A('a',1,8,-1,24,13,150,210); i.A('a',1,8,-1,24,13,330,30); i.A('a',1,4,-5,28,17,155,205); i.A('a',1,4,-5,28,17,335,25)
@f('papers')
def _(i): i.P('b',10,3,27,6,24,28,7,25); i.R('d',12,9,22,10); i.R('d',12,13,17,14); i.R('d',19,14,22,15); i.R('d',11,18,20,19); i.O('e',18,20,24,26)
@f('eden')
def _(i): i.R('s',3,3,28,29); i.O('d',6,6,25,25); i.O('i',9,9,22,22); i.R('d',15,5,16,26); i.dots('g',2,11,14,12,16,19,13); i.R('g',13,14,14,18); i.R('g',17,12,18,17); i.R('e',26,14,27,17)
@f('dawn')
def _(i): i.O('a',7,9,24,26); i.R('n',0,20,31,31); i.L('a',1,8,23,23,23); i.L('a',1,11,26,20,26); i.L('a',1,16,1,16,5); i.L('a',1,3,8,6,11); i.L('a',1,28,8,25,11)
@f('truth')
def _(i): i.P('b',3,8,14,10,14,28,3,25); i.P('b',28,8,17,10,17,28,28,25); i.O('e',11,2,20,11); i.R('e',14,10,17,16); [i.L('d',1,5,y,12,y+1) for y in(13,17,21)]; [i.L('d',1,19,y+1,26,y) for y in(13,17,21)]
@f('road')
def _(i): i.P('n',0,3,31,3,31,16,0,16); i.O('a',12,9,20,17); i.P('g',0,16,31,16,31,31,0,31); i.P('d',15,16,17,16,27,31,5,31); i.P('b',15,19,16,19,16,22,15,22); i.P('b',15,25,17,25,17,30,14,30)
@f('stay')
def _(i): i.R('n',0,18,31,31); i.P('w',0,24,14,24,20,31,0,31); man(i,8,26); i.P('b',19,10,29,7,30,9,21,12); i.P('b',23,9,24,5,26,8)
@f('secret')
def _(i): i.A('s',3,9,4,22,17,180,80); i.R('s',14,16,17,20); i.R('s',14,24,17,27)
order='edge waters pass seasons plane train hatch city night wetfire bite bread winter dark year cold start patch drop oneeye ice slide miles roof smoke siege lamp store pane solder unheard runner horde ghost shell peace heli crate bolt wolves voice haven static relay papers eden dawn truth road stay secret'.split()
assert set(order)==set(F),set(order)^set(F)
C=10; R=(len(order)+C-1)//C
o=Image.new('RGBA',(C*N,R*N))
for k,n in enumerate(order): o.paste(F[n].out(),(k%C*N,k//C*N))
o.save(sys.argv[1])
bg=Image.new('RGBA',(C*36,R*36),'#0d171c')
for k,n in enumerate(order):
    im=F[n].out(); bg.paste(im,(k%C*36+2,k//C*36+2),im)
bg.resize((bg.width*4,bg.height*4),0).save(sys.argv[2])
