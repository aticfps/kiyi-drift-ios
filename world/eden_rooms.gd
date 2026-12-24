extends RefCounted
# PROJE EDEN under the base: three storeys far wider than the building above, as another plan
# for world/plans.gd. The lift comes down to the uppermost, stairs lead on below. Its rooms
# are lit by lamps in the ceiling, baked into the mesh like daylight is in a house.
const Plans=preload("res://world/plans.gd")
const WIDE:=46.
const DEEP:=24.
const HALL:=1.35
# Every so far a lamp.
const LAMPS:=4.2
# storey -> [left front, right front, left back, right back], each [kind, share of the width].
const ROOMS:=[
	[[["garden",1.]],[["plant",1.25],["tanks",1.]],[["garden",1.3],["seeds",.8]],[["workshop",1.],["store",1.]]],
	[[["mess",1.5],["bigkitchen",.8]],[["berths",1.]],[["class",1.],["berths",1.2]],[["reading",1.1],["wc",.55],["berths",1.]]],
	[[["guard",.8],["medward",1.3]],[["signal",1.15],["command",1.]],[["decon",.7],["archive",1.2]],[["chief",1.],["quarters",1.],["store",.7]]]]

# What fills the middle of a room, and what somebody put there for himself.
const MIDDLE:={"medward":["hbed","curtain","hbed","hbed","curtain","hbed","hbed","curtain","hbed"],"archive":["shelf","shelf","shelf","table","shelf","shelf","shelf","shelf"],"command":["maptable","desk","desk","server","desk"],"signal":["desk","server","table","server"],"plant":["genset","genset","drum","genset","genset","genset"],"tanks":["cistern","cistern","cistern","cistern","cistern","drum"],"workshop":["engineblock","bench","table","crates"],"guard":["table","crates","bench"],"seeds":["shelf","crates","shelf"],"decon":["bench","drum"],"berths":["bunk","bunk","bunk","bunk","bunk","bunk","bunk","bunk"],"mess":["longtable","longtable","longtable"],"class":["pew","pew","pew","pew","pew","pew"],"reading":["table","books","books","table"],"store":["shelf","crates","shelf","shelf"]}
const EXTRA:={
	"mess":[2,["bin","broom","radio"]],"signal":[3,["floorlamp","bin","stool","copier"]],"medward":[3,["wheelchair","monitor","curtain","curtain","bin"]],"guard":[2,["bin","stool","radio"]],"command":[2,["bin","floorlamp","copier"]],"chief":[2,["standclock","potplant","bin"]],"berths":[4,["basket","stool","toybox","crib","sewing","basket","radio"]],"garden":[2,["broom","washtub","jugs"]]}

# The building as life/indoors.gd takes it, from that of the base above it. It lies a little
# to the side, so that nothing in it is mistaken for something up there.
static func below(vault:Dictionary)->Dictionary:
	var s=vault.duplicate()
	for k in ["face","rise","front","lived"]:s.erase(k)
	s.merge({"kind":"eden","use":"public","w":WIDE,"d":DEEP,"floors":3,"h0":3.1,"fh":3.1,"p":vault.p+Vector2(3.,1.).rotated(vault.yaw),"seed":243,"left":false,"right":false},true)
	return s

static func rooms(p:Dictionary,s:Dictionary):
	var hw=s.w*.5-Plans.OUTER
	var hd=s.d*.5-Plans.OUTER
	var core=Plans.room(p,"core",-Plans.CORE*.5,-hd,Plans.CORE*.5,hd)
	for part in 2:
		var x=Vector2(-hw,-Plans.CORE*.5) if part==0 else Vector2(Plans.CORE*.5,hw)
		var hall=Plans.room(p,"passage",x.x,-HALL,x.y,HALL)
		Plans.link(p,core,hall,NAN,true)
		Plans.row(p,ROOMS[p.f][part],x.x,HALL,x.y,hd,hall)
		Plans.row(p,ROOMS[p.f][2+part],x.x,-hd,x.y,-HALL,hall)

# [point, room, strength] for world/rooms.gd, as many as the room is large.
static func shines(p:Dictionary)->Array:
	var out=[]
	for k in p.rooms.size():
		var r:Rect2=p.rooms[k].r
		var kind=p.rooms[k].k
		var power={"garden":1.7,"plant":1.05,"tanks":.95,"berths":.8,"store":.8,"passage":1.05,"medward":.78,"signal":1.05,"class":.95,"mess":.95,"bigkitchen":.9,"decon":.8}.get(kind,1.1)
		var nx=maxi(1,roundi(r.size.x/LAMPS))
		var nz=maxi(1,roundi(r.size.y/LAMPS))
		for i in nx:
			for j in nz:
				# Now and then one went out and there is none to put in its place.
				if nx*nz>4 and absi(hash(Vector3i(k*31+i,j,p.f)))%13==0:continue
				out.append([r.position+r.size*Vector2((i+.5)/nx,(j+.5)/nz),k,power])
	return out
