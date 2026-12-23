extends RefCounted
# Getting over what stands in the way: fences, garden walls, hedges, logs, bonnets. What
# stands there is read from the discs that stop a walker and from how high each is; how he
# goes over follows from its height and depth, and whether he can from the state he is in.
# The dead go by the same rules (life/undead.gd).
const L=preload("res://world/land.gd")
const Flyover=preload("res://world/flyover.gd")
# Up to how high (m), how long it takes (s), breath it costs, chance to slip, how far it is
# heard (m), and between which shares of the time he is above it.
const HOW:={
	"step":[.5,.72,.02,.0,5.,.3,.66,"ÜSTÜNDEN GEÇ"],
	"hop":[1.02,1.1,.05,.015,8.,.31,.6,"ATLA"],
	"slide":[1.36,2.,.08,.02,10.,.27,.7,"ÜSTÜNDEN AŞ"],
	"vault":[1.4,1.9,.1,.03,9.,.38,.68,"AŞ"],
	"climb":[2.25,3.6,.22,.055,12.,.61,.76,"TIRMAN"]}
# These are no fences: they tip over, break or have a roof.
const NEVER:=["frame","shelter","booth","post","shed","fruit","light","stall","drum","tyres"]
const NAMES:={"picket":"Çit","rail":"Çit","wire":"Tel çit","block":"Duvar","stone":"Taş duvar","sandbags":"Kum torbası","hedge":"Çalı","seat":"Bank","log":"Tomruk","trunk":"Devrik ağaç","hay":"Balya","bin":"Çöp konteyneri","barrier":"Bariyer","crate":"Kasa","railing":"Korkuluk","balustrade":"Korkuluk","parapet":"Korkuluk"}
const REACH:=.8
const WIDE:=.32

# What is in front of p along dir. discs: Vector3(x, z, radius). top_of(disc): its height or
# -1. sort_of(disc): [stuff, all discs of the same thing] or []. shut(q): whether one cannot
# stand at q. Returns {} when there is nothing to get over, {"no": why} when it cannot be.
static func ahead(p:Vector2,dir:Vector2,foot:float,discs:Array,top_of:Callable,sort_of:Callable,shut:Callable)->Dictionary:
	var best=null
	var least=1e9
	for o in discs:
		if absf(o.x-p.x)>3.2 or absf(o.y-p.y)>3.2:continue
		var to=Vector2(o.x,o.y)-p
		if to.length_squared()>(o.z+REACH+.4)*(o.z+REACH+.4):continue
		var along=to.dot(dir)
		if along<0. or absf(to.dot(dir.orthogonal()))>o.z+.1:continue
		if along-o.z<least:
			least=along-o.z
			best=o
	if best==null or least>REACH:return {}
	var sort=sort_of.call(best)
	var way=dir
	if not sort.is_empty() and sort[1].size()>1:
		# Square across a fence, not along it.
		var a=sort[1][0]
		var b=sort[1][-1]
		var row=Vector2(b.x-a.x,b.y-a.y)
		if row.length()>.4:
			way=row.normalized().orthogonal()
			if way.dot(dir)<0.:way=-way
			if way.dot(dir)<.45:return {}
	var near=[]
	for o in discs:
		if Vector2(o.x-p.x,o.y-p.y).length_squared()<(o.z+4.2)*(o.z+4.2):near.append(o)
	var from=-1.
	var till=0.
	var top=foot
	var k=0.
	while k<4.:
		var q=p+way*k
		var hit=false
		for o in near:
			if q.distance_squared_to(Vector2(o.x,o.y))>=(o.z+.02)*(o.z+.02):continue
			var h=top_of.call(o)
			if h<0.:return {}
			var s=sort_of.call(o)
			if not s.is_empty() and s[0] in NEVER:return {}
			hit=true
			top=maxf(top,h+L.y(Vector2(o.x,o.y)))
		if hit:
			if from<0.:from=k
			till=k
		elif from>=0. and k-till>.3:break
		elif from<0. and k>REACH+.1:return {}
		k+=.06
	if from<0.:return {}
	var h=top-foot
	var deep=till-from
	var out={"from":p,"way":way,"near":from,"far":till,"h":h,"stuff":sort[0] if not sort.is_empty() else "","t":0.}
	out.name=NAMES.get(out.stuff,"Engel")
	if h<.12:return {}
	out.kind="step" if h<=HOW.step[0] and deep<=2.2 else ("hop" if h<=HOW.hop[0] and deep<=.95 else ("vault" if h<=HOW.vault[0] and deep<=.8 else ("slide" if h<=HOW.slide[0] else "climb")))
	if h>HOW.climb[0]:return {"no":"Çok yüksek","name":out.name}
	if deep>(2.5 if out.kind in ["slide","step"] else 1.1):return {}
	# Room to land behind it.
	for more in [.4,.55,.7,.9]:
		var to=p+way*(till+more)
		if shut.call(to):continue
		out.to=to
		break
	if not out.has("to"):return {"no":"Arkasında yer yok","name":out.name}
	var fall=Flyover.y(out.to,foot+Flyover.STEP_UP)-foot
	if L.drive_dist(out.to)<-.5 and Flyover.top(out.to,foot+Flyover.STEP_UP)==-INF or L.on_bridge(p)!=L.on_bridge(out.to) or fall<-1.7:return {"no":"Arkası boşluk","name":out.name}
	if fall>h+.3:return {}
	out.y=foot
	out.fall=fall
	out.secs=maxf(HOW[out.kind][1],p.distance_to(out.to)/2.6)
	return out

# Where he is after a share t of it: metres along the way and the height of the lowest
# point of his body above where he started.
static func moment(o:Dictionary,t:float)->Vector2:
	var all=o.from.distance_to(o.to)
	var how=HOW[o.kind]
	var a=how[5]
	var b=how[6]
	var s1=maxf(0.,o.near-.36)
	var s2=minf(all,o.far+.36)
	var clear=o.h+.05
	if t<a:
		var u=t/a
		if o.kind=="climb":
			# Up to the edge, a jump to take hold, then hand over hand.
			var s=lerpf(0.,maxf(0.,o.near-.3),smoothstep(0.,.25,u))
			var hang=maxf(0.,o.h-2.02)
			return Vector2(s,lerpf(hang*smoothstep(.16,.26,u),maxf(hang,o.h-.88),smoothstep(.34,.98,u)))
		return Vector2(s1*smoothstep(0.,.75,u),clear*smoothstep(.22,1.,u))
	if t<b:
		var u=(t-a)/(b-a)
		if o.kind=="climb":
			var rise=smoothstep(0.,.5,u)
			return Vector2(lerpf(maxf(0.,o.near-.3),s2,smoothstep(.35,1.,u)),lerpf(maxf(maxf(0.,o.h-2.02),o.h-.88),clear,rise))
		return Vector2(lerpf(s1,s2,u),clear+(.05*sin(PI*u) if o.kind!="slide" else 0.))
	var u=(t-b)/(1.-b)
	# He falls as things fall, and is down a little before the end.
	var down=minf(1.,u/.62)
	return Vector2(lerpf(s2,all,smoothstep(0.,.7,u)),lerpf(clear,o.fall,down*down))

# How much he manages: 1 rested, whole and with nothing on his back.
static func fit(life)->float:
	if life==null or not life.on or life.creative.light():return 1.
	var b=life.body
	return clampf((1.-.35*minf(1.3,life.load_share())-.25*b.tired_out()-.45*b.leg()-.45*b.arm()-.3*(1.-b.lung_room())-.12*b.stout())*lerpf(.75,1.,b.power()),.1,1.)

static func tallest(k:float)->float:
	return lerpf(.35,HOW.climb[0],smoothstep(.1,.92,k))

# Why he cannot, "" when he can.
static func why_not(o:Dictionary,life)->String:
	if o.has("no"):return o.no
	if life==null or not life.on:return ""
	if life.undead.holding>0:return "Tutuldun, önce kurtul"
	if o.h>.5 and life.Items.burden(life.bag)>0. and not life.creative.light():return "Omzunda yük varken olmaz"
	var k=fit(life)
	if o.h>tallest(k):
		if life.body.arm()>.35:return "Yaralı kolunla kendini çekemezsin"
		if life.body.leg()>.35:return "Yaralı bacağınla çıkamazsın"
		return "Yükün ağır, kendini çekemezsin" if life.load_share()>.55 else "Buna gücün yetmiyor"
	if life.body.breath<HOW[o.kind][2]+life.body.SPENT:return "Soluğun yetmiyor"
	return ""
