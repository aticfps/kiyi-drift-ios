# side by side old over new with labels
import subprocess,sys
S='/tmp/claude-0/s/988608902158/scratchpad/hasar/'
import os
F='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
if not os.path.exists(F):F=subprocess.run("fc-list | grep -i bold | head -1 | cut -d: -f1",shell=True,capture_output=True,text=True).stdout.strip()
def one(k,title,out,crop,extra=''):
    lab=lambda t:f"drawtext=fontfile={F}:text='{t}':x=20:y=16:fontsize=26:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8"
    # normal speed, then the same slowed down
    g=f"[0:v]{crop},{lab('ESKİ')}[a];[1:v]{crop},{lab('YENİ')}[b];[a][b]vstack,split[c][d];[d]setpts=2.5*PTS,{f'''drawtext=fontfile={F}:text='AĞIR ÇEKİM':x=w-tw-24:y=16:fontsize=22:fontcolor=white:box=1:boxcolor=black@0.55:boxborderw=8'''}[e];[c][e]concat=n=2,fps=30[v]"
    subprocess.run(['ffmpeg','-nostdin','-y','-loglevel','error','-framerate','30','-i',S+f'f_{k}_eski/%04d.jpg','-framerate','30','-i',S+f'f_{k}_yeni/%04d.jpg','-filter_complex',g,'-map','[v]','-c:v','libx264','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',S+out],check=True)
for k,o,c in [('z','Zombi_hasar_eski_yeni.mp4','null'),('i','Insan_hasar_eski_yeni.mp4','null'),('h','Hayvan_hasar_eski_yeni.mp4','null')]:one(k,'',o,c)
