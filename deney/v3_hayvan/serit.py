import sys,glob
from PIL import Image
rows=[]
for a in sys.argv[2:]:
    d,s,e,n=a.split(':');f=sorted(glob.glob('f/%s/*.jpg'%d))[int(s):int(e)];rows.append([f[min(len(f)-1,round(i*(len(f)-1)/(int(n)-1)))] for i in range(int(n))])
w=max(map(len,rows));o=Image.new('RGB',(480*w,270*len(rows)))
for j,r in enumerate(rows):
    for i,x in enumerate(r):o.paste(Image.open(x).resize((480,270),0),(480*i,270*j))
o.save(sys.argv[1])
