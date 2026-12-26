import subprocess,numpy as np
from scipy.signal import butter,sosfiltfilt,resample
R=44100
def load(n):
    r=subprocess.run(['ffmpeg','-nostdin','-v','error','-i',n+'.mp3','-ac','1','-ar','44100','-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(r,np.float32).astype(float)
C={}
def cut(n,a,b,lo=70,hi=9000,speed=1.):
    if n not in C:C[n]=load(n)
    x=C[n];m=int(.1*R);i=int(a*R);j=int(b*R);y=x[max(0,i-m):j+m]
    y=sosfiltfilt(butter(2,[lo,hi],'band',fs=R,output='sos'),y);y=y[min(i,m):min(i,m)+j-i]
    return resample(y,int(len(y)/speed)) if speed!=1 else y
def fade(y,i,o,p=2):
    y=y.copy();a=int(i*R);b=int(o*R)
    y[:a]*=np.sin(np.linspace(0,np.pi/2,a))**p;y[-b:]*=np.cos(np.linspace(0,np.pi/2,b))**p
    return y
def mix(*q):
    L=max(int(d*R)+len(y) for d,g,y in q);o=np.zeros(L)
    for d,g,y in q:
        i=int(d*R);o[i:i+len(y)]+=g*lev(y)
    return o
def loud(y):return max(np.sqrt((y[i:i+2205]**2).mean()) for i in range(0,max(1,len(y)-2205),441))
def lev(y,t=.18):return y*t/loud(y)
def out(n,y,t=.18):
    y=lev(y,t);p=abs(y).max()
    if p>.8:y=np.tanh(y/.8)*.8
    subprocess.run(['ffmpeg','-nostdin','-v','error','-y','-f','f32le','-ar','44100','-ac','1','-i','-','-c:a','libvorbis','-q:a','5','out/%s.ogg'%n],input=y.astype(np.float32).tobytes(),check=True)
    f=np.abs(np.fft.rfft(y))**2;q=np.fft.rfftfreq(len(y),1/R)
    print(f'{n:14s} {len(y)/R:.2f}s peak {abs(y).max():.2f} loud {loud(y):.2f} centre {(f*q).sum()/f.sum():.0f} Hz')
# One round of the noose each.
for k,t in enumerate([11.86,13.54,13.84,14.12]):out('rope_turn%d'%k,fade(cut('794213',t-.17,t+.17,90,8000,.86),.15,.19),.16)
# Out of the round and away, the line running after it.
out('rope_throw',mix((0,1.,fade(cut('794213',13.97,14.28,90,8000,.8),.12,.18)),(.1,.5,fade(cut('624488',11.7,12.7,110,7000,1.25),.25,.4))),.18)
# The noose shuts: a short slip, then the rope goes taut.
out('rope_catch',mix((0,.3,fade(cut('624488',7.9,8.3,110,7000,1.3),.05,.08)),(.2,1.,fade(cut('802697',.38,.85,60,6000,.92),.012,.3))),.2)
out('rope_land',mix((0,1.,fade(cut('574153',1.42,1.8,60,5000,.9),.01,.25)),(.04,.3,fade(cut('624488',5.6,6.1,110,5000),.05,.35))),.15)
for k,(a,b) in enumerate([(109.0,109.75),(112.35,113.05),(117.1,117.95),(119.4,120.15)]):out('rope_creak%d'%k,fade(cut('231438',a,b,120,7000),.1,.25),.14)
# A hand's length of rope through the palms.
for k,(a,b) in enumerate([(4.75,5.4),(7.55,8.3),(9.1,9.8)]):out('rope_haul%d'%k,fade(cut('624488',a,b,110,7000),.12,.25),.14)
out('rope_drag',fade(cut('624488',8.75,10.15,110,5500,.9),.3,.55),.13)
out('rope_knot',mix((0,.6,fade(cut('624488',5.6,6.15,110,7000,1.1),.1,.2)),(.5,.75,fade(cut('624488',7.6,8.3,110,7000,1.1),.1,.1)),(1.08,1.,fade(cut('802697',2.52,2.85,60,5000,.9),.01,.25))),.17)
