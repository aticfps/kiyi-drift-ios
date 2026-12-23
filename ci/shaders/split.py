"""Turns programs captured by Mesa into the GLSL ES 3.00 the phone gets: NAME.vert, NAME.frag."""
import os, re, sys
src, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
HEAD = "#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\nprecision highp samplerCube;\nprecision highp sampler2DArray;\nprecision highp sampler3D;\n"
def es(t):
    t = re.sub(r'^\s*#(version|extension).*$', '', t, flags=re.M)
    return HEAD + re.sub(r'^#define (USE_GLES_OVER_GL|USE_HALF2FLOAT)$', '', t, flags=re.M)
n = 0
for f in sorted(os.listdir(src)):
    p = re.split(r'\[(vertex|fragment) shader\]\n', open(os.path.join(src, f), errors='replace').read())
    d = dict(zip(p[1::2], p[2::2]))
    if len(d) < 2: continue
    name = ('house' if 'roof_shed' in d['vertex'] else 'other') + '_' + f.split('.')[0]
    for k in ('vertex', 'fragment'): open(f"{out}/{name}.{k[:4]}", 'w').write(es(d[k]))
    n += 1
print(n, 'programs')
