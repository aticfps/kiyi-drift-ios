extends RefCounted

static func shore(x:float) -> float:
	return 5.5 * sin(x * 0.054) + 2.4 * sin(x * 0.112 + 0.7) + 9.0 * sin(x * 0.022)

static func dist(p:Vector2) -> float:
	return p.y - shore(p.x)

static func dune(x:float,z:float) -> float:
	if z>94.:
		var lane=absf(x-road(z))
		var rise=smoothstep(178.,384.,z)
		var hills=(.8+rise*3.)*(sin(x*.071+z*.046)+cos(z*.102-x*.025)+.22*sin(x*.197))
		var shoulder=smoothstep(7.,38.,lane)
		var elevated=1.4+rise*23.+shoulder*(hills+rise*minf(14.,lane*.11))+.1*sin(z*.29)
		if z>118.:return elevated
		return lerpf(dune(x,94.),elevated,smoothstep(94.,118.,z))
	var d = z-shore(x)
	var h = 0.075 * clampf(d,-0.12,11.0)
	var k = smoothstep(4.0,27.0,d)
	var t = x*0.119 - z*0.195 + 1.3*sin(z*0.095+x*0.055)
	var crest = pow(0.5+0.5*sin(t+0.43*sin(t)),3.0)
	var hills = 0.4 + 0.35*sin(0.123*x+0.082*z) + 0.27*sin(z*0.23-0.06*x)
	var road = smoothstep(42.0,61.0,z) * (1.0-smoothstep(5.0,13.0,absf(x+0.31*(z-64))))
	var v = (crest*(1.35 + 0.72*sin(z*0.133)) + hills + 0.065*sin(x*0.52+z*0.28))*(1.0-road*0.94)
	return h+k*v

static func y(p:Vector2) -> float:
	return dune(p.x,p.y)

static func xyz(p:Vector2, lift:=0.0) -> Vector3:
	return Vector3(p.x,y(p)+lift,p.y)

static func slope(p:Vector2) -> Vector2:
	return Vector2(dune(p.x+0.3,p.y)-dune(p.x-0.3,p.y),dune(p.x,p.y+0.3)-dune(p.x,p.y-0.3))/0.6

static func road(z:float)->float:
	return -9.-28.*sin((z-94.)*.022)+.10*(z-94.)

static func snow(p:Vector2,winter:float)->float:
	return smoothstep(264.,322.,p.y+9.*sin(p.x*.07)+winter*117.)

static func region(p:Vector2)->String:
	if p.y>376.:return "KARAKAYA"
	if p.y>285.:return "AKÇAM GEÇİDİ"
	if p.y>205.:return "ÇAM VADİSİ"
	if p.y>119.:return "DEREKÖY"
	return "KIYI"

# Ground under a point, matching what world/coast.gdshader paints.
# Kinds: 0 sand, 1 packed dirt track, 2 gravel road, 3 paving, 4 grass verge.
const GROUND_NAMES=["KUM","TOPRAK","ÇAKIL","PARKE","ÇİM"]
# grip, extra rolling drag, drive traction. Sand is the reference the handling was tuned on.
const GROUND=[Vector3(1.,0.,1.),Vector3(1.06,-.15,1.04),Vector3(.94,.08,.97),Vector3(1.25,-.3,1.1),Vector3(.86,.38,.88)]

static func ground_weights(p:Vector2)->PackedFloat32Array:
	var w=PackedFloat32Array([0.,0.,0.,0.,0.])
	var inland=smoothstep(94.,124.,p.y)
	if inland<1.:
		var lane=minf(absf(p.x+.31*(p.y-64.)),absf(p.y-70.-.28*p.x))
		var path=(1.-smoothstep(3.2,6.8,lane))*smoothstep(43.,66.,p.y)
		w[1]=path*(1.-inland)
		w[0]=(1.-path)*(1.-inland)
	if inland>0.:
		var dist=absf(p.x-road(p.y))
		var verge=smoothstep(4.2,5.7,dist)
		var paving=0.
		if absf(p.y-159.)<20. and dist<5.85:paving=1.-smoothstep(12.,19.,absf(p.y-159.))
		var lane=(1.-verge)*inland
		w[4]+=verge*inland
		w[3]+=lane*paving
		w[2]+=lane*(1.-paving)
	return w

static func ground(p:Vector2)->Vector3:
	var w=ground_weights(p)
	var g=Vector3.ZERO
	for i in 5:g+=GROUND[i]*w[i]
	return g

static func ground_kind(p:Vector2)->int:
	var w=ground_weights(p)
	var best=0
	for i in 5:
		if w[i]>w[best]:best=i
	return best
