extends RefCounted
# What sets one building apart from the next: how it is built, what covers its walls, what
# stands on its roof. of_flats(), of_house(), of_hall() and of_civic() dress a description
# from world/building.gd in a style; covers(), trim() and draw() are what raise() asks for.
# Rooms, doors and stairs stay as world/plans.gd has them, so every one can be walked through.
const Plans=preload("res://world/plans.gd")
const Props=preload("res://world/props.gd")
const Sign=preload("res://world/sign.gd")
const N:=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT]
const R:=[Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK]
const DARK:=Color("1d2124")
const IRON:=Color("3c4144")
const CONCRETE:=Color("8f8b82")
const BRICKS:=["9a5440","a8654b","8a4a3a","b0795a","7d4b40"]
const CREAMS:=["dccfb0","d3c3a6","c9bda6","e0d6c2","cdb894","bfb7a6"]
const TILES:=["5f8a86","b08a4a","8f5a4a","7a8f6a","6f86a0","a86f5a"]
const PANELS:=["b9b4a6","aeb0aa","c4b9a2","b3a898"]
const PASTEL:=["c98f8a","8fa8a0","d2b07a","a3a9b8","c9a08a","9fb08f"]
const TINT:=["33444d","2f4a4f","4a4438","36424a","3f4a44"]
# Storeys whose walls are glass.
const GLAZED:=["glass","bands","grid","fins","glassy"]

static func pick(rng:RandomNumberGenerator,list:Array)->Color:
	return Color(list[rng.randi_range(0,list.size()-1)])*rng.randf_range(.93,1.05)

# --- Styles -----------------------------------------------------------------------------

static func of_flats(s:Dictionary,face:String,rng:RandomNumberGenerator):
	s.face=face
	var joined=s.left or s.right
	match face:
		"classic":
			s.wall=pick(rng,CREAMS)
			s.trim=s.wall.lerp(Color("f4eee0"),.7)
			s.frame=Color("e9e4d8") if rng.randf()<.6 else Color("4c5a4a")
			s.h0=3.9
			s.fh=3.2
			s.rail=1
			s.balcony=rng.randf()<.7
			s.top="flat" if rng.randf()<.5 else ("ridge" if joined else "hip")
		"bay":
			s.wall=pick(rng,PASTEL if rng.randf()<.7 else CREAMS)
			s.trim=s.wall.lerp(Color("f1ead9"),.7)
			s.fh=3.05
			s.balcony=false
		"brick":
			s.wall=pick(rng,BRICKS)
			s.trim=Color("d6cbb4") if rng.randf()<.7 else Color("8f8b82")
			s.frame=Color("e6e2d6") if rng.randf()<.5 else Color("2f3a3a")
			s.balcony=rng.randf()<.5
			s.rail=1
		"slab":
			s.wall=pick(rng,CREAMS+PANELS)
			s.trim=pick(rng,TILES)
			s.balcony=false
			s.top="flat"
		"panel":
			s.wall=pick(rng,PANELS)
			s.trim=pick(rng,TILES)
			s.balcony=true
			s.rail=0
			s.top="flat"
			s.fh=2.8
		"tiled":
			s.wall=pick(rng,TILES)
			s.trim=Color("dcd4c0")*rng.randf_range(.9,1.)
			s.balcony=rng.randf()<.6
			s.rail=[0,2,3][rng.randi_range(0,2)]
		"bare":
			s.wall=Color("ad6c4c")*rng.randf_range(.92,1.05)
			s.trim=Color("a19c91")
			s.frame=Color("8b8d88")
			s.balcony=rng.randf()<.5
			s.rail=1
			s.top="flat"
		"timber","stone":
			s.finish=4. if face=="timber" else 1.
			s.wall=pick(rng,["7a5a3c","8d6a45","e0d3b8","6b4a33","9a7a5a","c9b48f"] if face=="timber" else ["8b8072","9b8f7c","a5977f","b0a284"])
			s.trim=pick(rng,["4b3324","5b4131","efe6d0"])
			s.frame=Color("efe6d0") if s.wall.v<.7 else Color("5a4634")
			s.balcony=face=="stone" and rng.randf()<.4
			s.rail=1
			s.top="ridge" if joined else ("hip" if rng.randf()<.6 else "gable")
			s.fh=2.8
			if s.h0>3.4:s.h0=3.2
		"terrace":
			s.top="ridge" if joined else "hip"
			s.balcony=true
			s.rail=1
			s.fh=2.75
		"glassy","bands":
			s.wall=pick(rng,["c9c5b8","aeb0aa","d8d2c4","8d9496","b7a68c"])
			s.trim=pick(rng,TILES)
			s.balcony=false
			s.top="flat"
			s.fh=3.2
			s.tint=Color(TINT[rng.randi_range(0,TINT.size()-1)])
	if s.top!="flat":return
	var roll=rng.randf()
	if face=="bare":s.crown="bare"
	elif s.floors>2 and roll<.24 and s.d>9.:s.crown="pent"
	elif roll<.42:s.crown="garden"
	raise_top(s)

static func of_house(s:Dictionary,face:String,rng:RandomNumberGenerator):
	s.face=face
	s.floors=2
	s.balcony=true
	match face:
		"modern":
			s.wall=pick(rng,["e8e4da","dcd6c8","cfd2cf"])
			s.trim=pick(rng,["6b4a33","4a4f50","8a6a48"])
			s.frame=Color("2f3436")
			s.finish=0.
			s.top="flat"
			s.rail=2
			s.fh=3.
		"villa":
			s.wall=pick(rng,CREAMS)
			s.trim=Color("f1ead9")
			s.finish=0.
			s.top="hip"
			s.rail=1
		"chalet":
			s.finish=4.
			s.wall=pick(rng,["7a5a3c","8d6a45","6b4a33"])
			s.trim=Color("4b3324")
			s.top="gable"

static func of_hall(s:Dictionary,face:String,rng:RandomNumberGenerator):
	s.face=face
	match face:
		"saw":
			s.h0=rng.randf_range(4.6,5.4)
			s.wall=pick(rng,BRICKS+PANELS)
			s.finish=0.
			s.rise=2.2
		"vault":
			s.h0=rng.randf_range(4.4,5.2)
			s.rise=2.6
			s.top="sheet"
		"docks":
			s.top="flat"
			s.finish=6.
			s.h0=rng.randf_range(5.2,6.2)
			s.wall=pick(rng,["8f9a9c","b9b3a2","6f8590","a5907a"])
		"sheds":
			s.finish=0.
			s.wall=pick(rng,BRICKS)

const WORDS:={"office":["İŞ MERKEZİ","PLAZA","SİGORTA","HOLDİNG"],"tower":["PLAZA","KULE"]}
static func of_civic(s:Dictionary,face:String,floors:int,rng:RandomNumberGenerator):
	s.floors=floors
	s.face=face
	if WORDS.has(s.kind):s.label=WORDS[s.kind][rng.randi_range(0,WORDS[s.kind].size()-1)]
	match s.kind:
		"office","tower":
			s.h0=4.2 if s.kind=="tower" else 3.8
			s.fh=3.2
			s.tint=Color(TINT[rng.randi_range(0,TINT.size()-1)])
			s.wall=pick(rng,["8d9496","aeb0aa","6f7a80","c9c5b8","a59a86","5f6668"]) if face!="grid" else pick(rng,["c9c1ae","b7b3a8","d6cdb8"])
			s.trim=pick(rng,["d8d4c8","4a5256","a86f5a","5f8a86","b08a4a"])
			s.crown="mast" if s.kind=="tower" else ("units" if rng.randf()<.7 else "pent")
		"hotel":
			s.wall=pick(rng,["d6cbb4","cfd2cf","c9a08a","bfae8f"])
			s.trim=pick(rng,["8c3b3b","2f5f6f","6b4a33"])
			s.tint=Color("3a4a50")
			s.fh=3.1
			s.crown="letters"
		"mall":s.crown="skylight"
		"carpark":
			s.face="deck"
			s.crown="cars"
		"hospital":s.crown="pad"
		"cinema","sports","theatre":s.crown="units"
	raise_top(s)

# How much stands above the walls (world/cutaway.gd).
static func raise_top(s:Dictionary):
	if s.has("crown"):s.rise={"pent":3.3,"bare":4.2,"garden":2.6,"mast":7.5,"units":2.3,"letters":3.4,"skylight":3.,"cars":2.4,"pad":2.6}[s.crown]

# --- On the walls -----------------------------------------------------------------------

static func spot(s:Dictionary,side:int,u:float,y:float,out:float)->Vector3:
	return N[side]*((s.d if side%2==0 else s.w)*.5+out)+R[side]*u+Vector3.UP*y

static func card(b,s:Dictionary,side:int,u:float,y:float,out:float,w:float,h:float,col:Color):
	var a=spot(s,side,u-w*.5,y-h*.5,out)
	var r=R[side]*w
	b.quad(a,a+r,a+r+Vector3.UP*h,a+Vector3.UP*h,col)

static func block(b,s:Dictionary,side:int,u:float,y:float,out:float,w:float,h:float,deep:float,col:Color):
	b.box(spot(s,side,u,y,out),(R[side]*w+Vector3.UP*h+N[side]*deep).abs(),col)

static func open_sides(s:Dictionary)->Array:
	return [0,1,2,3].filter(func(k):return not (k==1 and s.right or k==3 and s.left))

# Is this window part of a wall of glass that draw() makes.
static func covers(s:Dictionary,f:int,w:Dictionary)->bool:
	var face=s.get("face","")
	if face=="deck":return f>0 or w.side!=0
	return f>0 and face in GLAZED and (s.use=="public" or w.side==0)

# What a style adds to one window, y: its middle.
static func trim(b,s:Dictionary,w:Dictionary,y:float,f:int):
	if w.w<.8 or w.k=="balcony":
		if w.k=="balcony" and s.get("face","")=="classic":card(b,s,w.side,w.u,y+1.45,.05,w.w+.5,.16,s.trim)
		return
	var side=w.side
	match s.get("face",""):
		"classic":
			card(b,s,side,w.u,y+w.h*.5+.2,.07,w.w+.44,.18,s.trim)
			if f==1:b.tri(spot(s,side,w.u-w.w*.5-.2,y+w.h*.5+.29,.07),spot(s,side,w.u+w.w*.5+.2,y+w.h*.5+.29,.07),spot(s,side,w.u,y+w.h*.5+.62,.07),s.trim)
			for x in [-1.,1.]:card(b,s,side,w.u+x*(w.w*.5+.14),y,.04,.14,w.h+.2,s.trim)
		"brick":
			card(b,s,side,w.u,y+w.h*.5+.17,.05,w.w+.36,.2,s.trim)
		"tiled":
			card(b,s,side,w.u,y-w.h*.5-.5,.02,w.w+.16,.7,s.trim)
		"timber","stone":
			for x in [-1.,1.]:card(b,s,side,w.u+x*(w.w*.5+.27),y,.05,.4,w.h+.08,s.trim if s.trim.v<.7 else Color("5f7a56"))
		"panel":
			card(b,s,side,w.u+w.w*.5+.34,y,.02,.44,w.h,s.trim)
		"modern":
			card(b,s,side,w.u+w.w*.5+.55,y,.02,.86,w.h+.16,s.trim)

static func draw(b,s:Dictionary,rng:RandomNumberGenerator,top:float):
	var face=s.get("face","")
	var hw=s.w*.5
	var hd=s.d*.5
	var up=Plans.level(s,1)
	match face:
		"glass","bands","fins","grid","glassy":glazing(b,s,rng,face,top)
		"deck":decks(b,s,rng,top)
		"classic":
			for side in open_sides(s):
				var w=s.w if side%2==0 else s.d
				if side%2==1:continue
				block(b,s,side,0.,top-.16,.16,w,.3,.36,s.trim)
				block(b,s,side,0.,up-.1,.1,w,.22,.22,s.trim)
				# Pillars let into the wall at both ends, and a heavy base.
				for x in [-1.,1.]:card(b,s,side,x*(w*.5-.24),(up+top)*.5,.045,.42,top-up,s.trim)
				for k in 4:card(b,s,side,0.,.7+k*.72,.012,w,.05,s.wall*.72)
			if s.top=="flat" and s.w>12.:
				b.tri(spot(s,0,-1.9,top+.66,.02),spot(s,0,1.9,top+.66,.02),spot(s,0,0.,top+1.7,.02),s.trim)
				b.tri(spot(s,0,1.9,top+.66,-.2),spot(s,0,-1.9,top+.66,-.2),spot(s,0,0.,top+1.7,-.2),s.trim*.9)
		"bay","timber":
			# Rooms that hang out over the street.
			if s.floors>1:
				var spots=[]
				for q in Plans.windows(s,Plans.rooms(s,1)):if q.side==0 and q.w>1.2:spots.append(q.u)
				if face=="timber" and spots.size()>1 and rng.randf()<.6:spots=[spots[rng.randi_range(0,spots.size()-1)]]
				for u in spots:bay(b,s,u,up,top,face=="timber")
		"slab","hotelslab":
			for f in range(1,s.floors):
				var y=Plans.level(s,f)
				for side in ([0] if s.use=="flat" else [0,2]):
					var w=s.w-.3
					block(b,s,side,0.,y-.08,.6,w,.16,1.2,s.wall.lerp(Color("e4ddcc"),.5))
					if s.use=="flat" and s.rail in [0,3] or s.use!="flat":block(b,s,side,0.,y+.42,1.14,w,.86,.08,s.trim if f%2==s.seed%2 or s.use!="flat" else s.trim*.92)
					else:
						card(b,s,side,0.,y+.98,1.16,w,.08,IRON)
						card(b,s,side,0.,y+.5,1.16,w,.05,IRON)
						var n=int(w/.8)
						for k in n+1:card(b,s,side,(float(k)/n-.5)*(w-.05),y+.5,1.16,.05,.96,IRON)
					# Walls between the neighbours.
					for x in ([-.5,0.,.5] if s.use=="flat" else [-.5,-.25,0.,.25,.5]):
						block(b,s,side,x*(w-.12),y+1.2,.55,.1,2.4,1.1,s.wall*.94)
		"panel":
			for side in open_sides(s):
				var w=s.w if side%2==0 else s.d
				var n=roundi(w/3.25)
				for k in range(1,n):card(b,s,side,(float(k)/n-.5)*w,top*.5,.015,.05,top,s.wall*.55)
				for f in range(1,s.floors):card(b,s,side,0.,Plans.level(s,f)-.18,.022,w,.05,s.wall*.55)
			# The stairs show as a strip of its own.
			card(b,s,2,-Plans.core(s),(up+top)*.5,.013,2.2,top-up,s.trim*.95)
		"tiled":
			for side in [0,2]:for x in [-1.,1.]:card(b,s,side,x*(hw-.35),(up+top)*.5,.03,.5,top-up,s.trim)
		"bare":
			# Frame of concrete, filled with brick that nobody ever rendered.
			for side in open_sides(s):
				var w=s.w if side%2==0 else s.d
				var n=maxi(2,roundi(w/4.2))
				for k in n+1:card(b,s,side,clampf((float(k)/n-.5)*w,-w*.5+.17,w*.5-.17),top*.5,.018,.34,top,s.trim)
		"brick":
			for x in [-1.,1.]:
				var k=0
				while .5+k*.62<top:
					card(b,s,0,x*(hw-(.24 if k%2==0 else .17)),.5+k*.62,.03,.48 if k%2==0 else .34,.3,s.trim)
					k+=1
			block(b,s,0,0.,top-.08,.1,s.w,.2,.24,s.trim)
		"modern":
			# A box of wood and glass set into the white one, and a deep roof edge.
			block(b,s,0,-s.side*hw*.42,up+1.35,.5,s.w*.46,2.75,1.,s.trim)
			b.tag.x=3.
			card(b,s,0,-s.side*hw*.42,up+1.4,1.02,s.w*.4,2.1,Color("37474f"))
			b.tag.x=0.
			b.box(Vector3(0,top+.16,.35),Vector3(s.w+.7,.2,s.d+1.3),s.wall)
		"villa":
			for x in [-1.,1.]:block(b,s,0,x*(hw-.3),top*.5,.06,.5,top,.16,s.trim)
			for f in 2:block(b,s,0,0.,Plans.level(s,f+1)-.1,.08,s.w,.16,.18,s.trim)
		"docks":docks(b,s,rng)
		"sheds":
			for side in [0,2]:
				var n=roundi(s.w/4.)
				for k in n+1:block(b,s,side,(float(k)/n-.5)*(s.w-.5),top*.5,.1,.5,top,.22,s.wall*.85)
	if s.use=="public":great(b,s,rng,top)
	if s.use!="hall" and s.has("crown"):crown(b,s,rng,top)

static func bay(b,s:Dictionary,u:float,from:float,top:float,timber:bool):
	var w=2.5
	var deep=.95
	var col=s.wall if timber else s.wall.lerp(Color("f1ead9"),.25)
	b.tag.x=s.finish
	block(b,s,0,u,(from+top)*.5-.06,deep*.5,w,top-from,deep,col)
	b.tag.x=0.
	for f in range(1,s.floors):
		var y=Plans.level(s,f)+1.55
		card(b,s,0,u,y,deep+.02,w-.3,1.62,s.frame)
		for k in 3:
			b.tag.x=3.
			card(b,s,0,u+(k-1)*(w-.42)/3.,y,deep+.035,(w-.42)/3.-.1,1.46,Color("37474f"))
			b.tag.x=0.
		for x in [-1.,1.]:
			var a=spot(s,0,u+x*(w*.5+.015),y,deep*.5)
			Props.card(b,a,Vector3(x,0,0),.62,1.5,s.frame)
			b.tag.x=3.
			Props.card(b,a+Vector3(x*.012,0,0),Vector3(x,0,0),.5,1.38,Color("37474f"))
			b.tag.x=0.
		card(b,s,0,u,Plans.level(s,f)+.06,deep+.02,w,.14,s.trim)
	for x in [-.9,.9]:b.box(spot(s,0,u+x,from-.3,.35),Vector3(.16,.16,.95),s.trim,Basis(Vector3.RIGHT,-.75))
	if s.top!="flat":
		b.tag.x=2.
		b.box(spot(s,0,u,top+.02,.62),Vector3(w+.4,.12,1.4),s.roof,Basis(Vector3.RIGHT,.3))
		b.tag.x=0.

# Walls of glass, pane by pane, so that storms and stones could take them one by one.
static func glazing(b,s:Dictionary,rng:RandomNumberGenerator,face:String,top:float):
	var up=Plans.level(s,1)
	var tint:Color=s.get("tint",Color("37474f"))
	for side in (open_sides(s) if s.use=="public" else [0]):
		var w=(s.w if side%2==0 else s.d)-(.0 if face=="grid" else .3)
		var n=maxi(2,roundi(w/3.2))
		for f in range(1,s.floors):
			var y=Plans.level(s,f)
			var h:float={"glass":s.fh-.5,"fins":s.fh-.3,"bands":1.5,"grid":s.fh-.7,"glassy":2.2}[face]
			var m=y+{"glass":s.fh*.5+.1,"fins":s.fh*.5,"bands":1.6,"grid":s.fh*.5+.05,"glassy":1.55}[face]
			if face in ["bands","glassy"]:card(b,s,side,0.,m,.015,w,h+.16,DARK if face=="bands" else Color("d9d5c8"))
			b.tag.x=3.
			for k in n:
				# A few were boarded up or burnt out long before the rest.
				card(b,s,side,((k+.5)/n-.5)*w,m,.03,w/n-.1,h,tint.lerp(Color("8fa0a3"),rng.randf()*.35))
			b.tag.x=0.
			if face=="grid":
				if side%2==0:block(b,s,side,0.,y-.02,.17,w,.4,.36,s.wall*1.04)
				else:card(b,s,side,0.,y-.02,.05,w,.4,s.wall*1.04)
			elif face=="glassy":card(b,s,side,0.,y+.02,.045,w,.34,s.trim)
		match face:
			"glass":for k in n+1:card(b,s,side,(float(k)/n-.5)*(w-.1),(up+top)*.5,.06,.1,top-up,s.trim)
			"grid":
				for k in n+1:
					var u=(float(k)/n-.5)*(w-.4)
					if side%2==0:block(b,s,side,u,(up+top)*.5,.17,.38,top-up,.36,s.wall*1.04)
					else:card(b,s,side,u,(up+top)*.5,.05,.38,top-up,s.wall*1.04)
			"fins":
				var many=n*2
				for k in many+1:
					var u=(float(k)/many-.5)*(w-.1)
					if side%2==0:block(b,s,side,u,(up+top)*.5,.18,.12,top-up,.36,s.trim)
					else:card(b,s,side,u,(up+top)*.5,.06,.16,top-up,s.trim)
	if s.use!="public":return
	# The hall behind the doors.
	lobby(b,s,top)

static func lobby(b,s:Dictionary,_top:float):
	var h=minf(2.9,s.h0-.7)
	for x in [-1.,1.]:
		var from=1.15
		var w=s.w*.5-from-.3
		var n=maxi(1,roundi(w/2.4))
		card(b,s,0,x*(from+w*.5),Plans.FLOOR+h*.5,.05,w,h+.14,DARK)
		b.tag.x=3.
		for k in n:card(b,s,0,x*(from+(k+.5)*w/n),Plans.FLOOR+h*.5,.065,w/n-.1,h,s.get("tint",Color("37474f")).lerp(Color("8fa0a3"),.25))
		b.tag.x=0.

# A car park: open decks one above the other, what was parked last still looks over the rail.
static func decks(b,s:Dictionary,rng:RandomNumberGenerator,top:float):
	for side in 4:
		var w=s.w if side%2==0 else s.d
		for f in s.floors:
			if f==0 and side==0:continue
			var y=Plans.level(s,f)
			card(b,s,side,0.,y+1.75,.02,w-.6,1.35,Color("16191b"))
			var n=roundi(w/2.8)
			for k in n:
				if rng.randf()<.42:
					var u=((k+.5)/n-.5)*(w-1.4)
					var paint=Color(["b5483a","d9d0b8","3f6a8c","6f7f86","2f3436","c9a03c"][rng.randi_range(0,5)])*.6
					card(b,s,side,u,y+1.2,.026,1.7,.26,paint)
					card(b,s,side,u,y+1.46,.028,1.2,.3,Color("3b4a50")*.7)
			for k in roundi(w/6.)+1:card(b,s,side,(float(k)/roundi(w/6.)-.5)*(w-.5),y+1.75,.04,.5,1.4,s.wall*.96)
			card(b,s,side,0.,y+1.05,.05,w,.07,s.trim)
	# The way up shows on the outside.
	for f in s.floors-1:
		var y=Plans.level(s,f)
		var z=(-.42+.0*f)*s.d
		for k in 2:
			var a=Vector3(s.w*.5+.09,y+.6,z+s.d*.84*(k if f%2==0 else 1-k))
			var c=Vector3(s.w*.5+.09,y+.6+s.fh,z+s.d*.84*(1-k if f%2==0 else k))
			if k==0:
				if c.z>a.z:b.quad(c,a,a+Vector3.UP*.7,c+Vector3.UP*.7,s.wall*1.08)
				else:b.quad(a,c,c+Vector3.UP*.7,a+Vector3.UP*.7,s.wall*1.08)

static func docks(b,s:Dictionary,rng:RandomNumberGenerator):
	var n=maxi(2,floori(s.w*.5/3.4))
	for k in n:
		var u=s.w*.5-1.9-k*3.4
		if absf(u-s.w*.16)<minf(4.2,s.w*.4)*.5+1.7:continue
		card(b,s,0,u,1.95,.03,2.9,3.1,DARK)
		b.tag.x=6.
		var open=rng.randf()
		card(b,s,0,u,1.95+1.45*open*.5,.05,2.6,2.9-1.45*open,Color("b7b3a8"))
		b.tag.x=0.
		for x in [-1.45,1.45]:block(b,s,0,u+x,.45,.16,.22,.7,.3,Color("c9a03c"))
	card(b,s,0,0.,s.h0-.5,.03,s.w,.5,s.trim)

# Teeth of a saw roof, their glass away from the sun. Hands back where snow lies.
static func saw(b,s:Dictionary,top:float)->Array:
	var slopes=[]
	var n=maxi(2,roundi(s.w/6.5))
	var w=s.w/n
	var hd=s.d*.5
	for k in n:
		var x0=-s.w*.5+k*w
		var x1=x0+w
		var h=1.9
		b.tag.x=6.
		b.quad(Vector3(x0,top+h,hd+.2),Vector3(x1,top+.05,hd+.2),Vector3(x1,top+.05,-hd-.2),Vector3(x0,top+h,-hd-.2),s.roof)
		slopes.append([Vector3(x1,top+.05,hd+.2),Vector3(x1,top+.05,-hd-.2),Vector3(x0,top+h,-hd-.2),Vector3(x0,top+h,hd+.2)])
		b.tag.x=0.
		b.quad(Vector3(x0,top,-hd),Vector3(x0,top,hd),Vector3(x0,top+h,hd),Vector3(x0,top+h,-hd),DARK)
		b.tag.x=3.
		var m=maxi(2,roundi(s.d/3.))
		for j in m:
			var z=-hd+(j+.5)*s.d/m
			Props.card(b,Vector3(x0-.02,top+h*.55,z),Vector3.LEFT,s.d/m-.14,h*.72,Color("4d5f66"))
		b.tag.x=s.finish
		b.tri(Vector3(x0,top,hd),Vector3(x1,top,hd),Vector3(x0,top+h,hd),s.wall)
		b.tri(Vector3(x1,top,-hd),Vector3(x0,top,-hd),Vector3(x0,top+h,-hd),s.wall)
		b.tag.x=0.
	return slopes

# A round roof of sheet iron.
static func vault(b,s:Dictionary,top:float)->Array:
	var slopes=[]
	var n=8
	var hw=s.w*.5+.25
	var hd=s.d*.5+.25
	var high=2.4
	var at=func(k:int)->Vector3:
		var a=PI*k/n
		return Vector3(0,top+sin(a)*high,-cos(a)*hd)
	b.tag.x=6.
	for k in n:
		var p=at.call(k)
		var q=at.call(k+1)
		b.quad(Vector3(-hw,q.y,q.z),Vector3(hw,q.y,q.z),Vector3(hw,p.y,p.z),Vector3(-hw,p.y,p.z),s.roof*(1.+.04*(k%2)))
	for side in [-1.,1.]:
		for k in n:
			var p=at.call(k)
			var q=at.call(k+1)
			var c=Vector3(side*s.w*.5,top,0)
			p.x=c.x
			q.x=c.x
			if side>0.:b.tri(c,p,q,s.wall)
			else:b.tri(c,q,p,s.wall)
	b.tag.x=0.
	# Snow stays on the upper half.
	for side in [-1.,1.]:
		var low=at.call(5 if side>0. else 3)
		var ridge=at.call(4)
		if side>0.:slopes.append([Vector3(-hw,low.y,low.z),Vector3(hw,low.y,low.z),Vector3(hw,ridge.y,ridge.z),Vector3(-hw,ridge.y,ridge.z)])
		else:slopes.append([Vector3(hw,low.y,low.z),Vector3(-hw,low.y,low.z),Vector3(-hw,ridge.y,ridge.z),Vector3(hw,ridge.y,ridge.z)])
	return slopes

# --- On the roof ------------------------------------------------------------------------

static func unit(b,at:Vector3,size:Vector3,rng:RandomNumberGenerator):
	b.box(at+Vector3.UP*size.y*.5,size,Color("a7a59c")*rng.randf_range(.85,1.05))
	b.box(at+Vector3.UP*(size.y+.03),Vector3(size.x*.6,.06,size.z*.6),Color("4b5054"))

static func crown(b,s:Dictionary,rng:RandomNumberGenerator,top:float):
	var hw=s.w*.5
	var hd=s.d*.5
	var y=top+.1
	match s.crown:
		"pent":
			# A storey set back from the edge, with a terrace around it.
			var w=s.w-4.4
			var d=s.d-4.
			b.box(Vector3(0,y+1.35,-.7),Vector3(w,2.7,d),s.wall*.97)
			b.box(Vector3(0,y+2.8,-.7),Vector3(w+.8,.2,d+.8),s.trim.lerp(Color("9a958a"),.65))
			b.tag.x=3.
			var n=maxi(2,roundi(w/2.6))
			for k in n:Props.card(b,Vector3(((k+.5)/n-.5)*w,y+1.25,-.7+d*.5+.03),Vector3.BACK,w/n-.3,1.9,Color("37474f"))
			b.tag.x=0.
			for x in [-1.,1.]:b.rod(Vector3(x*w*.4,y,hd-.5),Vector3(x*w*.4,y+2.3,hd-.5),.05,Color("6b4a33"),4)
			for k in 5:b.box(Vector3((k-2)*w*.2,y+2.36,hd-1.),Vector3(.08,.1,1.9),Color("7a5a3c"))
			for k in 4:b.box(Vector3(rng.randf_range(-.9,.9)*hw,y+.35,hd-.45),Vector3(.8,.5,.4),Color("5d7a3c")*rng.randf_range(.7,1.))
		"bare":
			# The storey that was still to come: pillars, a slab, iron for the next one.
			var nx=maxi(2,roundi(s.w/4.2))
			var nz=maxi(2,roundi(s.d/4.6))
			for i in nx+1:
				for j in nz+1:
					var c=Vector3((float(i)/nx-.5)*(s.w-.4),y,(float(j)/nz-.5)*(s.d-.4))
					b.box(c+Vector3.UP*1.4,Vector3(.34,2.8,.34),s.trim)
			b.box(Vector3(-s.w*.12,y+2.9,-s.d*.08),Vector3(s.w*.76,.2,s.d*.84),s.trim*.96)
			for k in 3:
				var h=rng.randf_range(.6,2.4)
				b.box(Vector3((k-1)*s.w*.31,y+h*.5,-hd+.2),Vector3(s.w*.28,h,.2),s.wall)
			for k in 2:b.box(Vector3((k*2-1)*(hw-.2),y+.7,-hd*.4),Vector3(.2,1.4,s.d*.4),s.wall)
			for k in 7:
				var c=Vector3(rng.randf_range(-.48,.25)*s.w,y+3.,rng.randf_range(-.45,.3)*s.d)
				for j in 3:b.rod(c+Vector3(j*.09,0,0),c+Vector3(j*.09+rng.randf_range(-.1,.1),rng.randf_range(.6,1.1),0),.02,Color("7d4527"),3,-1.,false)
		"garden":
			# Somebody grew things up here, and sat under a sheet in the evening.
			for k in rng.randi_range(3,6):
				var c=Vector3(rng.randf_range(-.75,.75)*hw,y,rng.randf_range(.15,.85)*hd)
				b.box(c+Vector3.UP*.22,Vector3(1.5,.44,.7),Color("7a5a3c"))
				b.box(c+Vector3.UP*.6,Vector3(1.3,.5,.55),Color("5d7a3c")*rng.randf_range(.7,1.1))
			var x=-hw*.5*s.side
			for q in [Vector2(-1.4,-1.),Vector2(1.4,-1.),Vector2(-1.4,1.),Vector2(1.4,1.)]:b.rod(Vector3(x+q.x,y,hd*.35+q.y),Vector3(x+q.x,y+2.1,hd*.35+q.y),.04,Color("8b8d88"),4)
			b.box(Vector3(x,y+2.15,hd*.35),Vector3(3.2,.06,2.4),pick(rng,["8a9a8c","b08a5a","7f8fa0"]),Basis(Vector3.BACK,.08))
		"mast":
			b.box(Vector3(0,y+1.7,-hd*.2),Vector3(s.w*.5,3.4,s.d*.46),s.wall*.9)
			b.box(Vector3(0,y+3.5,-hd*.2),Vector3(s.w*.54,.24,s.d*.5),s.trim)
			b.rod(Vector3(0,y+3.4,-hd*.2),Vector3(0,y+11.,-hd*.2),.16,Color("a92d28"),5,.05)
			for k in 4:b.box(Vector3(0,y+5.+k*1.3,-hd*.2),Vector3(1.5-k*.3,.06,.06),Color("d8d4c8"))
			for k in 5:unit(b,Vector3((k-2)*s.w*.17,y,hd*.62),Vector3(1.8,rng.randf_range(.9,1.5),1.4),rng)
			for side in 4:
				var w=s.w if side%2==0 else s.d
				block(b,s,side,0.,top+.85,-.1,w,1.5,.24,s.wall*.94)
		"units":
			for k in rng.randi_range(3,6):unit(b,Vector3(rng.randf_range(-.7,.7)*hw,y,rng.randf_range(-.6,.6)*hd),Vector3(rng.randf_range(1.4,3.),rng.randf_range(.8,1.6),rng.randf_range(1.2,2.2)),rng)
			b.box(Vector3(hw*.5*s.side,y+1.1,-hd*.55),Vector3(3.,2.2,3.),s.wall*.95)
			for k in 2:b.rod(Vector3(-hw*.6+k*1.2,y,-hd*.4),Vector3(-hw*.6+k*1.2,y+1.9,-hd*.4),.25,Color("8b8d88"),6)
		"letters":
			b.box(Vector3(hw*.4,y+1.1,-hd*.4),Vector3(4.,2.2,3.4),s.wall*.95)
			for k in 3:unit(b,Vector3(-hw*.6+k*2.6,y,-hd*.45),Vector3(1.6,1.,1.2),rng)
			var size=.44
			var wide=(s.label.length()*4-1)*size
			for x in [-.45,0.,.45]:b.rod(Vector3(x*wide,y,hd-.6),Vector3(x*wide,y+3.1,hd-.6),.06,IRON,4)
			Sign.text(b,0.,y+1.9,hd-.5,s.label,size,s.trim)
			Sign.text(b,0.,y+1.9,hd-.49,s.label,size*.94,s.trim.lerp(Color("e7dfcd"),.6))
		"skylight":
			var l=s.w*.32
			b.tag.x=3.
			for k in 6:
				var x=(k-2.5)*l/3.
				for side in [-1.,1.]:
					var a=Vector3(x-l/6.+.05,y+.5,side*2.6)
					var c=Vector3(x+l/6.-.05,y+.5,side*2.6)
					var t=Vector3(0,1.9,-side*2.6)
					if side>0.:b.quad(a,c,c+t,a+t,Color("50646b"))
					else:b.quad(c,a,a+t,c+t,Color("44565d"))
			b.tag.x=0.
			for side in [-1.,1.]:b.box(Vector3(0,y+.25,side*2.7),Vector3(l*2.+.2,.5,.24),Color("a7a59c"))
			for side in [-1.,1.]:Props.card(b,Vector3(side*(l+.02),y+.6,0),Vector3(side,0,0),5.2,1.2,s.wall)
			for k in 7:unit(b,Vector3((k-3)*s.w*.13,y,-hd*.66 if k%2==0 else hd*.66),Vector3(2.6,1.3,2.),rng)
		"cars":
			# The top deck, with what was left on it.
			for k in floori(s.w/2.9):
				for side in [-1.,1.]:
					var c=Vector3(-hw+1.9+k*2.9,y,side*(hd-3.1))
					b.box(c+Vector3(1.4,.02,0),Vector3(.1,.03,4.4),Color("d8d0be"))
					if rng.randf()<.3:
						var paint=Color(["b5483a","d9d0b8","3f6a8c","6f7f86","2f3436","8a4a3a"][rng.randi_range(0,5)])*rng.randf_range(.8,1.)
						b.box(c+Vector3(0,.55,0),Vector3(1.7,.62,4.1),paint)
						b.box(c+Vector3(0,1.08,.1),Vector3(1.46,.5,2.),Color("37474f"))
						b.box(c+Vector3(0,1.35,.1),Vector3(1.4,.06,1.7),paint)
			b.box(Vector3(hw-2.4,y+1.1,0),Vector3(3.4,2.2,3.),s.wall)
		"pad":
			# Where the helicopter came down for the worst cases.
			b.rod(Vector3(-hw*.45,y,0),Vector3(-hw*.45,y+.5,0),4.6,Color("6f7270"),12)
			var from=b.verts.size()
			Sign.text(b,0.,0.,0.,"H",.62,Color("e7dfcd"))
			b.place(from,Vector3.ZERO,Basis(Vector3.RIGHT,-PI*.5),Vector3(-hw*.45,y+.53,0))
			b.box(Vector3(hw*.5,y+1.2,-hd*.3),Vector3(5.,2.4,4.),s.wall*.95)
			for k in 4:unit(b,Vector3(hw*(.1+k*.2),y,hd*.5),Vector3(1.7,1.1,1.3),rng)

# --- Large houses -----------------------------------------------------------------------

# How high the roof on them lies, at most.
const PORCH:=7.4

# Columns before the front: where they stand, for collisions. [x, z, radius]
static func columns(s:Dictionary)->Array:
	if s.use!="public" or not s.kind in ["court","museum","theatre","bank"]:return []
	var n=6 if s.w>20. else 4
	var wide=minf(s.w-1.5,20.)
	var out=[]
	for k in n:
		var x=(float(k)/(n-1)-.5)*wide
		if absf(x)>1.4:out.append(Vector3(x,s.d*.5+2.5,.42))
	return out

static func great(b,s:Dictionary,rng:RandomNumberGenerator,top:float):
	var hw=s.w*.5
	var hd=s.d*.5
	var posts=columns(s)
	if not posts.is_empty():
		var high=minf(top-.2,PORCH)
		var stone=s.wall.lerp(Color("efe8d8"),.5)
		var wide=absf(posts[0].x)*2.+1.4
		for c in posts:
			b.rod(Vector3(c.x,-.6,c.y),Vector3(c.x,high-.5,c.y),.4,stone,8,.34)
			b.box(Vector3(c.x,high-.4,c.y),Vector3(1.,.3,1.),stone)
			b.box(Vector3(c.x,.1,c.y),Vector3(1.05,.5,1.05),stone*.94)
		b.box(Vector3(0,high,hd+1.45),Vector3(wide,.55,3.1),stone)
		if s.kind!="theatre":
			# A flat gable over them.
			for z in [hd+3.01,hd+.02]:
				var a=Vector3(-wide*.5,high+.27,z)
				var c=Vector3(wide*.5,high+.27,z)
				var t=Vector3(0,high+2.1,z)
				if z>hd+1.:b.tri(a,c,t,stone*.97)
				else:b.tri(c,a,t,stone*.9)
			for x in [-1.,1.]:
				var a=Vector3(x*(wide*.5+.2),high+.24,hd+3.2)
				var c=Vector3(x*(wide*.5+.2),high+.24,hd)
				var t=Vector3(0,high+2.24,0)
				if x>0.:b.quad(a,c,t+Vector3(0,0,hd),t+Vector3(0,0,hd+3.2),s.trim)
				else:b.quad(c,a,t+Vector3(0,0,hd+3.2),t+Vector3(0,0,hd),s.trim)
	match s.kind:
		"mall":
			lobby(b,s,top)
			# A glass front over the doors, as high as the house, and the name everybody knew.
			var y=Plans.level(s,1)
			block(b,s,0,0.,(y+top)*.5+.6,.9,11.,top-y+1.4,1.8,s.trim)
			b.tag.x=3.
			for i in 4:
				for j in 3:card(b,s,0,(i-1.5)*2.5,y+.9+j*(top-y-.4)/3.,1.82,2.36,(top-y-.4)/3.-.14,Color("44565d"))
			b.tag.x=0.
			Sign.text(b,0.,top+.75,hd+1.84,s.label,.24,Color("e7dfcd"))
			for x in [-1.,1.]:
				for k in 3:
					var u=x*(8.+k*(hw-9.)/3.+1.4)
					card(b,s,0,u,y+2.4,.03,(hw-9.)/3.-.7,3.6,[Color("a8593f"),Color("4f6f7a"),Color("b0924f")][(k+int(x>0.))%3]*rng.randf_range(.8,1.))
		"cinema":
			for k in 3:
				card(b,s,0,(k-1)*s.w*.3,top-2.6,.04,s.w*.24,3.4,DARK)
				card(b,s,0,(k-1)*s.w*.3,top-2.6,.05,s.w*.24-.3,3.1,pick(rng,["8a4a3a","4f6f7a","b0924f","6a3f63"]))
			block(b,s,0,hw-.8,top*.5+1.6,.7,.4,top-1.4,1.3,s.trim)
		"theatre":
			card(b,s,0,0.,top-1.2,.03,s.w*.8,1.6,s.trim)
		"hospital":
			for x in [-1.,1.]:
				b.quad(spot(s,0,x*hw*.7-1.1,top-1.7,.04),spot(s,0,x*hw*.7+1.1,top-1.7,.04),spot(s,0,x*hw*.7+1.1,top-.9,.04),spot(s,0,x*hw*.7-1.1,top-.9,.04),s.trim)
				card(b,s,0,x*hw*.7,top-1.3,.045,.8,2.4,s.trim)
		"university":
			for k in 9:
				if absf(k-4.)<.5:continue
				card(b,s,0,(k-4)*s.w*.11,top*.5,.06,.5,top,s.trim)
			block(b,s,0,0.,top*.5+.9,.35,7.6,top+1.8,.7,s.wall*1.04)
			b.tag.x=3.
			for f in range(1,s.floors):card(b,s,0,0.,Plans.level(s,f)+1.5,.72,5.8,2.,Color("37474f"))
			b.tag.x=0.
		"sports":
			var n=roundi(s.w/3.6)
			for k in n:
				b.tag.x=3.
				card(b,s,0,((k+.5)/n-.5)*s.w,top-1.3,.03,s.w/n-.5,1.6,Color("4d5f66"))
				b.tag.x=0.
		"post","bank":card(b,s,0,0.,Plans.level(s,1)-.1,.05,s.w,.7,s.trim)
