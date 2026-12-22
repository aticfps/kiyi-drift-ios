extends RefCounted
# Buildings at their real size, whose rooms can be walked through. describe() decides what
# stands on a lot, raise() makes the outside of it; world/plans.gd has the inside.
#
# The front looks towards +z. Doors carry the finish 20 + their number, so house.gdshader can
# leave out the leaf of one that stands open.
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Props=preload("res://world/props.gd")
const Plans=preload("res://world/plans.gd")
const Sign=preload("res://world/sign.gd")
const Decay=preload("res://world/decay.gd")

const GLASS:=Color("37474f")
const PALE:=Color("8fa0a3")
const DARK:=Color("1d2124")
const IRON:=Color("3c4144")
const CONCRETE:=Color("8f8b82")
const RENDER:=["d8c9a8","c98f6b","b9bdae","d6cdbd","9fb0b4","ccac72","b87f69","e4dcca","a9a390","c4b2a6","8fa39a","d2b89a"]
const TILE:=["8f4531","9d5540","a9613f","7d4132"]
const TRADES:=["BAKKAL","FIRIN","BERBER","KAFE","ECZANE","GIYIM","HIRDAVAT","MARKET","BANKA","KAFE","BAKKAL","GIYIM"]
const N:=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]
const R:=[Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]

static func blank(use:String,kind:String,w:float,d:float,floors:int,seed:int)->Dictionary:
	return {"use":use,"kind":kind,"w":w,"d":d,"floors":floors,"h0":3.,"fh":2.9,"seed":seed,"side":1. if seed%2==0 else -1.,"shops":["",""],
		"left":false,"right":false,"balcony":false,"label":"","wall":Color.WHITE,"trim":Color.WHITE,"frame":Color("e9e4d8"),"roof":Color("8f4531"),"top":"flat","finish":0.,"base":Color("6f6a61"),"rail":0}

# A block of flats. shops 0..1: how likely trade is on the street floor.
static func flats(rng:RandomNumberGenerator,w:float,d:float,floors:int,shops:float,left:bool,right:bool)->Dictionary:
	var s=blank("flat","flats",w,d,floors,rng.randi()&0x7fffffff)
	s.left=left
	s.right=right
	for k in 2:
		if rng.randf()<shops:s.shops[k]=TRADES[rng.randi_range(0,TRADES.size()-1)]
	if s.shops[0]!="" or s.shops[1]!="":s.h0=3.5
	s.wall=Color(RENDER[rng.randi_range(0,RENDER.size()-1)])*rng.randf_range(.9,1.05)
	s.trim=s.wall*rng.randf_range(.62,.8) if rng.randf()<.6 else s.wall.lerp(Color("f1ead9"),.75)
	s.frame=Color("e6e2d6") if rng.randf()<.7 else Color("5a4433")
	s.roof=Color(TILE[rng.randi_range(0,TILE.size()-1)])
	s.top="flat" if rng.randf()<.42 else ("ridge" if left or right else "hip")
	s.balcony=rng.randf()<.82
	s.rail=rng.randi_range(0,3)
	return s

const STYLE:={
	"coast":{"wall":["efe7d6","e6dcc4","f0ebe0","d9d3c3"],"trim":["3b6d74","2f5f86","5f7a56"],"finish":0.,"frame":"3b6d74"},
	"highland":{"wall":["8b8072","9b8f7c","7c7469","a5977f"],"trim":["5a4634","4a4038"],"finish":1.,"frame":"5a4634"},
	"timber":{"wall":["7a5a3c","8d6a45","e8dcc2","6b4a33"],"trim":["4b3324","5b4131"],"finish":4.,"frame":"efe6d0"},
	"plain":{"wall":["d9bf96","cfae84","e2d2b1","c99b78"],"trim":["6d5340","7f5a3c"],"finish":0.,"frame":"6d5340"}}

# A house of its own: "hut" for the poorest, "house" otherwise.
static func house(rng:RandomNumberGenerator,style:String,rich:float,w:float,d:float)->Dictionary:
	var poor=rich<.3 and rng.randf()<.75
	var floors=1 if poor or rng.randf()<.42 else 2
	var s=blank("hut" if poor else "house","hut" if poor else "house",w if not poor else minf(w,rng.randf_range(6.6,8.)),d if not poor else minf(d,rng.randf_range(6.2,7.2)),floors,rng.randi()&0x7fffffff)
	var look=STYLE[style]
	s.h0=2.9
	s.fh=2.8
	s.wall=Color(look.wall[rng.randi_range(0,look.wall.size()-1)])*rng.randf_range(.92,1.05)
	s.trim=Color(look.trim[rng.randi_range(0,look.trim.size()-1)])
	s.frame=Color(look.frame) if rng.randf()<.7 else Color("e9e4d8")
	s.finish=look.finish
	s.roof=Color(TILE[rng.randi_range(0,TILE.size()-1)])*rng.randf_range(.9,1.1)
	s.top="hip" if rng.randf()<.62 else "gable"
	if poor:
		s.wall=s.wall.lerp(Color("a8a196"),rng.randf()*.6)
		s.top="tin"
		s.finish=1. if rng.randf()<.35 else 0.
	elif style in ["coast","plain"] and rng.randf()<.34:s.top="flat"
	s.balcony=floors>1 and rng.randf()<.6
	s.rail=rng.randi_range(0,2)
	return s

# What stands on a 13 m lot of a village or a town. grid: the lot lies square to its
# street; anything deeper than a house needs that.
static func lot(rng:RandomNumberGenerator,town:Dictionary,at:Vector2i,ring:float,rich:float,grid:bool)->Dictionary:
	var trade=L.hash2(town.cell.x*31+floori(at.x/4.),town.cell.y*31+floori(at.y/4.),103)
	var roll=rng.randf()
	if town.size==3:
		if trade<.3 and ring>.4 and roll<.55:return hall(rng,"garage" if rng.randf()<.6 else "mill",11.2 if grid else 9.4,9.4 if grid else 8.4)
		if grid and roll<(.85 if ring<.5 else .45):return flats(rng,11.4,10.6,rng.randi_range(2,4) if ring<.6 else rng.randi_range(2,3),.7 if ring<.5 else .12,false,false)
	elif town.size==2 and grid and ring<.5 and roll<.45:return flats(rng,11.4,10.2,2,.8,false,false)
	elif town.size<3 and roll<.12:return hall(rng,"barn",9.,7.6)
	return manner(rng,town,house(rng,town.style,rich,rng.randf_range(8.6,9.4),rng.randf_range(7.9,8.6)))

# Every place has its own lime, its own tiles and its own way of roofing: what the quarry, the
# kiln and the builder next door had to give. Most of its houses keep to it.
const ROOFS:={"coast":["a9613f","9d5540","b0714a"],"highland":["5f5d5a","6d655b","7d4132"],"timber":["5d4a3b","6b5647","8f4531"],"plain":["a9613f","8f4531","96603f"]}
static func manner(rng:RandomNumberGenerator,town:Dictionary,s:Dictionary)->Dictionary:
	var own=func(k):return L.hash2(town.cell.x,town.cell.y,870+k)
	var look=STYLE[town.style]
	if rng.randf()<.7:
		s.wall=s.wall.lerp(Color(look.wall[int(own.call(1)*look.wall.size())]),.65)
		s.trim=Color(look.trim[int(own.call(2)*look.trim.size())])
	if s.top in ["hip","gable"] and rng.randf()<.75:
		s.top="hip" if own.call(3)<.55 else "gable"
		s.roof=Color(ROOFS[town.style][int(own.call(4)*3.)])*rng.randf_range(.88,1.08)
	return s

static func hall(rng:RandomNumberGenerator,kind:String,w:float,d:float)->Dictionary:
	var s=blank("hall",kind,w,d,1,rng.randi()&0x7fffffff)
	s.h0=4.2 if kind=="market" else rng.randf_range(4.4,5.6)
	s.wall=Color({"market":"dcd8cc","barn":"8a3f31","mill":"7f8b86","garage":"a99f8d","depot":"8b949a"}[kind])*rng.randf_range(.92,1.06)
	s.trim=Color({"market":"2f6077","barn":"e2d6bb","mill":"d9a13b","garage":"35557a","depot":"b4553a"}[kind])
	s.finish=6. if kind in ["mill","depot"] else (4. if kind=="barn" else 0.)
	s.top="flat" if kind=="market" else "sheet"
	s.roof=Color("7d8588") if kind!="barn" else Color("6d5a4a")
	s.label={"market":"MARKET","garage":["OTO","LASTIK","SERVIS"][rng.randi_range(0,2)],"mill":"SANAYI","depot":"","barn":""}[kind]
	return s

const CIVIC:={"school":["e2d3a8","b4553a","OKUL",3,3.3],"health":["e8e6df","2e6e9e","SAGLIK",2,3.2],"police":["c9cdd0","2d3f5c","POLIS",2,3.2],"townhall":["d9cdb3","8a7556","BELEDIYE",3,3.4],"fire":["a2452f","e8e2d0","ITFAIYE",2,3.6],
	"library":["a5644a","e6dcc6","KÜTÜPHANE",2,3.5]}
static func civic(rng:RandomNumberGenerator,kind:String,w:float,d:float)->Dictionary:
	var c=CIVIC[kind]
	var s=blank("public",kind,w,d,c[3],rng.randi()&0x7fffffff)
	s.h0=c[4]
	s.fh=c[4]-.1
	s.wall=Color(c[0])
	s.trim=Color(c[1])
	s.label=c[2]
	s.top="flat"
	return s

# --- Drawing ----------------------------------------------------------------------------

static func spot(s:Dictionary,side:int,u:float,y:float,out:float)->Vector3:
	return N[side]*((s.d if side%2==0 else s.w)*.5+out)+R[side]*u+Vector3.UP*y

static func card(b,s:Dictionary,side:int,u:float,y:float,out:float,w:float,h:float,col:Color):
	var a=spot(s,side,u-w*.5,y-h*.5,out)
	var r=R[side]*w
	b.quad(a,a+r,a+r+Vector3.UP*h,a+Vector3.UP*h,col)

# A box against a wall: middle, size along it, up and out.
static func block(b,s:Dictionary,side:int,u:float,y:float,out:float,w:float,h:float,deep:float,col:Color):
	b.box(spot(s,side,u,y,out),(R[side]*w+Vector3.UP*h+N[side]*deep).abs(),col)

static func raise(s:Dictionary,p:Vector2,yaw:float,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed
	var top=Plans.level(s,s.floors)
	shell(b,s,top)
	var ways=Plans.outs(s)
	for f in s.floors:
		# Storeys above the first are alike.
		var q=Plans.windows(s,Plans.rooms(s,f))
		for w in q:pane(b,s,rng,w,Plans.level(s,f),f)
	for k in ways.size():entrance(b,s,rng,ways[k],k)
	if s.use=="flat":
		for part in 2:
			if s.shops[part]!="":shopfront(b,s,rng,Plans.side_of(s,part),s.shops[part])
	roof(b,s,rng,top)
	features(b,s,rng,top)
	Decay.dress(b,p,s.w*.5,s.d*.5,[top],0.,1. if s.use!="public" else .7)
	Props.finish_surfaces(b)
	s.p=p
	s.yaw=yaw
	s.y=stands_on(s)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),Vector3(p.x,s.y,p.y))
	var plan=s.kind if s.use!="house" else ("villa" if s.floors>1 else "chalet")
	return {"kind":"house","plan":plan,"label":s.label if s.label!="" else (s.shops[0] if s.shops[0]!="" else s.shops[1]),"width":s.w*.5,"depth":s.d*.5,"batch":b,"p":p,"solids":rim(p,yaw,s.w*.5,s.d*.5),"build":s}

# Level with the highest ground along its walls: the floor is never under the grass.
static func stands_on(s:Dictionary)->float:
	var y=-INF
	for x in [-1.,0.,1.]:
		for z in [-1.,0.,1.]:y=maxf(y,L.y(s.p+Vector2(x*s.w,z*s.d).rotated(s.yaw)*.5))
	return y

# Discs along the walls. Nothing gets past them to the middle.
static func rim(p:Vector2,yaw:float,w:float,d:float)->Array:
	var out=[]
	var r=minf(1.1,minf(w,d)*.5)
	var nx=ceili(2.*(w-r)/1.9)
	var nz=ceili(2.*(d-r)/1.9)
	for k in nx+1:
		for z in [-1.,1.]:out.append(Vector2(lerpf(r-w,w-r,float(k)/nx),z*(d-r)))
	for k in range(1,nz):
		for x in [-1.,1.]:out.append(Vector2(x*(w-r),lerpf(r-d,d-r,float(k)/nz)))
	return out.map(func(q):
		var at=p+q.rotated(yaw)
		return Vector3(at.x,at.y,r))

static func shell(b,s:Dictionary,top:float):
	var first=Plans.level(s,1)
	for side in 4:
		var w=s.w if side%2==0 else s.d
		var party=(side==1 and s.right) or (side==3 and s.left)
		var wall=s.wall if not party else Color("a39a8b")
		# Foundation, sunk so a slope never shows a gap.
		b.tag.x=1.
		card(b,s,side,0.,-.42,.03,w+.06,1.4,s.base)
		b.tag.x=s.finish if not party else 0.
		var ground=s.wall if s.shops[0]=="" else s.wall*.8
		# Panels small enough for a crash to leave a hole the size of a car.
		var n=maxi(2,roundi(w/2.2))
		for k in n:card(b,s,side,((k+.5)/n-.5)*w,(first+.28)*.5,0.,w/n,first-.28,ground if not party else wall)
		if s.floors>1:card(b,s,side,0.,(first+top)*.5,0.,w,top-first,wall)
		b.tag.x=0.
		if party:continue
		if s.use!="hut" and s.use!="hall":
			for f in range(1,s.floors):card(b,s,side,0.,Plans.level(s,f)-.06,.02,w,.16,s.trim)
			if s.finish==4.:
				for x in [-1.,1.]:card(b,s,side,x*(w*.5-.09),top*.5,.02,.18,top,s.trim)

static func pane(b,s:Dictionary,rng:RandomNumberGenerator,w:Dictionary,base:float,f:int):
	var y=base+w.y+w.h*.5
	var side=w.side
	var lit=GLASS.lerp(PALE,rng.randf()*.55)
	var frame=s.frame
	if w.k=="balcony":
		# A door and a window on a slab with a rail.
		y=base+1.1
		card(b,s,side,w.u,y,.02,w.w+.16,2.26,frame)
		b.tag.x=3.
		card(b,s,side,w.u-w.w*.27,y,.035,w.w*.46,2.08,lit)
		card(b,s,side,w.u+w.w*.27,y+.36,.035,w.w*.46,1.36,lit)
		b.tag.x=0.
		balcony(b,s,rng,side,w.u,base,minf(w.w+1.1,3.2))
		return
	card(b,s,side,w.u,y,.02,w.w+.16,w.h+.16,frame)
	b.tag.x=3.
	card(b,s,side,w.u,y,.035,w.w,w.h,lit)
	b.tag.x=0.
	# The reveal throws a shadow; the sill sheds the rain.
	card(b,s,side,w.u,y+w.h*.5-.06,.045,w.w,.13,DARK)
	if w.w>.9:
		card(b,s,side,w.u,y,.05,.06,w.h,frame)
		if w.w>1.6:
			for x in [-.25,.25]:card(b,s,side,w.u+x*w.w,y,.05,.05,w.h,frame)
	card(b,s,side,w.u,y-w.h*.5-.09,.06,w.w+.28,.1,s.trim.lerp(Color("e8e2d2"),.4))
	if w.w<.9:return
	if s.use=="house" and s.finish!=1. and s.trim.v<.6:
		for x in [-1.,1.]:card(b,s,side,w.u+x*(w.w*.5+.28),y,.045,.42,w.h+.06,s.trim)
	if f==0 and s.use in ["flat","public"] and rng.randf()<.7:
		# Bars on the street floor.
		for k in 5:card(b,s,side,w.u+(k-2)*w.w*.19,y,.09,.035,w.h,IRON)
		for k in 2:card(b,s,side,w.u,y+(k-.5)*w.h*.6,.092,w.w,.035,IRON)
	elif s.use=="flat" and rng.randf()<.2:
		block(b,s,side,w.u+w.w*.5+.55,y-.45,.17,.82,.56,.32,Color("d3d0c5"))
		card(b,s,side,w.u+w.w*.5+.42,y-.45,.34,.38,.38,Color("4b5054"))

static func balcony(b,s:Dictionary,rng:RandomNumberGenerator,side:int,u:float,base:float,w:float):
	var deep=1.15
	block(b,s,side,u,base-.1,deep*.5,w,.16,deep,s.trim.lerp(Color("cfc8b8"),.5))
	match s.rail:
		0:
			# Rendered parapet.
			block(b,s,side,u,base+.42,deep-.05,w,.9,.1,s.wall*.93)
			for x in [-1.,1.]:block(b,s,side,u+x*(w*.5-.05),base+.42,deep*.5,.1,.9,deep,s.wall*.88)
		3:
			# Closed in with glass, as every second one is.
			block(b,s,side,u,base+.38,deep-.05,w,.84,.1,s.wall*.93)
			b.tag.x=3.
			card(b,s,side,u,base+1.5,deep,w,1.4,GLASS.lerp(PALE,.35))
			b.tag.x=0.
			for k in 4:card(b,s,side,u+(k/3.-.5)*(w-.06),base+1.5,deep+.02,.07,1.4,Color("e6e2d6"))
			for x in [-1.,1.]:block(b,s,side,u+x*(w*.5-.05),base+1.05,deep*.5,.08,2.2,deep,s.wall*.88)
			block(b,s,side,u,base+2.26,deep*.5,w+.1,.08,deep+.1,Color("cfc8b8"))
		_:
			for z in [.98]:card(b,s,side,u,base+z,deep,w,.07,IRON)
			card(b,s,side,u,base+.12,deep,w,.05,IRON)
			var posts=int(w/.24)
			for k in posts:card(b,s,side,u+((k+.5)/posts-.5)*w,base+.55,deep,.045,.86,IRON)
			for x in [-1.,1.]:block(b,s,side,u+x*(w*.5-.03),base+.98,deep*.5,.05,.07,deep,IRON)
	if s.rail<3:
		var roll=rng.randf()
		if roll<.2:
			# Washing nobody took in.
			for k in 4:card(b,s,side,u+(k-1.5)*w*.2,base+1.32,deep*.7,w*.15,rng.randf_range(.45,.7),Color(["c9c2b2","7f8fa0","a85d50","d8cfae"][k])*.85)
			card(b,s,side,u,base+1.66,deep*.7,w,.02,DARK)
		elif roll<.42:
			block(b,s,side,u+w*.22,base+1.06,deep+.04,w*.42,.2,.2,Color("8f4a35"))
			for k in 5:card(b,s,side,u+w*.22+(k-2)*w*.08,base+1.26,deep+.08,.2,rng.randf_range(.2,.42),Color("55652f"))

static func leaf(b,s:Dictionary,o:Dictionary,k:int,h:float,col:Color,glazed:bool):
	# The dark of the room behind, seen when the leaf is gone.
	card(b,s,0,o.x,Plans.FLOOR+h*.5,.02,o.w+.2,h+.12,s.frame.lerp(s.trim,.4))
	card(b,s,0,o.x,Plans.FLOOR+h*.5,.03,o.w,h,Color("14120f"))
	b.tag.x=20.+k
	card(b,s,0,o.x,Plans.FLOOR+h*.5,.05,o.w,h,col)
	if glazed:
		for x in ([-.25,.25] if o.w>1.4 else [0.]):card(b,s,0,o.x+x*o.w,Plans.FLOOR+h*.56,.06,o.w*(.36 if o.w>1.4 else .72),h*.72,GLASS)
	else:
		for y in [.3,.7]:card(b,s,0,o.x,Plans.FLOOR+h*y,.06,o.w*.68,h*.3,col*.82)
	card(b,s,0,o.x+o.w*.38,Plans.FLOOR+1.02,.07,.07,.16,Color("b9a878"))
	b.tag.x=0.

static func entrance(b,s:Dictionary,rng:RandomNumberGenerator,o:Dictionary,k:int):
	var h=2.15
	var col=s.trim
	match o.k:
		"core":
			leaf(b,s,o,k,2.3,Color("4b3a2c") if rng.randf()<.5 else Color("41494c"),true)
			block(b,s,0,o.x,Plans.FLOOR+2.62,.55,o.w+.9,.14,1.1,s.trim)
			card(b,s,0,o.x+o.w*.5+.36,Plans.FLOOR+1.4,.03,.26,.4,Color("9a9c98"))
		"shop":leaf(b,s,o,k,2.3,Color("52585a"),true)
		"home":
			leaf(b,s,o,k,h,col if col.v<.6 else Color("6b4a33"),false)
			if s.use=="house":
				# A hood on two posts.
				var deep=1.5
				b.tag.x=2.
				b.box(Vector3(o.x,2.78,s.d*.5+deep*.5),Vector3(o.w+1.3,.12,deep+.3),s.roof,Basis(Vector3.RIGHT,.22))
				b.tag.x=0.
				for x in [-1.,1.]:b.box(Vector3(o.x+x*(o.w*.5+.5),1.28,s.d*.5+deep-.1),Vector3(.13,2.5,.13),s.trim)
		"public":
			leaf(b,s,o,k,2.5,s.trim*.8,true)
			block(b,s,0,o.x,3.05,1.1,5.2,.2,2.2,s.trim)
			for x in [-2.3,2.3]:b.box(Vector3(o.x+x,1.55,s.d*.5+1.95),Vector3(.26,3.,.26),s.wall.lerp(Color.WHITE,.2))
			block(b,s,0,o.x,.05,1.,5.2,.3,2.,Color("a7a296"))
		"market":
			b.tag.x=3.
			var n=roundi((s.w-.8)/2.4)
			for j in n:card(b,s,0,((j+.5)/n-.5)*(s.w-.8),1.75,.04,(s.w-.8)/n-.12,2.9,GLASS.lerp(PALE,.25))
			b.tag.x=0.
			leaf(b,s,o,k,2.5,Color("52585a"),true)
			block(b,s,0,0.,3.72,.35,s.w-.2,.85,.7,s.trim)
			Sign.board(b,0.,3.72,s.d*.5+.72,"MARKET",1.5)
		_:
			leaf(b,s,o,k,2.15,s.trim*.8,false)
			# The big gate stays shut; people use the small door.
			var gw=minf(4.2,s.w*.4)
			var gh=minf(3.9,s.h0-.7)
			card(b,s,0,s.w*.16,gh*.5+.1,.03,gw+.3,gh+.2,s.trim)
			b.tag.x=6.
			card(b,s,0,s.w*.16,gh*.5+.1,.05,gw,gh,s.trim.lerp(Color("b7b3a8"),.45))
			b.tag.x=0.
			if s.kind=="barn":
				for x in [-1.,1.]:b.box(Vector3(s.w*.16,gh*.5+.1,s.d*.5+.09),Vector3(Vector2(gw,gh).length()*.94,.16,.04),s.trim,Basis(Vector3.BACK,x*atan2(gh,gw)))
			if s.label!="":Sign.board(b,s.w*.16,gh+.62,s.d*.5+.08,s.label,1.2)
	if s.use!="public":block(b,s,0,o.x,.04,.45,o.w+.7,.3,.9,Color("a39d90"))

static func shopfront(b,s:Dictionary,rng:RandomNumberGenerator,span:Vector2,label:String):
	var w=span.y-span.x-.2
	var x=(span.x+span.y)*.5
	var z=s.d*.5
	var y=Plans.FLOOR
	var tint=Color(Sign.SIGNS.get(label,"41484d"))
	card(b,s,0,x,y+1.42,.012,w,2.84,Color("2c3033"))
	for side in [-1.,1.]:
		# Glass either side of the door, or the shutter somebody pulled down in time.
		var gw=w*.5-.72
		var gx=x+side*(.62+gw*.5+.02)
		if rng.randf()<.3:
			b.tag.x=6.
			card(b,s,0,gx,y+1.3,.05,gw,2.5,Color("8d9292"))
			b.tag.x=0.
		else:
			var n=maxi(1,roundi(gw/1.5))
			b.tag.x=3.
			for k in n:card(b,s,0,gx+((k+.5)/n-.5)*gw,y+1.42,.03,gw/n-.08,2.2,GLASS.lerp(PALE,.2))
			b.tag.x=0.
	Sign.board(b,x,y+2.78,z+.1,label,minf(1.05,w/4.2))
	if label in ["BAKKAL","FIRIN","KAFE","GIYIM"] and rng.randf()<.7:
		var n=int(w/.55)
		for k in n:
			var left=x-w*.5+k*w/n
			var a=Vector3(left,y+2.4,z+.04)
			b.quad(a+Vector3(0,-.42,1.25),a+Vector3(w/n,-.42,1.25),a+Vector3(w/n,0,0),a,tint if k%2 else Color("e7dfcd"))

# Snow on a slope of the roof: a slab of no height, which house.gdshader raises by what lies
# there. Tag 9 stays on the tiles, 9.5 goes up.
static func snow_slab(b,corners:Array):
	var from=b.verts.size()
	b.tag.x=9.5
	for i in range(1,corners.size()-1):b.tri(corners[0],corners[i],corners[i+1],Color.WHITE)
	for i in corners.size():
		var a=corners[i]
		var c=corners[(i+1)%corners.size()]
		var side=b.verts.size()
		b.quad(a,c,c+Vector3.UP,a+Vector3.UP,Color.WHITE)
		for k in range(side,b.verts.size()):
			if b.verts[k].y>maxf(a.y,c.y)+.5 or b.verts[k]==a+Vector3.UP or b.verts[k]==c+Vector3.UP:b.verts[k].y-=1.
			else:b.uvs[k].x=9.
	b.tag.x=0.

static func roof(b,s:Dictionary,rng:RandomNumberGenerator,top:float):
	var hw=s.w*.5
	var hd=s.d*.5
	var eave=.45
	match s.top:
		"hip","ridge","gable","tin","sheet":
			var tilt={"hip":.52,"ridge":.5,"gable":.62,"tin":.16,"sheet":.24}[s.top]
			b.tag.x=2. if s.top in ["hip","ridge","gable"] else 6.
			if s.top=="tin":
				var lift=tilt*(s.d+eave)
				var a=Vector3(-hw-eave,top+lift,hd+eave)
				b.quad(a,a+Vector3(s.w+eave*2.,0,0),Vector3(hw+eave,top,-hd-eave),Vector3(-hw-eave,top,-hd-eave),Color("8b8d88").lerp(Color("7a4a32"),rng.randf()*.7))
				snow_slab(b,[a,a+Vector3(s.w+eave*2.,0,0),Vector3(hw+eave,top,-hd-eave),Vector3(-hw-eave,top,-hd-eave)])
				b.tag.x=s.finish
				card(b,s,0,0.,top+lift*.5,0.,s.w,lift,s.wall)
				for x in [-1.,1.]:b.tri(Vector3(x*hw,top,-hd),Vector3(x*hw,top,hd),Vector3(x*hw,top+lift,hd),s.wall)
				b.tag.x=0.
				# Stones and tyres keep the sheets down.
				for k in 3:b.box(Vector3(rng.randf_range(-.8,.8)*hw,top+lift*.55+.12,rng.randf_range(-.1,.2)*hd),Vector3(.4,.2,.34),Color("7d776c"))
				return
			var alongx=s.w>=s.d or s.top=="ridge"
			var half=hd if alongx else hw
			var long=hw if alongx else hd
			var rise=tilt*(half+eave)
			var el=long+(eave if s.top!="ridge" else 0.)
			var ridge=maxf(0.,long-half) if s.top=="hip" else el
			var at=func(l:float,c:float,y:float):return Vector3(l,top+y,c) if alongx else Vector3(c,top+y,-l)
			for side in [-1.,1.]:
				b.quad(at.call(-el*side,(half+eave)*side,0.),at.call(el*side,(half+eave)*side,0.),at.call(ridge*side,0.,rise),at.call(-ridge*side,0.,rise),s.roof*(1. if side>0. else .93))
				if s.top=="hip":b.tri(at.call(el*side,(half+eave)*side,0.),at.call(el*side,-(half+eave)*side,0.),at.call(ridge*side,0.,rise),s.roof*.96)
			for side in [-1.,1.]:
				snow_slab(b,[at.call(-el*side,(half+eave)*side,0.),at.call(el*side,(half+eave)*side,0.),at.call(ridge*side,0.,rise),at.call(-ridge*side,0.,rise)])
				if s.top=="hip":snow_slab(b,[at.call(el*side,(half+eave)*side,0.),at.call(el*side,-(half+eave)*side,0.),at.call(ridge*side,0.,rise)])
			b.tag.x=s.finish if s.top!="ridge" else 0.
			if s.top!="hip":
				for side in [-1.,1.]:
					var h=tilt*(half+eave)*half/(half+eave)
					b.tri(at.call(long*side,half*side,eave*tilt),at.call(long*side,-half*side,eave*tilt),at.call(long*side,0.,rise),s.wall*.97)
			b.tag.x=0.
			# Under the eaves.
			b.box(Vector3(0,top+.05,0),Vector3(s.w+(eave*2.-.1 if s.top!="ridge" else 0.),.1,s.d+eave*2.-.1),s.trim.lerp(Color("d8d0be"),.3))
			if s.use!="hall":
				var c=Vector3(rng.randf_range(-.35,.35)*s.w,top+rise*.7,-.18*s.d)
				b.box(c+Vector3.UP*.5,Vector3(.62,1.7,.55),Color("8a5140"))
				b.box(c+Vector3.UP*1.38,Vector3(.78,.12,.7),Color("6f6a61"))
		_:
			b.box(Vector3(0,top+.05,0),Vector3(s.w,.1,s.d),Color("8d8a83"))
			snow_slab(b,[Vector3(-hw+.16,top+.1,hd-.16),Vector3(hw-.16,top+.1,hd-.16),Vector3(hw-.16,top+.1,-hd+.16),Vector3(-hw+.16,top+.1,-hd+.16)])
			for side in 4:
				if side==1 and s.right or side==3 and s.left:continue
				block(b,s,side,0.,top+.32,-.08,s.w if side%2==0 else s.d,.75,.2,s.trim if s.use!="flat" else s.wall)

static func features(b,s:Dictionary,rng:RandomNumberGenerator,top:float):
	var hw=s.w*.5
	var hd=s.d*.5
	match s.use:
		"flat":
			if s.top=="flat":
				var c=Plans.core(s)
				# The head of the stairs, tanks, collectors and dishes.
				b.box(Vector3(c,top+1.3,-hd+3.),Vector3(2.9,2.6,4.2),s.wall)
				b.box(Vector3(c,top+2.66,-hd+3.),Vector3(3.2,.14,4.5),s.trim)
				Props.card(b,Vector3(c,top+1.1,-hd+5.12),Vector3.BACK,.9,2.,Color("4b4f50"))
				for k in rng.randi_range(1,3):Props.solar_heater(b,Vector3((k-1)*2.3+rng.randf_range(-.3,.3)+(c*.0-hw*.2),top+.1,hd*.35),0.)
				b.rod(Vector3(hw*.7,top+.1,-hd*.3),Vector3(hw*.7,top+1.5,-hd*.3),.55,Color("4c5961") if rng.randf()<.5 else Color("c9c5b8"),8)
				if rng.randf()<.25 and s.floors<5:Props.rebar(b,hw-.4,hd-.4,top+.1,rng)
			for k in rng.randi_range(0,3):
				Props.dish(b,Vector3(rng.randf_range(-.8,.8)*hw,top+(.75 if s.top=="flat" else -.3),hd+.12),Vector3(.4,0,1).normalized())
			for x in [-1.,1.]:
				if (x<0. and s.left) or (x>0. and s.right):continue
				Props.pipe(b,Vector3(x*(hw-.12),.1,hd+.07),Vector3(x*(hw-.12),top,hd+.07),Color("6b6f6d"))
		"house":
			if s.finish==4. and s.floors>1:
				# The upper room hangs out over the street, as in old timber towns.
				var at=-s.side*hw*.3
				var y=Plans.level(s,1)
				var h=top-y
				b.tag.x=4.
				b.box(Vector3(at,y+h*.5,hd+.55),Vector3(3.,h,1.1),s.wall)
				b.tag.x=0.
				for x in [-1.,0.,1.]:
					card(b,s,0,at+x*.92,y+1.55,1.12,.74,1.5,s.frame)
					b.tag.x=3.
					card(b,s,0,at+x*.92,y+1.55,1.14,.6,1.36,GLASS)
					b.tag.x=0.
				for x in [-1.25,1.25]:b.box(Vector3(at+x,y-.4,hd+.45),Vector3(.16,.18,1.2),s.trim,Basis(Vector3.RIGHT,-.75))
				b.tag.x=2.
				b.box(Vector3(at,top+.12,hd+.7),Vector3(3.5,.12,1.7),s.roof,Basis(Vector3.RIGHT,.3))
				b.tag.x=0.
			if rng.randf()<.5:Props.antenna(b,Vector3(hw*.4,top+.5,-hd*.3),3.)
			for x in [-1.,1.]:Props.pipe(b,Vector3(x*(hw-.1),.1,hd+.07),Vector3(x*(hw-.1),top,hd+.07),Color("6b6f6d"))
			if s.top=="flat" and rng.randf()<.7:Props.solar_heater(b,Vector3(-hw*.3,top+.1,0.),0.)
		"hut":
			if rng.randf()<.6:b.rod(Vector3(hw*.5,top,-hd*.4),Vector3(hw*.5,top+1.9,-hd*.4),.1,Color("4a4d4c"),6)
		"public":
			Sign.board(b,0.,4.05,hd+.06,s.label,1.5)
			var pole=Vector3(-minf(hw-.6,6.5),0,hd+1.6)
			b.rod(pole,pole+Vector3.UP*8.,.05,Color("c8ccd0"),5)
			b.box(pole+Vector3(.75,7.5,0),Vector3(1.4,.9,.03),Color("a92d28"))
			b.box(Vector3(hw*.4,top+.7,-hd*.3),Vector3(2.4,1.2,1.8),Color("a7a59c"))
			if s.kind=="fire":
				for k in 2:
					var x=hw*(.45+.32*k)
					card(b,s,0,x,1.95,.04,3.3,3.5,s.trim)
					b.tag.x=6.
					card(b,s,0,x,1.9,.06,3.,3.2,Color("b8291f"))
					b.tag.x=0.
				b.box(Vector3(-hw+1.2,top*.5+2.,-hd+1.2),Vector3(2.2,top+4.,2.2),s.wall)
				b.box(Vector3(-hw+1.2,top+4.1,-hd+1.2),Vector3(2.6,.25,2.6),s.trim)
			if s.kind=="police":b.rod(Vector3(hw*.7,top,-2.),Vector3(hw*.7,top+5.,-2.),.06,Color("8a9091"),4)
			if s.kind=="library":
				# Tall brick piers and a pale cornice.
				var n=maxi(4,roundi(s.w/3.2))
				for k in n+1:card(b,s,0,(float(k)/n-.5)*(s.w-.5),top*.5,.09,.42,top,s.wall*.86)
				b.box(Vector3(0,top-.12,hd+.12),Vector3(s.w+.4,.3,.34),s.trim)
			if s.kind=="townhall":
				block(b,s,0,0.,top+.9,-.3,3.,2.,.5,s.wall)
				b.rod(spot(s,0,0.,top+1.05,.0),spot(s,0,0.,top+1.05,.06),.72,Color("ece6d6"),12)
