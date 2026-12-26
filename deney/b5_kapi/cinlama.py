import subprocess,sys,glob,os,numpy as np
R=44100
def load(p):
    r=subprocess.run(['ffmpeg','-nostdin','-loglevel','error','-i',p,'-ac','1','-ar',str(R),'-f','f32le','-'],capture_output=True,check=True);return np.frombuffer(r.stdout,np.float32)
# A tone that hangs on: over 60 ms and more it stands far above its neighbours and is heard.
def rings(y,top=4):
    N=2048;H=512;w=np.hanning(N);y=np.pad(y,(0,N))
    s=np.array([np.abs(np.fft.rfft(y[i:i+N]*w)) for i in range(0,len(y)-N,H)]);f=np.fft.rfftfreq(N,1/R);m=s.max();o=[]
    for b in range(14,900):
        near=np.median(s[:,max(0,b-14):b+15],axis=1)
        on=(s[:,b]>6*near)&(s[:,b]>m*.004)
        n=0;best=0
        for v in on:
            n=n+1 if v else 0;best=max(best,n)
        if best>=5:o.append((round(best*H/R*1000),round(f[b]),round(20*np.log10(s[on,b].max()/m))))
    o.sort(key=lambda q:-q[2]);return o[:top]
if __name__=='__main__':
    for p in sys.argv[1:]:print(os.path.basename(p),rings(load(p)))
