# Door and car door sounds, cut from recordings (all CC0):
#   Kenney, RPG Audio and Impact Sounds (https://kenney.nl/assets/rpg-audio, /impact-sounds)
#   art/panel.ogg, art/pound.ogg, art/stalk.ogg: already in the game, sources in README.md
# python3 sesler.py KENNEY_DIR ART_DIR OUT_DIR
import subprocess,sys,numpy as np
from scipy.signal import butter,sosfilt,iirnotch,filtfilt
R=44100;K,A,O=sys.argv[1:4]
def load(p):
    r=subprocess.run(['ffmpeg','-nostdin','-loglevel','error','-i',p,'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True,check=True)
    return np.frombuffer(r.stdout,np.float32).astype(float)
k=lambda n:load(K+'/rpg-audio/'+n+'.mp3')
i=lambda n:load(K+'/impact-sounds/'+n+'.mp3')
a=lambda n:load(A+'/'+n+'.ogg')
def cut(y,f,t,up=.004,down=.05):
    y=y[int(f*R):int(t*R)].copy();n=min(len(y),int(up*R));y[:n]*=np.linspace(0,1,n);n=min(len(y),int(down*R));y[-n:]*=np.linspace(1,0,n)**1.5
    return y
def rate(y,r):return np.interp(np.arange(0,len(y)-1,r),np.arange(len(y)),y)
def filt(y,kind,f):return sosfilt(butter(2,f,kind,fs=R,output='sos'),y)
# Takes the ringing of a latch out of a recording: a door knocks, it does not chime.
def mute(y,*tones):
    for f in tones:
        b,c=iirnotch(f,5.,fs=R);y=filtfilt(b,c,filtfilt(b,c,y))
    return filt(y,'lowpass',7500)
def mix(*l):
    n=max(int(t*R)+len(y) for t,g,y in l);o=np.zeros(n)
    for t,g,y in l:o[int(t*R):int(t*R)+len(y)]+=g*y
    return o
def put(n,y,peak=.8):
    y=filt(y,'highpass',45);y=y/abs(y).max()*peak
    e=int(.02*R);y[-e:]*=np.linspace(1,0,e)
    subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-f','f32le','-ar',str(R),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',O+'/'+n+'.ogg'],input=y.astype('<f4').tobytes(),check=True)
    print(n,round(len(y)/R,2))
o1,o2=mute(k('doorOpen_1'),797,1723,2153),mute(k('doorOpen_2'),377,560,797,1050,1260,1735,1938);shut=[mute(k('doorClose_%d'%n),*t) for n,t in ((1,()),(3,(538,969)),(4,()))]
put('door_open0',cut(o1,0,.92,down=.2));put('door_open1',cut(o2,0,1.38,down=.4))
# Only the latch, for one who keeps quiet.
put('door_handle',cut(o1,.02,.34,down=.16),.7)
for n,y in enumerate(shut):put('door_shut%d'%n,y)
put('door_slam',mix((0,1.,rate(shut[2],.9)),(.03,.8,i('impactPlank_medium_000')),(.032,.5,rate(i('impactWood_heavy_000'),.8))),.95)
click=cut(o1,.1,.3,down=.08);knock=i('impactPlank_medium_002')
put('door_rattle',mix((0,.8,click),(.13,.5,rate(knock,1.15)),(.2,.6,rate(click,1.06)),(.3,.6,knock),(.4,.7,rate(click,.95)),(.47,.35,rate(knock,1.1))))
# A heavy one: the same latch, lower and longer, the leaf drags.
put('door_groan',mix((0,1.,rate(cut(o2,0,1.38,down=.4),.74))))
put('door_boom',mix((0,1.,rate(shut[0],.72)),(.2,.5,rate(i('impactPlank_medium_001'),.7))),.9)
drag=cut(o2,.52,1.36,up=.12,down=.3)
put('door_slide',mix((0,.5,cut(o1,.1,.3,down=.1)),(.08,1.6,drag),(.5,1.5,rate(drag,.94))),.7)
p=a('panel')
# Only the car's own door and a click: a room door's latch rings, "dint", and does not belong here.
put('car_open',filt(filt(mix((0,.55,a('stalk')),(.03,.9,rate(cut(p,.0,.22,down=.16),1.28)),(.085,.3,rate(cut(p,.0,.16,down=.12),1.7))),'lowpass',5200),'highpass',150),.7)
put('car_shut',filt(p,'lowpass',8000),.92)
