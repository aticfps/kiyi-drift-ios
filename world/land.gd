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
