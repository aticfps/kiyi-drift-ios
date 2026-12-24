extends RefCounted
# Tekerleğin duyduğu küçük pürüzler: zeminin dokusu, toprakta tırmık izi, bordürün dişleri.
# world/road.gdshader bordürü aynı yere boyar.
const L=preload("res://world/land.gd")
const KERB_TEETH:=.026

static func grain(p:Vector2)->float:
	return (sin(p.x*2.31+p.y*1.13)+sin(p.y*2.87-p.x*1.71+1.3)+.6*sin(p.x*5.1+p.y*4.3))*.385

static func bump(p:Vector2,road:PackedFloat32Array)->float:
	var off=absf(road[0])
	var kind=int(road[1])
	var on=1.-smoothstep(3.9,4.5,off)
	var rough=.021 if L.off_road()!=L.PAVING else .004
	var out=0.
	if on>0.:
		rough=lerpf(rough,[.014,.012,.009,.003,.02,.02][clampi(kind,0,5)],on)
		if kind==L.GRAVEL or kind==L.DIRT:out+=on*.0045*sin(road[3]*7.4)*smoothstep(-.2,.7,sin(road[3]*.043))
	if kind==L.PAVING and off>3.8 and off<4.5 and absf(road[8])>.018:out+=KERB_TEETH*(.5+.5*sin(road[3]*7.))
	return out+rough*grain(p)
