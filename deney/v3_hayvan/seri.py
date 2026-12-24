# KIM for a strip: kind, gait, neck, lie, n per row, spacing
import sys
out=[]
rows=sys.argv[1].split(',')
for r,s in enumerate(rows):
    k,gait,neck,lie,n,gap,y=s.split(':')
    n=int(n);gap=float(gap)
    for i in range(n):out.append(f"{k}:{(i-(n-1)/2)*gap:.2f}:{y}:0:{i/n:.3f}:{gait}:{neck}:{lie}")
print(','.join(out))
