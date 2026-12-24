extends RefCounted
# What makes a room somebody's room: the pieces only one trade has, the things that lie on
# tables and shelves, what hangs on the walls and what lies on the floor. Sizes stand in
# world/plans.gd; world/rooms.gd calls this for every piece it does not draw itself.
# Each piece in its own frame: x along the wall, its back at -z, on the floor.
const WOOD:=Color("8a6844")
const OAK:=Color("6d4e33")
const PINE:=Color("b08d5c")
const WHITE:=Color("dcd9cf")
const STEEL:=Color("8e9598")
const DARK:=Color("2b2e30")
const RED:=Color("a8412f")
const BLUE:=Color("35557a")
const YELLOW:=Color("d0a13c")
const LEAF:=Color("54703c")
const PAPERS:=["d8d2c0","c9bd9d","e2ddcf"]
const CLOTH:=["7d4f46","5d6f7d","7d7a52","8a7a62","54655a","84606f"]
const GOODS:=["b5483a","d0a13c","4f7a55","3f6a8c","d9d0b8","8a4a6a","c9723a","6f7f86"]

static func one(rng:RandomNumberGenerator,list:Array)->Color:return Color(list[rng.randi_range(0,list.size()-1)])

# A body lying on something: only the shape under a sheet.
static func covered(b,y:float,z:float,long:float,col:Color):
	b.box(Vector3(0,y+.09,z),Vector3(.5,.18,long*.62),col)
	b.box(Vector3(0,y+.13,z-long*.38),Vector3(.24,.2,.26),col*1.04)
	b.box(Vector3(0,y+.12,z+long*.42),Vector3(.32,.22,.18),col*.96)

static func thing(b,name:String,s:Vector3,rng:RandomNumberGenerator)->bool:
	var w=s.x
	var d=s.y
	var h=s.z
	var back=-d*.5
	var wood=[WOOD,OAK,PINE][rng.randi_range(0,2)]*rng.randf_range(.85,1.08)
	var cloth=one(rng,CLOTH)
	var box=func(x:float,y:float,z:float,sx:float,sy:float,sz:float,col:Color):b.box(Vector3(x,y,z),Vector3(sx,sy,sz),col)
	var rod=func(x0:float,y0:float,z0:float,x1:float,y1:float,z1:float,r:float,col:Color,n:=7):b.rod(Vector3(x0,y0,z0),Vector3(x1,y1,z1),r,col,n)
	var legs=func(high:float,col:Color,t:=.05):
		for x in [-1.,1.]:for z in [-1.,1.]:b.box(Vector3(x*(w*.5-t),high*.5,z*(d*.5-t)),Vector3(t,high,t),col)
	match name:
		# --- At home
		"potplant":
			rod.call(0.,0.,0.,0.,.3,0.,w*.34,Color("9a5a3f"),8)
			box.call(0.,.3,0.,w*.5,.02,w*.5,Color("4b3a2a"))
			# Dried up long ago, but for a few.
			var green=LEAF if rng.randf()<.3 else Color("8a7444")
			for k in 7:
				var a=Basis(Vector3.UP,k*.9+rng.randf()*.4)
				b.box(Vector3(0,.32,0)+a*Vector3(.12,.24+.05*(k%3),0),Vector3(.05,.5,.13),green*rng.randf_range(.8,1.15),a*Basis(Vector3.BACK,-.45-.1*(k%3)))
		"floorlamp":
			rod.call(0.,0.,0.,0.,.04,0.,.16,DARK,8)
			rod.call(0.,0.,0.,0.,1.4,0.,.02,DARK,4)
			b.rod(Vector3(0,1.35,0),Vector3(0,1.66,0),.21,Color("cdbb8f"),8,.13)
		"standclock":
			box.call(0.,h*.5,0.,w*.8,h,d*.8,OAK)
			box.call(0.,.14,0.,w,.28,d,OAK*.9)
			box.call(0.,h-.24,0.,w,.46,d,OAK*.95)
			box.call(0.,h-.24,d*.5+.006,.28,.28,.012,WHITE)
			box.call(.03,h-.2,d*.5+.016,.02,.12,.01,DARK)
			box.call(0.,.86,d*.4+.006,.2,.7,.012,DARK)
			box.call(.03,.66,d*.4+.016,.1,.1,.01,YELLOW)
		"toybox":
			box.call(0.,.2,0.,w,.4,d,Color("4f7a9a"))
			box.call(0.,.41,0.,w-.08,.02,d-.08,DARK)
			for k in 6:box.call(rng.randf_range(-.24,.24),.44+rng.randf()*.06,rng.randf_range(-.14,.14),.12,.12,.12,one(rng,GOODS))
			box.call(w*.5+.12,.06,.1,.14,.1,.24,RED)
			for x in [-.06,.06]:box.call(w*.5+.12+x,.03,.18,.03,.07,.07,DARK)
			box.call(-w*.3,.47,.02,.13,.2,.1,Color("a87f4c"))
			box.call(-w*.3,.62,.02,.15,.13,.12,Color("b78d57"))
		"crib":
			box.call(0.,.4,0.,w-.06,.1,d-.06,WHITE)
			legs.call(h,WHITE*.95)
			for z in [-1.,1.]:box.call(0.,h-.03,z*(d*.5-.03),w,.05,.05,WHITE*.95)
			for x in [-1.,1.]:
				box.call(x*(w*.5-.03),h-.03,0.,.04,.05,d,WHITE*.95)
				for k in 8:box.call(x*(w*.5-.03),.62,(k-3.5)*d/8.5,.02,.5,.02,WHITE*.9)
			box.call(.04,.49,.1,w*.7,.08,d*.5,Color("a9c0c9"))
		"piano":
			box.call(0.,.5,-.08,w,1.,d*.55,Color("3a2a20"))
			box.call(0.,1.02,-.08,w+.03,.04,d*.6,Color("2f221a"))
			box.call(0.,.66,.16,w,.12,.32,Color("3a2a20"))
			box.call(0.,.73,.19,w-.1,.015,.18,WHITE)
			for k in 14:if k%7!=2 and k%7!=6:box.call(-w*.44+k*w*.066,.745,.15,.03,.02,.1,DARK)
			for x in [-.6,.6]:box.call(x,.32,.26,.07,.64,.07,Color("2f221a"))
			box.call(.05,.88,.07,.44,.26,.02,Color("d8d2c0"))
			box.call(0.,.46,.66,.6,.07,.3,Color("7a2f2b"))
			for x in [-.24,.24]:box.call(x,.22,.66,.05,.44,.24,DARK)
		"aquarium":
			box.call(0.,.36,0.,w,.72,d,wood)
			box.call(0.,1.,0.,w-.04,.5,d-.04,Color("6f8f86"))
			box.call(0.,.79,0.,w-.06,.08,d-.02,Color("a99a6a"))
			box.call(0.,1.26,0.,w,.04,d,DARK)
			for k in 3:box.call((k-1)*.24,.95,d*.5-.01,.05,.2,.01,LEAF)
		"mirror":
			b.box(Vector3(0,h*.5,0),Vector3(w,h,.05),wood,Basis(Vector3.RIGHT,-.1))
			b.box(Vector3(0,h*.5,.032),Vector3(w-.1,h-.12,.01),Color("9db1b5"),Basis(Vector3.RIGHT,-.1))
			for x in [-1.,1.]:b.rod(Vector3(x*w*.4,h*.75,-.03),Vector3(x*w*.4,0,back),.018,wood*.8,4)
		"sewing":
			box.call(0.,h-.26,0.,w,.05,d,OAK)
			for x in [-1.,1.]:for k in 3:b.rod(Vector3(x*w*.42,.02,(k-1)*.14),Vector3(x*w*.42,h-.3,(1-k)*.1),.015,DARK,4)
			box.call(0.,.1,0.,w*.55,.03,.24,DARK)
			box.call(.05,h-.21,0.,.42,.05,.18,DARK)
			box.call(.05,h-.03,0.,.4,.08,.09,DARK)
			box.call(.2,h-.13,0.,.08,.2,.1,DARK)
			box.call(-.12,h-.12,0.,.05,.14,.05,DARK)
			b.rod(Vector3(.27,h-.07,0),Vector3(.3,h-.07,0),.07,STEEL,8)
			box.call(-.22,h-.22,.08,.36,.03,.26,cloth)
		"bin":
			b.rod(Vector3.ZERO,Vector3(0,h,0),w*.38,STEEL*.8,8,w*.46)
			for k in 4:box.call(rng.randf_range(-.08,.08),h+rng.randf_range(-.03,.05),rng.randf_range(-.08,.08),.13,.08,.12,one(rng,PAPERS+["b5483a","6f7f86"]))
			if rng.randf()<.6:box.call(w*.5+.1,.04,.08,.14,.08,.12,one(rng,PAPERS))
		"stool":
			b.rod(Vector3(0,h-.05,0),Vector3(0,h,0),w*.45,wood,8)
			for k in 3:
				var a=Vector2.from_angle(k*TAU/3.)*w*.4
				b.rod(Vector3(a.x*.6,h-.05,a.y*.6),Vector3(a.x,0,a.y),.02,wood*.8,4)
		"basket":
			b.rod(Vector3.ZERO,Vector3(0,h,0),w*.34,Color("a98a55"),9,w*.46)
			for k in 4:box.call(rng.randf_range(-.1,.1),h+.02,rng.randf_range(-.1,.1),.2,.12,.18,one(rng,CLOTH))
		"broom":
			b.rod(Vector3(0,.2,.08),Vector3(0,1.5,back+.02),.014,PINE,4)
			b.box(Vector3(0,.13,.1),Vector3(.26,.24,.08),Color("b39a55"),Basis(Vector3.RIGHT,-.14))
			b.rod(Vector3(.24,0,0),Vector3(.24,.26,0),.12,BLUE,8,.15)
		"washtub":
			b.rod(Vector3.ZERO,Vector3(0,.26,0),w*.4,STEEL,10,w*.48)
			box.call(0.,.24,0.,w*.62,.02,w*.62,Color("5d6a60"))
			b.box(Vector3(.05,.36,-.05),Vector3(.34,.5,.03),PINE,Basis(Vector3.RIGHT,-.4))
		"ladder":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.44,0,d*.4),Vector3(x*w*.38,h,back+.03),.025,PINE,4)
			for k in 6:
				var t=(k+.6)/6.4
				box.call(0.,h*t,lerpf(d*.4,back+.03,t),w*.84,.03,.05,PINE*.9)
		"bike":
			for x in [-.52,.52]:
				for k in 8:
					var a=Vector2.from_angle(k*TAU/8.)*.33
					var c=Vector2.from_angle((k+1)*TAU/8.)*.33
					b.rod(Vector3(x+a.x,.33+a.y,0),Vector3(x+c.x,.33+c.y,0),.022,DARK,4)
			for q in [[-.52,.33,-.14,.78],[-.14,.78,.3,.74],[.3,.74,.04,.3],[.04,.3,-.14,.78],[-.52,.33,.04,.3],[.52,.33,.34,.92]]:b.rod(Vector3(q[0],q[1],0),Vector3(q[2],q[3],0),.02,RED,4)
			box.call(-.17,.86,0.,.24,.06,.13,DARK)
			box.call(.34,.94,0.,.04,.03,.5,STEEL)
		"pram":
			b.box(Vector3(0,.62,0),Vector3(w*.8,.26,d*.8),Color("3f4f66"))
			b.rod(Vector3(-w*.22,.72,-d*.36),Vector3(-w*.22,.72,d*.36),.26,Color("35445a"),8)
			for x in [-.26,.26]:for z in [-.2,.2]:b.rod(Vector3(x,.15,z-.015),Vector3(x,.15,z+.015),.15,DARK,8)
			b.rod(Vector3(w*.34,.7,0),Vector3(w*.56,.98,0),.02,STEEL,4)
			box.call(w*.56,.98,0.,.04,.03,d*.7,DARK)
		"woodstove":
			box.call(0.,.42,0.,w,.6,d,Color("33363a"))
			box.call(0.,.74,0.,w+.05,.04,d+.05,Color("26282b"))
			legs.call(.14,DARK)
			box.call(0.,.42,d*.5+.008,w*.5,.3,.014,Color("4a4038"))
			b.rod(Vector3(0,.74,back+.12),Vector3(0,h,back+.12),.07,Color("3a3d41"),8)
			for k in 4:b.rod(Vector3(w*.5+.12,.06+(k/2)*.11,-.16+.02*k),Vector3(w*.5+.12+.02*(k%2),.06+(k/2)*.11,.2),.055,OAK,6)
		"radio":
			box.call(0.,.36,0.,w,.72,d,wood)
			box.call(0.,.92,0.,w*.86,.4,d*.8,Color("6b4a30"))
			box.call(-.08,.92,d*.4+.006,w*.46,.28,.012,Color("b39a6a"))
			for y in [.84,1.]:b.rod(Vector3(w*.3,y,d*.4),Vector3(w*.3,y,d*.4+.03),.035,WHITE,7)
		# --- Counters, halls, waiting
		"reception":
			box.call(0.,.52,.1,w,1.04,d*.5,wood)
			box.call(0.,1.07,.06,w+.08,.06,d*.72,DARK)
			for k in 4:box.call((k-1.5)*w/4.,.52,.1+d*.25+.006,w/4.-.06,.84,.012,wood*1.14)
			box.call(w*.26,1.24,-.02,.4,.3,.05,DARK)
			box.call(-w*.3,1.13,.1,.12,.06,.12,YELLOW)
			box.call(-.05,1.115,.12,.42,.03,.3,one(rng,PAPERS))
			box.call(w*.1,1.14,.2,.24,.08,.2,Color("3a3d41"))
		"keys":
			b.tag.x=10.
			box.call(0.,1.35,back+.05,w,.9,.1,OAK)
			for j in 4:for i in 6:
				box.call((i-2.5)*w/6.4,1.05+j*.2,back+.104,w/7.6,.15,.01,OAK*.6)
				if rng.randf()<.5:box.call((i-2.5)*w/6.4,1.04+j*.2,back+.12,.03,.09,.02,YELLOW)
			b.tag.x=0.
		"luggage":
			b.box(Vector3(-w*.2,.32,0),Vector3(.5,.62,.26),one(rng,["6b4a34","35445a","7a3b34","4c5a48"]))
			b.box(Vector3(w*.24,.2,.05),Vector3(.52,.38,.42),one(rng,["6b4a34","35445a","7a3b34","4c5a48"]),Basis(Vector3.UP,.25))
			b.box(Vector3(w*.22,.5,.04),Vector3(.4,.22,.3),one(rng,["8a6a3f","4f5f6f","5c6343"]),Basis(Vector3.UP,-.2))
			box.call(-w*.2,.66,0.,.16,.05,.04,DARK)
			for y in [.12,.52]:box.call(-w*.2,y,.135,.5,.03,.01,YELLOW*.7)
		"trolley":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.42,.2,back+.05),Vector3(x*w*.42,h,back),.02,STEEL,4)
			box.call(0.,h,back,w*.9,.04,.04,DARK)
			box.call(0.,.2,0.,w,.04,d,STEEL)
			for x in [-1.,1.]:for z in [-1.,1.]:b.rod(Vector3(x*w*.4-.02,.08,z*d*.38),Vector3(x*w*.4+.02,.08,z*d*.38),.08,DARK,7)
			if rng.randf()<.7:box.call(.04,.4,.02,w*.7,.36,d*.6,one(rng,["6b4a34","35445a","7a3b34"]))
		"checkin":
			box.call(-w*.18,.54,.05,w*.6,1.08,.5,Color("c9cdd0"))
			box.call(-w*.18,1.1,.05,w*.64,.05,.62,BLUE)
			box.call(-w*.18,.5,.31,w*.5,.5,.01,BLUE)
			box.call(-w*.1,1.27,-.05,.38,.28,.04,DARK)
			box.call(w*.32,.24,0.,.56,.44,d,STEEL*.8)
			box.call(w*.32,.47,0.,.5,.03,d,DARK)
			box.call(-w*.18,2.02,-.05,w*.6,.34,.08,Color("1f2e3f"))
			for k in 2:box.call(-w*.18,2.08-k*.12,-.005,w*.46,.05,.01,YELLOW if k==0 else WHITE)
			for x in [-w*.44,w*.08]:b.rod(Vector3(x,1.,-.06),Vector3(x,1.9,-.06),.025,STEEL,4)
		"timetable":
			b.tag.x=10.
			box.call(0.,1.5,back+.05,w,1.,.1,Color("17212b"))
			box.call(0.,1.93,back+.105,w-.1,.1,.01,YELLOW)
			for j in 6:
				# Most of the flaps have dropped to nothing.
				for q in [[-.36,.2],[-.1,.26],[.2,.14],[.38,.12]]:if rng.randf()<.62:box.call(q[0]*w,1.76-j*.13,back+.106,q[1]*w,.05,.01,WHITE if q[0]<.3 else (RED if rng.randf()<.7 else LEAF))
			b.tag.x=0.
		"seats":
			for k in 4:
				var x=(k-1.5)*w/4.1
				b.box(Vector3(x,.43,.02),Vector3(w/4.6,.05,.44),cloth,Basis(Vector3.RIGHT,-.06))
				b.box(Vector3(x,.7,back+.12),Vector3(w/4.6,.44,.05),cloth*.92,Basis(Vector3.RIGHT,-.14))
			box.call(0.,.36,-.02,w,.06,.08,STEEL)
			for x in [-.36,.36]:
				box.call(x*w,.18,-.02,.06,.36,.06,STEEL)
				box.call(x*w,.03,-.02,.08,.05,d*.8,STEEL)
			if rng.randf()<.35:b.box(Vector3((rng.randi_range(0,3)-1.5)*w/4.1,.5,.02),Vector3(.3,.1,.24),one(rng,["8a6a3f","4f5f6f","7a3b34"]),Basis(Vector3.UP,rng.randf()))
		"booth":
			box.call(0.,.52,.08,w,1.04,d*.7,wood)
			box.call(0.,1.06,.08,w+.04,.05,d*.9,DARK)
			box.call(0.,1.56,.2,w-.1,.92,.02,Color("8fa7ab"))
			box.call(0.,2.06,.1,w,.12,d*.7,wood*.85)
			for x in [-1.,0.,1.]:box.call(x*(w*.5-.03),1.55,.2,.06,.98,.06,wood*.85)
			box.call(0.,1.16,.22,.34,.14,.03,DARK)
			box.call(w*.26,1.2,-.1,.3,.24,.26,DARK)
		"vending":
			box.call(0.,h*.5,0.,w,h,d,Color(["8a2f2b","2f5a7a","3a5f46"][rng.randi_range(0,2)]))
			box.call(-w*.12,1.12,d*.5+.006,w*.62,1.1,.012,Color("20282c"))
			for j in 4:for i in 3:if rng.randf()<.3:box.call(-w*.3+i*.18,.76+j*.27,d*.5+.016,.09,.16,.01,one(rng,GOODS))
			box.call(w*.34,1.2,d*.5+.01,.14,.4,.02,STEEL)
			box.call(-w*.1,.3,d*.5+.01,w*.5,.2,.02,DARK)
			# Broken open.
			if rng.randf()<.5:for k in 5:box.call(rng.randf_range(-.4,.4),.01,d*.5+rng.randf_range(.05,.4),.08,.015,.06,Color("a9bcc0"))
		"watercooler":
			box.call(0.,.45,0.,w,.9,d,WHITE)
			b.rod(Vector3(0,.92,0),Vector3(0,h,0),w*.4,Color("8fb4c4"),8)
			box.call(0.,.7,d*.5+.02,.16,.1,.05,DARK)
		"scanner":
			box.call(0.,.36,0.,w,.5,d*.7,STEEL*.7)
			box.call(0.,.63,0.,w,.04,d*.56,DARK)
			box.call(0.,.98,0.,w*.42,.78,d*.9,Color("c9cdc9"))
			for x in [-1.,1.]:box.call(x*w*.212,.86,0.,.012,.4,d*.58,Color("3a3d41"))
			b.box(Vector3(w*.36,.78,.05),Vector3(.44,.2,.34),one(rng,["6b4a34","35445a","7a3b34"]),Basis(Vector3.UP,.3))
			box.call(-w*.38,.72,0.,.4,.12,.3,Color("6f7f86"))
			box.call(.1,1.52,-d*.3,.44,.32,.05,DARK)
		"gatearch":
			for x in [-1.,1.]:box.call(x*(w*.5-.05),1.05,0.,.1,2.1,d,Color("b9c0c0"))
			box.call(0.,2.12,0.,w,.16,d,Color("b9c0c0"))
			box.call(0.,2.12,d*.5+.006,.3,.06,.01,RED)
		"postboxes":
			b.tag.x=10.
			box.call(0.,1.25,back+.06,w,.8,.12,STEEL*.9)
			for j in 3:for i in 5:
				var open=rng.randf()<.2
				box.call((i-2)*w/5.2,1.01+j*.25,back+.126+(.06 if open else 0.),w/6.,.2,.01 if not open else .12,STEEL*(1.15 if not open else .6))
				if rng.randf()<.35:box.call((i-2)*w/5.2,1.07+j*.25,back+.15,w/8.,.02,.06,one(rng,PAPERS))
			b.tag.x=0.
		# --- Hospital
		"hbed":
			box.call(0.,.5,0.,w-.08,.08,d-.1,STEEL)
			box.call(0.,.6,.04,w-.1,.14,d-.16,WHITE)
			box.call(0.,.72,back+.36,.6,.1,.34,WHITE*1.02)
			for z in [-1.,1.]:box.call(0.,.62,z*(d*.5-.04),w-.04,.56,.04,WHITE*.9)
			legs.call(.5,STEEL)
			for x in [-1.,1.]:box.call(x*(w*.5-.03),.76,.1,.03,.05,d*.5,STEEL)
			if rng.randf()<.2:covered(b,.67,.08,d*.9,WHITE*.93)
			else:b.box(Vector3(.05,.69,.35),Vector3(w-.14,.07,d*.42),Color("8fb0b4"),Basis(Vector3.UP,rng.randf_range(-.15,.15)))
			b.rod(Vector3(w*.5+.02,0,back+.3),Vector3(w*.5+.02,1.7,back+.3),.014,STEEL,4)
			box.call(w*.5+.02,1.55,back+.3,.12,.22,.05,Color("d9c98f"))
		"curtain":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.48,0,0),Vector3(x*w*.48,h,0),.018,STEEL,4)
			box.call(0.,h,0.,w,.03,.03,STEEL)
			for k in 5:box.call((k-2)*w/5.4,h*.55,.02*(k%2),w/5.6,h*.78,.03,Color("8fb0a4")*(1. if k%2 else .9))
		"wheelchair":
			box.call(0.,.48,0.,w*.62,.06,.46,Color("35445a"))
			box.call(0.,.78,back+.16,w*.62,.52,.05,Color("35445a"))
			for x in [-1.,1.]:
				b.rod(Vector3(x*w*.4-.02,.3,-.08),Vector3(x*w*.4+.02,.3,-.08),.3,DARK,10)
				b.rod(Vector3(x*w*.3,.08,.34),Vector3(x*w*.3+.03,.08,.34),.08,DARK,7)
				box.call(x*w*.34,.68,0.,.05,.04,.42,DARK)
				b.rod(Vector3(x*w*.3,.95,back+.14),Vector3(x*w*.3,.98,back-.02),.018,DARK,4)
			box.call(0.,.14,.42,.36,.03,.16,STEEL)
		"optable":
			b.rod(Vector3.ZERO,Vector3(0,.75,0),.16,STEEL,8)
			box.call(0.,.05,0.,w*.6,.1,.7,STEEL*.8)
			box.call(0.,.82,0.,w*.62,.12,d,Color("5b7f78"))
			if rng.randf()<.4:covered(b,.88,0.,d*.92,Color("8fb0a4"))
			else:box.call(.05,.885,.2,.36,.012,.5,Color("6b2a24"))
			b.rod(Vector3(w*.48,0,-.5),Vector3(w*.48,1.95,-.5),.03,WHITE,6)
			b.rod(Vector3(w*.48,1.95,-.5),Vector3(0,2.05,-.2),.025,WHITE,5)
			b.rod(Vector3(0,1.9,-.2),Vector3(0,2.03,-.2),.34,WHITE,10)
			for k in 5:
				var a=Vector2.from_angle(k*TAU/5.)*.2
				b.rod(Vector3(a.x,1.88,a.y-.2),Vector3(a.x,1.91,a.y-.2),.07,YELLOW,6)
		"monitor":
			box.call(0.,.06,0.,w,.06,d,DARK)
			b.rod(Vector3.ZERO,Vector3(0,1.,0),.03,STEEL,5)
			box.call(0.,.62,0.,w*.8,.3,d*.7,WHITE*.92)
			box.call(0.,1.16,0.,w*.86,.38,.24,WHITE*.9)
			box.call(0.,1.18,.126,w*.66,.26,.01,Color("14201b"))
			b.rod(Vector3(w*.3,.6,.1),Vector3(w*.5,.1,.3),.012,DARK,4)
		"xray":
			box.call(0.,.62,.1,w,.12,d*.6,Color("c9cdc9"))
			box.call(0.,.3,.1,w*.4,.56,d*.4,STEEL*.9)
			b.rod(Vector3(-w*.4,0,back+.1),Vector3(-w*.4,2.,back+.1),.06,WHITE,7)
			b.rod(Vector3(-w*.4,1.9,back+.1),Vector3(0,1.9,.1),.045,WHITE,6)
			box.call(0.,1.72,.1,.42,.34,.42,Color("b9bfbc"))
			b.rod(Vector3(0,1.44,.1),Vector3(0,1.56,.1),.12,DARK,8)
			box.call(w*.3,1.4,back+.03,.7,.46,.05,Color("9db1b5"))
		"instruments":
			box.call(0.,h-.03,0.,w,.04,d,STEEL)
			box.call(0.,.3,0.,w,.03,d,STEEL)
			legs.call(h,STEEL,.03)
			for k in 6:box.call(-w*.38+k*w*.15,h,rng.randf_range(-.06,.06),.02,.012,.16,Color("c9d0d2"))
			box.call(w*.22,h+.04,back+.12,.16,.08,.12,WHITE)
		# --- School, sport
		"labbench":
			box.call(0.,h-.04,0.,w,.08,d,Color("3c4144"))
			box.call(0.,(h-.08)*.5,0.,w-.2,h-.08,d-.24,WHITE*.85)
			box.call(-w*.3,h+.005,0.,.36,.012,.3,STEEL)
			b.rod(Vector3(-w*.3,h,-.2),Vector3(-w*.3,h+.3,-.2),.015,STEEL,4)
			for k in 5:
				var x=-.05+k*.2
				var c=[Color("7fa4a0"),Color("b08a4a"),Color("8a5f86")][k%3]
				if rng.randf()<.7:b.rod(Vector3(x,h,.1*(k%2)),Vector3(x,h+.18,.1*(k%2)),.05,c,6,.018)
			box.call(w*.4,h+.12,-.05,.14,.24,.18,DARK)
		"vaultbox":
			for k in 4:b.box(Vector3(0,.13+k*.25,0),Vector3(w-k*.1,.23,d-k*.06),PINE*(1. if k%2 else .9))
			box.call(0.,h,0.,w-.34,.12,d-.2,Color("7a4a34"))
		"mats":
			for k in 4:b.box(Vector3(rng.randf_range(-.04,.04),.06+k*.09,rng.randf_range(-.04,.04)),Vector3(w-.1,.08,d-.1),[BLUE,Color("4a6a52")][k%2],Basis(Vector3.UP,rng.randf_range(-.05,.05)))
		"weights":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.36,0,0),Vector3(x*w*.36,1.15,0),.035,DARK,5)
			box.call(0.,.45,.16,.32,.1,d*.8,Color("7a2f2b"))
			b.rod(Vector3(-w*.56,1.12,0),Vector3(w*.56,1.12,0),.018,STEEL,5)
			for x in [-1.,1.]:for k in 2:b.rod(Vector3(x*w*(.47+k*.05),1.12,0),Vector3(x*w*(.49+k*.05),1.12,0),.22-.05*k,DARK,10)
		"ballrack":
			legs.call(h,STEEL,.04)
			for y in [.3,.75]:
				box.call(0.,y,0.,w,.03,d,STEEL)
				for k in 5:if rng.randf()<.6:
					var c=[Color("b0622f"),WHITE,Color("a9823a")][rng.randi_range(0,2)]
					b.rod(Vector3((k-2)*w*.19,y+.02,0),Vector3((k-2)*w*.19,y+.13,0),.07,c,7,.11)
					b.rod(Vector3((k-2)*w*.19,y+.13,0),Vector3((k-2)*w*.19,y+.24,0),.11,c,7,.06)
		"goalpost":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.48,0,0),Vector3(x*w*.48,h,0),.04,WHITE,5)
			b.rod(Vector3(-w*.48,h,0),Vector3(w*.48,h,0),.04,WHITE,5)
			for k in 6:b.rod(Vector3((k-2.5)*w*.18,h,0),Vector3((k-2.5)*w*.18,0,back),.008,WHITE*.8,3)
		# --- Offices, bank, court
		"cubicle":
			for q in [[0.,back+.03,w,.05],[-w*.5+.03,0.,.05,d]]:box.call(q[0],h*.5,q[1],q[2],h,q[3],Color("7f8b93"))
			box.call(.03,.72,back+.36,w-.1,.05,.62,WHITE*.92)
			box.call(-.1,.92,back+.24,.46,.32,.05,DARK)
			box.call(-.1,.755,back+.48,.4,.02,.14,DARK)
			box.call(w*.3,.79,back+.36,.22,.08,.3,one(rng,PAPERS))
			box.call(.05,.45,.25,.42,.06,.42,cloth)
			box.call(.05,.74,.46,.42,.46,.05,cloth*.9)
			b.rod(Vector3(.05,0,.25),Vector3(.05,.42,.25),.03,DARK,5)
			box.call(w*.2,1.1,back+.062,.16,.2,.01,one(rng,["d8d2c0","d0a13c","8fb0b4"]))
			box.call(-w*.3,1.12,back+.062,.12,.14,.01,one(rng,["d8d2c0","b5483a","8fb0b4"]))
		"copier":
			box.call(0.,.46,0.,w,.92,d,Color("b9bfbc"))
			b.box(Vector3(0,1.02,-.04),Vector3(w,.1,d*.8),Color("8e9598"),Basis(Vector3.RIGHT,-.14 if rng.randf()<.5 else 0.))
			box.call(w*.5+.1,.6,0.,.22,.03,d*.6,WHITE)
			for k in 3:box.call(rng.randf_range(-.4,.5),.008+.002*k,d*.5+rng.randf_range(.05,.3),.2,.004,.28,one(rng,PAPERS))
		"meeting":
			box.call(0.,h-.03,0.,w,.06,d,OAK)
			for x in [-1.,1.]:box.call(x*w*.36,h*.5-.03,0.,.12,h-.06,d*.6,OAK*.8)
			for x in [-1,0,1]:for z in [-1.,1.]:
				if rng.randf()<.15:continue
				var a=Vector3(x*w*.31+rng.randf_range(-.05,.05),0,z*(d*.5+.12))
				b.box(a+Vector3(0,.45,0),Vector3(.42,.06,.4),DARK)
				b.box(a+Vector3(0,.72,z*.2),Vector3(.42,.46,.05),DARK*1.1)
				b.rod(a,a+Vector3(0,.42,0),.03,STEEL,5)
			for k in 5:box.call(rng.randf_range(-w*.4,w*.4),h+.01,rng.randf_range(-d*.3,d*.3),.2,.012,.27,one(rng,PAPERS))
			b.rod(Vector3(.1,h,0),Vector3(.1,h+.2,0),.06,Color("8fb4c4"),7)
		"whiteboard":
			b.tag.x=10.
			box.call(0.,1.5,back+.03,w,1.,.04,STEEL)
			box.call(0.,1.5,back+.054,w-.08,.92,.01,Color("e6e6df"))
			for k in 6:b.box(Vector3(rng.randf_range(-w*.36,w*.36),rng.randf_range(1.15,1.85),back+.062),Vector3(rng.randf_range(.14,.5),.02,.006),[RED,BLUE,DARK][k%3],Basis(Vector3.BACK,rng.randf_range(-.3,.3)))
			b.tag.x=0.
		"server":
			box.call(0.,h*.5,0.,w,h,d,Color("26292c"))
			for k in 9:
				box.call(0.,.2+k*.2,d*.5+.006,w-.1,.15,.012,Color("3a3f43"))
				box.call(w*.3,.2+k*.2,d*.5+.016,.03,.02,.01,[LEAF,YELLOW,DARK][rng.randi_range(0,2)])
			b.rod(Vector3(-w*.3,1.9,d*.5+.02),Vector3(-w*.36,.3,d*.5+.1),.015,BLUE,4)
		"safe":
			box.call(0.,h*.5,0.,w,h,d,Color("565d60"))
			var open=rng.randf()<.35
			if open:
				box.call(0.,h*.5,d*.5+.004,w-.2,h-.2,.01,DARK)
				b.box(Vector3(-w*.5+.06,h*.5,d*.5+.4),Vector3(.14,h-.2,w-.24),Color("687074"))
			else:
				box.call(0.,h*.5,d*.5+.04,w-.18,h-.18,.08,Color("687074"))
				b.rod(Vector3(-.12,h*.52,d*.5+.08),Vector3(-.12,h*.52,d*.5+.13),.17,STEEL,9)
				b.rod(Vector3(.26,h*.52,d*.5+.08),Vector3(.26,h*.52,d*.5+.12),.07,DARK,8)
		"boxes":
			box.call(0.,h*.5,0.,w,h,d,Color("77705a"))
			for j in 8:for i in 6:
				var out=rng.randf()<.14
				box.call((i-2.5)*w/6.2,.16+j*.23,d*.5+(.09 if out else .006),w/6.9,.19,.18 if out else .012,Color("a3997a")*rng.randf_range(.9,1.08))
		"judge":
			box.call(0.,.12,0.,w,.24,d,OAK*.8)
			box.call(0.,.78,.2,w,1.1,.3,OAK)
			box.call(0.,1.35,.2,w+.08,.06,.46,OAK*.8)
			for k in 3:box.call((k-1)*w/3.2,.8,.356,w/3.6,.8,.012,OAK*1.2)
			box.call(0.,1.,-.2,.6,1.3,.1,Color("7a2f2b"))
			b.rod(Vector3(w*.2,1.39,.2),Vector3(w*.34,1.39,.2),.03,PINE,5)
			box.call(-w*.2,1.4,.2,.3,.05,.22,Color("7a2f2b"))
		"dock":
			for q in [[0.,d*.5-.03,w,.05],[0.,back+.03,w,.05],[-w*.5+.03,0.,.05,d]]:
				box.call(q[0],h-.04,q[1],q[2],.07,q[3],OAK)
				box.call(q[0],.45,q[1],q[2]*.98,.8,q[3]*.98,OAK*1.1)
			box.call(0.,.44,-.1,.5,.06,.36,PINE)
		# --- Cinema, theatre, museum
		"silver":
			b.tag.x=10.
			box.call(0.,1.42,back+.04,w,1.6,.05,Color("d9dad4"))
			for x in [-1.,1.]:box.call(x*(w*.5+.08),1.4,back+.05,.22,1.9,.08,Color("6a2f35"))
			# Torn across.
			b.box(Vector3(.3,1.3,back+.07),Vector3(.05,1.1,.01),DARK,Basis(Vector3.BACK,.4))
			b.tag.x=0.
		"stagebox":
			box.call(0.,.3,0.,w,.6,d,OAK)
			box.call(0.,.61,0.,w,.02,d,PINE*.9)
			box.call(0.,1.5,back+.06,w-.3,1.8,.04,Color("4a5a66"))
			box.call(0.,1.1,back+.09,w-.5,.7,.03,Color("5a6a42"))
			for x in [-1.,1.]:for k in 3:box.call(x*(w*.5-.12-k*.14),1.5,back+.3+.05*(k%2),.15,1.8,.12,Color("7a2430")*(1. if k%2 else .86))
			box.call(0.,2.3,back+.3,w,.24,.12,Color("7a2430"))
			b.box(Vector3(.3,.78,.1),Vector3(.44,.3,.4),PINE,Basis(Vector3.UP,.5))
			box.call(-w*.24,1.,-.1,.4,.05,.4,OAK)
			for q in [-.16,.16]:box.call(-w*.24+q,.8,-.1,.05,.38,.36,OAK)
		"rowseats":
			for k in 4:
				var x=(k-1.5)*w/4.
				var up=rng.randf()<.5
				b.box(Vector3(x,.46 if not up else .6,.04 if not up else -.08),Vector3(w/4.6,.09,.42),Color("7a2f35"),Basis(Vector3.RIGHT,0. if not up else 1.2))
				b.box(Vector3(x,.78,.3),Vector3(w/4.4,.62,.09),Color("8a383d")*rng.randf_range(.88,1.05),Basis(Vector3.RIGHT,.12))
			for k in 5:box.call((k-2)*w/4.,.36,.08,.05,.66,.42,DARK)
		"projector":
			box.call(0.,.4,0.,w*.4,.8,d*.8,DARK)
			box.call(0.,1.02,0.,w*.6,.44,d*.7,Color("4a5052"))
			b.rod(Vector3(0,1.02,d*.35),Vector3(0,1.02,d*.6),.08,STEEL,8,.11)
			for x in [-.26,.26]:b.rod(Vector3(x,1.42,-.05),Vector3(x,1.42,.02),.24,STEEL*.8,10)
			for k in 3:b.rod(Vector3(w*.46,.03+k*.06,.1),Vector3(w*.46,.08+k*.06,.1),.2,Color("5a5f61"),9)
		"popcorn":
			box.call(0.,.45,0.,w,.9,d,RED)
			for k in 4:box.call((k-1.5)*w/4.,.45,d*.5+.006,w/9.,.86,.01,WHITE)
			box.call(0.,1.2,0.,w-.1,.6,d-.1,Color("8fa7ab"))
			box.call(0.,1.02,0.,w-.16,.2,d-.16,Color("d9c98f"))
			box.call(0.,1.55,0.,w,.1,d,RED)
		"costumes":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.46,0,0),Vector3(x*w*.46,h,0),.025,STEEL,4)
			b.rod(Vector3(-w*.46,h,0),Vector3(w*.46,h,0),.02,STEEL,4)
			for k in 8:if rng.randf()<.8:box.call(-w*.4+k*w*.115,h-.62,0.,.11,rng.randf_range(.8,1.15),d*.8,one(rng,["8a2f3b","3f5a86","b08a3a","4f6f4a","6a4a7a","d8cfb8"]))
			for x in [-1.,1.]:box.call(x*w*.46,.05,0.,.06,.08,d,DARK)
		"makeup":
			box.call(0.,.74,0.,w,.05,d,WHITE*.9)
			legs.call(.72,STEEL,.04)
			box.call(0.,1.24,back+.04,w*.8,.8,.05,Color("9db1b5"))
			for k in 5:for x in [-1.,1.]:if rng.randf()<.8:b.rod(Vector3(x*w*.44,.92+k*.16,back+.04),Vector3(x*w*.44,.92+k*.16,back+.1),.03,Color("e8d9a0"),6)
			for k in 5:box.call((k-2)*.2,.8,.02,.06,.08,.06,one(rng,GOODS))
			b.rod(Vector3(0,0,d*.5+.28),Vector3(0,.46,d*.5+.28),.17,Color("7a2f2b"),8)
		"glasscase":
			box.call(0.,.42,0.,w,.84,d,Color("5a4a3a"))
			box.call(0.,1.08,0.,w-.04,.46,d-.04,Color("9fb4b6"))
			box.call(0.,1.32,0.,w,.03,d,DARK)
			var what=rng.randi_range(0,3)
			if what==0:b.rod(Vector3(0,.86,d*.5-.01),Vector3(0,1.2,d*.5-.01),.1,Color("a5633f"),8,.05)
			elif what==1:for k in 5:box.call((k-2)*.16,.9,d*.5-.01,.07,.07,.02,YELLOW)
			elif what==2:b.box(Vector3(0,1.02,d*.5),Vector3(.6,.05,.02),STEEL,Basis(Vector3.BACK,.5))
			else:box.call(0.,.98,d*.5-.005,.4,.24,.01,Color("cbb98a"))
			box.call(0.,.7,d*.5+.006,.3,.12,.01,WHITE)
		"statue":
			box.call(0.,.3,0.,w,.6,d,Color("b9b3a2"))
			b.rod(Vector3(0,.6,0),Vector3(0,1.25,0),.17,Color("d2ccbb"),8,.13)
			box.call(0.,1.34,0.,.46,.24,.24,Color("d2ccbb"))
			if rng.randf()<.6:b.rod(Vector3(0,1.46,0),Vector3(0,1.76,0),.08,Color("d8d2c2"),7,.1)
			else:b.rod(Vector3(w*.5+.1,.1,.2),Vector3(w*.5+.1,.1,.44),.1,Color("d8d2c2"),7)
			b.box(Vector3(.26,1.2,.06),Vector3(.09,.42,.1),Color("ccc6b5"),Basis(Vector3.BACK,.3))
		"ropes":
			for x in [-1.,1.]:
				b.rod(Vector3(x*w*.46,0,0),Vector3(x*w*.46,h,0),.02,YELLOW,5)
				b.rod(Vector3(x*w*.46,0,0),Vector3(x*w*.46,.03,0),.13,YELLOW*.8,8)
			for k in 6:
				var at=func(t:float)->Vector3:return Vector3(lerpf(-w*.46,w*.46,t),h-.05-.9*t*(1.-t),0)
				b.rod(at.call(k/6.),at.call((k+1)/6.),.022,Color("7a2f35"),4)
		# --- Trades
		"range":
			box.call(0.,.45,0.,w,.9,d,STEEL)
			for k in 4:b.rod(Vector3((k-1.5)*w*.23,.9,0),Vector3((k-1.5)*w*.23,.93,0),.13,DARK,8)
			for k in 2:box.call((k-.5)*w*.48,.46,d*.5+.006,w*.42,.46,.012,DARK)
			box.call(0.,1.98,back+.3,w,.36,.6,STEEL*.9)
			b.rod(Vector3(-w*.35,.93,0),Vector3(-w*.35,1.16,0),.16,Color("9aa2a5"),9)
			if rng.randf()<.6:b.rod(Vector3(w*.12,.93,.02),Vector3(w*.12,1.02,.02),.17,DARK,9)
			for k in 5:box.call((k-2)*w*.17,1.62,back+.05,.05,.3,.03,DARK if k%2 else STEEL)
		"sinks":
			box.call(0.,.45,0.,w,.88,d,STEEL)
			for k in 2:box.call((k-.5)*w*.46,.9,0.,w*.36,.02,d*.6,Color("4f5a5d"))
			b.rod(Vector3(0,.9,back+.08),Vector3(0,1.3,back+.08),.02,STEEL,5)
			b.rod(Vector3(0,1.3,back+.08),Vector3(0,1.24,.05),.018,STEEL,5)
			for k in 6:box.call(w*.36,.93+k*.025,.02,.24,.018,.24,WHITE)
		"freezer":
			box.call(0.,.4,0.,w,.8,d,WHITE*.95)
			box.call(0.,.82,0.,w-.1,.03,d-.14,Color("5f7780"))
			box.call(0.,.84,0.,.05,.04,d-.1,STEEL)
			box.call(0.,.3,d*.5+.006,w-.1,.12,.01,BLUE)
			for k in 4:box.call(rng.randf_range(-w*.4,w*.4),.8,rng.randf_range(-.2,.2),.18,.05,.12,one(rng,GOODS)*.8)
		"produce":
			for k in 3:
				b.box(Vector3((k-1)*w/3.,.62,0),Vector3(w/3.-.04,.2,d-.05),PINE*(.9+.06*k),Basis(Vector3.RIGHT,.2))
				for j in 6:if rng.randf()<.45:b.rod(Vector3((k-1)*w/3.+rng.randf_range(-.16,.16),.7,rng.randf_range(-.24,.24)),Vector3((k-1)*w/3.+rng.randf_range(-.16,.16),.77,rng.randf_range(-.24,.24)),.05,[Color("5a4a2c"),Color("6d4a2f"),Color("4d5a30")][k],6)
			legs.call(.55,PINE*.8)
			box.call(0.,.95,back+.04,.34,.2,.02,Color("2f4a3c"))
		"cart":
			for x in [-1.,1.]:for z in [-1.,1.]:b.rod(Vector3(x*w*.36,.07,z*d*.4-.02),Vector3(x*w*.36,.07,z*d*.4+.02),.07,DARK,7)
			b.box(Vector3(0,.3,0),Vector3(w*.8,.03,d*.86),STEEL)
			for y in [.5,.66,.84]:
				for z in [-1.,1.]:box.call(0.,y,z*d*.45,w*.9,.02,.02,STEEL)
				for x in [-1.,1.]:box.call(x*w*.45,y,0.,.02,.02,d*.9,STEEL)
			for x in [-1.,1.]:for z in [-1.,1.]:box.call(x*w*.45,.6,z*d*.45,.025,.6,.025,STEEL)
			box.call(0.,.96,back-.04,w*.9,.04,.04,RED)
		"press":
			box.call(0.,.4,0.,w,.8,d,Color("4f6a5c"))
			for x in [-1.,1.]:box.call(x*(w*.5-.14),1.3,0.,.24,1.2,d*.7,Color("5f7d6d"))
			box.call(0.,1.86,0.,w,.4,d*.8,Color("5f7d6d"))
			b.rod(Vector3(0,1.1,0),Vector3(0,1.7,0),.13,STEEL,8)
			box.call(0.,1.06,0.,w*.44,.1,d*.5,DARK)
			box.call(0.,.83,0.,w*.5,.06,d*.6,STEEL)
			box.call(w*.5+.03,1.2,d*.2,.08,.34,.24,YELLOW)
			for y in [1.12,1.26]:b.rod(Vector3(w*.5+.06,y,d*.2),Vector3(w*.5+.1,y,d*.2),.035,RED if y<1.2 else LEAF,7)
			for k in 4:b.box(Vector3((k-1.5)*w*.22,1.72,d*.4+.006),Vector3(w*.12,.09,.01),YELLOW if k%2 else DARK,Basis(Vector3.BACK,.5))
		"conveyor":
			for x in [-1.,1.]:for z in [-1.,1.]:box.call(x*w*.42,.34,z*d*.38,.07,.68,.07,DARK)
			for z in [-1.,1.]:box.call(0.,.72,z*d*.46,w,.12,.05,BLUE)
			box.call(0.,.74,0.,w,.04,d*.84,DARK)
			for k in 3:if rng.randf()<.7:b.box(Vector3((k-1)*w*.3,.9,0),Vector3(.38,.28,.34),Color("a98254"),Basis(Vector3.UP,rng.randf_range(-.3,.3)))
		"pallet":
			for k in 5:box.call(0.,.12,(k-2)*d*.21,w,.03,d*.15,PINE*.9)
			for x in [-1.,0.,1.]:box.call(x*w*.42,.05,0.,.1,.1,d,PINE*.75)
			var tall=rng.randi_range(1,3)
			for j in tall:for i in 2:for m in 2:if j<tall-1 or rng.randf()<.7:b.box(Vector3((i-.5)*w*.46,.26+j*.25,(m-.5)*d*.46),Vector3(w*.42,.23,d*.42),Color("b9ab8d")*rng.randf_range(.85,1.05),Basis(Vector3.UP,rng.randf_range(-.06,.06)))
		"forklift":
			box.call(0.,.55,.12,w*.9,.6,d*.52,YELLOW)
			box.call(0.,.66,.62,w*.86,.7,.34,DARK)
			box.call(0.,.96,.24,.46,.1,.44,DARK)
			box.call(0.,1.2,.44,.46,.44,.08,DARK)
			for x in [-1.,1.]:
				for z in [-.42,.56]:b.rod(Vector3(x*w*.36,.24,z),Vector3(x*w*.5,.24,z),.24,DARK,9)
				for z in [-.28,.62]:box.call(x*w*.4,1.42,z,.05,1.2,.05,DARK)
				box.call(x*w*.2,1.05,-.72,.09,1.9,.1,STEEL*.7)
				box.call(x*w*.22,.12,-.95,.12,.05,.55,STEEL*.6)
			box.call(0.,2.02,.17,w*.86,.06,1.,DARK)
			box.call(0.,.4,-.76,w*.6,.4,.06,STEEL*.7)
			b.rod(Vector3(0,.95,-.26),Vector3(0,1.2,-.12),.02,DARK,4)
		"toolchest":
			box.call(0.,.52,0.,w,.86,d,RED)
			for k in 5:
				box.call(0.,.2+k*.16,d*.5+.006,w-.06,.13,.012,RED*1.18)
				box.call(0.,.24+k*.16,d*.5+.02,w*.5,.02,.02,STEEL)
			for x in [-1.,1.]:for z in [-1.,1.]:b.rod(Vector3(x*w*.4-.02,.05,z*d*.36),Vector3(x*w*.4+.02,.05,z*d*.36),.05,DARK,6)
			box.call(-.1,.98,0.,.4,.05,.1,STEEL)
			box.call(.2,.98,.06,.1,.06,.2,DARK)
		"welder":
			for x in [-.11,.11]:
				b.rod(Vector3(x,.08,-.05),Vector3(x,1.15,-.05),.1,BLUE if x<0. else RED,8)
				b.rod(Vector3(x,1.15,-.05),Vector3(x,1.3,-.05),.04,STEEL,6)
			box.call(0.,.06,0.,w,.06,d,DARK)
			for x in [-1.,1.]:b.rod(Vector3(x*w*.5-.02,.12,back+.08),Vector3(x*w*.5+.02,.12,back+.08),.12,DARK,8)
			for k in 7:
				var a=Vector2.from_angle(k*.9)*.14
				var c=Vector2.from_angle((k+1)*.9)*.14
				b.rod(Vector3(a.x,.5+a.y,.12),Vector3(c.x,.5+c.y,.12),.02,DARK,4)
		"engineblock":
			for x in [-1.,1.]:b.rod(Vector3(x*w*.45,0,-d*.3),Vector3(0,1.9,0),.035,YELLOW,5)
			for x in [-1.,1.]:b.rod(Vector3(x*w*.45,0,d*.3),Vector3(0,1.9,0),.035,YELLOW,5)
			b.rod(Vector3(0,1.9,0),Vector3(0,1.15,0),.015,STEEL,4)
			box.call(0.,.9,0.,.5,.4,.36,Color("5a5f5c"))
			box.call(0.,1.13,0.,.42,.08,.24,STEEL)
			for k in 4:b.rod(Vector3((k-1.5)*.11,.86,.18),Vector3((k-1.5)*.11,.78,.3),.028,Color("7d4a34"),5)
		"hosereel":
			b.tag.x=10.
			box.call(0.,1.2,back+.08,w,.8,.16,RED)
			b.rod(Vector3(0,1.2,back+.16),Vector3(0,1.2,back+.2),.3,Color("cdbf9a"),12)
			b.rod(Vector3(0,1.2,back+.2),Vector3(0,1.2,back+.22),.09,RED*.8,8)
			b.tag.x=0.
		"gearrack":
			box.call(0.,1.85,back+.12,w,.05,.24,STEEL)
			for k in 4:
				var x=(k-1.5)*w*.25
				if rng.randf()<.2:continue
				box.call(x,1.3,back+.12,.3,.9,.2,Color("3a3a32"))
				for y in [1.05,1.45]:box.call(x,y,back+.224,.3,.06,.01,YELLOW)
				b.rod(Vector3(x,1.88,back+.13),Vector3(x,2.02,back+.13),.14,RED,8,.08)
				for q in [-.07,.07]:box.call(x+q,.14,.02,.11,.28,.24,DARK)
			box.call(0.,1.,back+.03,w,2.,.04,STEEL*.7)
		"lift":
			for x in [-1.,1.]:
				box.call(x*(w*.5-.14),1.15,0.,.24,2.3,.3,BLUE)
				for z in [-1.,1.]:b.rod(Vector3(x*(w*.5-.25),.9,0),Vector3(x*w*.2,.9,z*d*.4),.05,YELLOW,5)
			box.call(0.,.03,0.,w,.05,.3,STEEL*.6)
			box.call(-w*.5+.14,1.3,.17,.16,.26,.04,DARK)
		"feed":
			for k in 4:b.box(Vector3((k%2-.5)*w*.5,.14+(k/2)*.26,rng.randf_range(-.04,.04)),Vector3(w*.52,.27,d*.8),Color("b09a6a")*rng.randf_range(.85,1.05),Basis(Vector3.UP,rng.randf_range(-.1,.1)))
			box.call(w*.2,.62,.02,.4,.16,.3,Color("a48c5c"))
		"harness":
			box.call(0.,1.7,back+.04,w,.08,.05,OAK)
			for k in 4:
				var x=(k-1.5)*w*.25
				for j in 6:
					var a=Vector2.from_angle(j*TAU/6.)*.13
					var c=Vector2.from_angle((j+1)*TAU/6.)*.13
					b.rod(Vector3(x+a.x,1.45+a.y*1.4,back+.09),Vector3(x+c.x,1.45+c.y*1.4,back+.09),.02,Color("5a3f2a"),4)
			box.call(-w*.3,.7,.02,.1,1.3,.04,STEEL*.8)
			box.call(w*.28,.8,.02,.04,1.5,.04,PINE)
		# --- For fun, and behind the scenes
		"arcade":
			var c=one(rng,["7a3b34","35557a","4a3f6a","3a5f46"])
			for x in [-1.,1.]:box.call(x*(w*.5-.03),.92,-.04,.05,1.84,d*.86,c)
			box.call(0.,.45,-.02,w-.1,.9,d*.74,DARK)
			b.box(Vector3(0,1.26,-.02),Vector3(w-.12,.6,.05),Color("17212b") if rng.randf()<.8 else Color("4f7a8a"),Basis(Vector3.RIGHT,-.3))
			b.box(Vector3(0,.93,.22),Vector3(w-.1,.06,.36),c*1.2,Basis(Vector3.RIGHT,.18))
			box.call(0.,1.72,.04,w-.1,.22,.3,YELLOW)
			b.rod(Vector3(-.16,.95,.24),Vector3(-.16,1.07,.24),.018,DARK,4)
			for k in 3:b.rod(Vector3(.04+k*.1,.95,.24),Vector3(.04+k*.1,.985,.24),.03,[RED,YELLOW,BLUE][k],6)
			box.call(0.,.4,d*.36,.18,.22,.02,STEEL)
		"billiard":
			box.call(0.,.74,0.,w,.16,d,OAK)
			box.call(0.,.825,0.,w-.24,.02,d-.24,Color("3f6f56"))
			for x in [-1.,1.]:for z in [-1.,1.]:box.call(x*(w*.5-.2),.34,z*(d*.5-.2),.16,.68,.16,OAK*.8)
			for x in [-1.,0.,1.]:for z in [-1.,1.]:b.rod(Vector3(x*(w*.5-.1),.8,z*(d*.5-.1)),Vector3(x*(w*.5-.1),.84,z*(d*.5-.1)),.06,DARK,7)
			for k in 7:
				var q=Vector3(rng.randf_range(-.9,.9),.84,rng.randf_range(-.4,.4))
				b.rod(q,q+Vector3(0,.05,0),.028,one(rng,GOODS),6)
			b.rod(Vector3(-.7,.86,.3),Vector3(.6,.86,-.1),.014,PINE,4)
		"jukebox":
			box.call(0.,.6,0.,w,1.2,d,Color("7a3b34"))
			b.rod(Vector3(0,1.15,-d*.5),Vector3(0,1.15,d*.5),w*.5,Color("7a3b34"),12)
			b.rod(Vector3(0,1.15,d*.5),Vector3(0,1.15,d*.5+.02),w*.4,YELLOW,12)
			b.rod(Vector3(0,1.15,d*.5+.02),Vector3(0,1.15,d*.5+.03),w*.32,Color("2b3b40"),12)
			for k in 5:box.call((k-2)*.14,.45,d*.5+.01,.06,.6,.02,STEEL)
			box.call(0.,.84,d*.5+.02,w*.7,.1,.05,WHITE)
		"coffin":
			box.call(0.,.2,0.,w,.4,d,OAK*.7)
			b.box(Vector3(.12,.5,.04),Vector3(w,.1,d),OAK*.85,Basis(Vector3.UP,.16)*Basis(Vector3.BACK,.12))
			box.call(.14,.58,-.3,.08,.03,.6,YELLOW)
			box.call(.14,.58,-.42,.32,.03,.08,YELLOW)
		"skeleton":
			var bone=Color("d9d3bd")
			b.rod(Vector3(0,.85,back+.1),Vector3(0,1.5,back+.1),.025,bone,5)
			for k in 4:box.call(0.,1.08+k*.1,back+.12,.3-.02*absi(k-2),.035,.16,bone)
			box.call(0.,.85,back+.12,.26,.1,.14,bone)
			b.rod(Vector3(0,1.56,back+.12),Vector3(0,1.76,back+.12),.09,bone,7,.1)
			for x in [-.04,.04]:box.call(x,1.68,back+.215,.04,.05,.01,DARK)
			for x in [-1.,1.]:
				b.rod(Vector3(x*.1,.82,back+.12),Vector3(x*.14,.04,back+.2),.025,bone,5)
				b.rod(Vector3(x*.17,1.42,back+.12),Vector3(x*.3,1.,back+.3),.02,bone,5)
			b.rod(Vector3(0,1.76,back+.1),Vector3(0,1.95,back+.1),.008,DARK,3)
		"ghostcar":
			box.call(0.,.34,0.,w*.9,.36,d*.92,Color("4a2f4f"))
			box.call(0.,.72,d*.3,w*.86,.7,.12,Color("4a2f4f")*1.1)
			box.call(0.,.52,.1,w*.7,.1,.5,RED)
			b.rod(Vector3(0,.72,-d*.44),Vector3(0,.95,-d*.4),.16,Color("d9d3bd"),7)
			for x in [-.06,.06]:box.call(x,.86,-d*.46-.14,.05,.06,.03,DARK)
			for x in [-1.,1.]:for z in [-1.,1.]:b.rod(Vector3(x*w*.46-.03,.12,z*d*.32),Vector3(x*w*.46+.03,.12,z*d*.32),.12,DARK,7)
		"terrarium":
			box.call(0.,.4,0.,w,.8,d,Color("5a4a3a"))
			box.call(0.,1.24,back+.05,w,.86,.06,Color("6f7a5a"))
			box.call(0.,.84,0.,w-.06,.08,d-.06,Color("b09a6a"))
			for x in [-1.,1.]:box.call(x*(w*.5-.02),1.24,0.,.04,.86,d,DARK)
			box.call(0.,1.72,0.,w,.12,d,DARK)
			b.rod(Vector3(-w*.4,.9,-.1),Vector3(w*.2,1.4,-.16),.035,OAK,5)
			b.box(Vector3(w*.24,.95,-.06),Vector3(.34,.18,.24),Color("8a8478"),Basis(Vector3.UP,.5))
			# Most are empty; in one the skin was left.
			if rng.randf()<.4:for k in 5:b.rod(Vector3(-.4+k*.13,.9,.08+.07*(k%2)),Vector3(-.27+k*.13,.9,.08+.07*((k+1)%2)),.025,Color("c9bd94"),4)
			box.call(-w*.3,.6,d*.5+.006,.3,.14,.01,WHITE)
		"cages":
			for j in 2:for i in 2:
				var at=Vector3((i-.5)*w*.5,.42+j*.76,0)
				b.box(at+Vector3(0,0,back+.03),Vector3(w*.48,.7,.04),STEEL*.8)
				b.box(at-Vector3(0,.34,0),Vector3(w*.48,.04,d),STEEL*.7)
				b.box(at+Vector3(0,.36,0),Vector3(w*.48,.04,d),STEEL*.8)
				var swung=rng.randf()<.5
				for k in 7:
					var x=(k-3)*w*.07
					b.box(at+(Vector3(x,0,d*.48) if not swung else Vector3(-w*.23,0,d*.48+.24+x)),Vector3(.018,.68,.018),STEEL)
				if rng.randf()<.5:b.box(at+Vector3(0,-.28,0),Vector3(w*.34,.08,d*.6),one(rng,CLOTH))
		"levers":
			box.call(0.,.35,0.,w,.7,d,Color("4f5a52"))
			for k in 7:
				var x=(k-3)*w*.13
				var lean=.32 if rng.randf()<.4 else -.18
				b.rod(Vector3(x,.7,0),Vector3(x,1.3,lean*.7),.018,STEEL,4)
				b.rod(Vector3(x,1.02,lean*.4),Vector3(x,1.18,lean*.56),.03,[RED,BLUE,YELLOW][k%3],5)
			box.call(0.,1.3,back+.04,w,.16,.05,OAK)
		"trophies":
			box.call(0.,h*.5,back+.04,w,h,.06,OAK)
			for x in [-1.,1.]:box.call(x*(w*.5-.03),h*.5,0.,.05,h,d,OAK)
			for j in 4:
				box.call(0.,.1+j*.55,0.,w,.04,d,OAK*.9)
				if j<3:for i in 4:if rng.randf()<.75:
					var q=Vector3((i-1.5)*w*.23,.12+j*.55,0)
					b.rod(q,q+Vector3(0,.07,0),.06,DARK,6)
					b.rod(q+Vector3(0,.07,0),q+Vector3(0,.2,0),.02,YELLOW,5)
					b.rod(q+Vector3(0,.2,0),q+Vector3(0,.36,0),.04,YELLOW if i%2 else STEEL,7,.08)
		# --- What people did afterwards
		"sleepbag":
			box.call(0.,.05,0.,w,.08,d,Color("6f6a5a"))
			b.box(Vector3(0,.13,.1),Vector3(w*.84,.12,d*.76),one(rng,["35557a","5c6343","7a3b34"]),Basis(Vector3.UP,rng.randf_range(-.08,.08)))
			box.call(0.,.15,back+.2,w*.6,.12,.28,Color("b9b3a2"))
		"campstove":
			for k in 7:
				var a=Vector2.from_angle(k*TAU/7.)*w*.4
				box.call(a.x,.07,a.y,.15,.14,.15,Color("7f7a70")*rng.randf_range(.8,1.1))
			box.call(0.,.03,0.,w*.6,.04,w*.6,Color("26221f"))
			for k in 3:b.rod(Vector3(-.1+k*.1,.06,-.12),Vector3(.1-k*.08,.1,.12),.03,Color("3a2c22"),5)
			b.rod(Vector3(0,.16,0),Vector3(0,.3,0),.12,Color("5a5f61"),8)
		"cans":
			for k in 11:
				var q=Vector3(rng.randf_range(-w*.45,w*.45),0,rng.randf_range(-d*.4,d*.4))
				if rng.randf()<.6:b.rod(q,q+Vector3(0,.11,0),.04,one(rng,["9aa2a5","a8412f","b08a4a"]),6)
				else:b.rod(q+Vector3(0,.04,0),q+Vector3(.11,.04,.03),.04,one(rng,["9aa2a5","a8412f","b08a4a"]),6)
			box.call(w*.2,.02,0.,.3,.02,.2,one(rng,PAPERS))
		"jugs":
			for k in 4:
				var x=(k-1.5)*w*.25
				b.rod(Vector3(x,0,.04*(k%2)),Vector3(x,.36,.04*(k%2)),.11,Color("8fb4c4")*rng.randf_range(.8,1.05),8)
				b.rod(Vector3(x,.36,.04*(k%2)),Vector3(x,.46,.04*(k%2)),.04,BLUE,6)
		"barrier":
			# Shoved together in a hurry: a table on its side, chairs, boards.
			b.box(Vector3(0,.42,back+.12),Vector3(w,.8,.06),wood,Basis(Vector3.RIGHT,-.12))
			for x in [-1.,1.]:b.box(Vector3(x*w*.4,.42,.02),Vector3(.06,.06,d*.8),wood*.8)
			b.box(Vector3(-w*.16,.95,-.02),Vector3(.4,.05,.38),wood*.9,Basis(Vector3.BACK,.7))
			b.box(Vector3(w*.24,.9,.04),Vector3(w*.8,.05,.14),PINE,Basis(Vector3.BACK,.3))
			b.box(Vector3(w*.06,.25,.12),Vector3(.5,.4,.3),Color("a98254"),Basis(Vector3.UP,.4))
		"covered":
			box.call(0.,.02,0.,w,.03,d,Color("4f4a42"))
			covered(b,.03,0.,d,Color("b9b3a2"))
			b.rod(Vector3(w*.5,0,back+.3),Vector3(w*.5,.1,back+.3),.03,WHITE,6)
			for k in 3:box.call(-w*.4+k*.06,.05,d*.5-.05,.03,.02,.16,[RED,YELLOW,WHITE][k])
		"candles":
			for k in 7:
				var q=Vector3(rng.randf_range(-w*.4,w*.4),0,rng.randf_range(-d*.4,d*.4))
				b.rod(q,q+Vector3(0,rng.randf_range(.04,.18),0),.03,Color("e2dcc4"),6)
			box.call(0.,.12,back+.04,.22,.24,.03,wood)
			box.call(0.,.12,back+.058,.16,.18,.01,Color("9a8f7a"))
		"heap":
			for k in 8:b.box(Vector3(rng.randf_range(-w*.34,w*.34),.06+k*.035,rng.randf_range(-d*.3,d*.3)),Vector3(rng.randf_range(.2,.44),.09,rng.randf_range(.18,.36)),one(rng,CLOTH+["a98254","b9b3a2"]),Basis(Vector3.UP,rng.randf()*3.))
		_:return false
	return true

# --- On top of what stands there ---------------------------------------------------------

# Which pieces carry something, and what: height above its floor comes from its size.
const TOPS:={"table":["plate","mug","bottle","bread","candle","cards","paper"],"desk":["paper","mug","books","photo"],"night":["book","glass","photo","pills","clock"],"sideboard":["photo","vase","radio2","books","candle"],
	"dresser":["photo","bottle","comb","vase","box"],"tv":["photo","vase","remote"],"counter":["plate","jar","knife","bottle","mug"],"till":["paper","jar","box"],"cabinet":["books","plant","box"],"bench":["jar","can","box","rag"],
	"washer":["box","rag","bottle"],"fridge":["box","bread"],"stove":["pan"],"shoes":["keys2","hat"],"maptable":["mug","torch"],"drugs":["box"],"locker":["hat","box"],"wardrobe":["case"],"reception":["plant"],"toolchest":["can"],"labbench":["books"]}

static func top(b,name:String,s:Vector3,rng:RandomNumberGenerator):
	if not TOPS.has(name):return
	var list=TOPS[name]
	var n=rng.randi_range(0,2+int(s.x*1.2))
	for k in n:
		var x=-s.x*.5+.14+(s.x-.28)*(k+.5+rng.randf_range(-.3,.3))/n
		bit(b,list[rng.randi_range(0,list.size()-1)],Vector3(x,s.z,rng.randf_range(-.3,.3)*maxf(0.,s.y-.3)),rng)

static func bit(b,what:String,p:Vector3,rng:RandomNumberGenerator):
	var turn=Basis(Vector3.UP,rng.randf_range(-.6,.6))
	match what:
		"plate":
			b.rod(p,p+Vector3(0,.02,0),.08,WHITE,8,.12)
			if rng.randf()<.5:b.box(p+Vector3(.02,.03,0),Vector3(.09,.02,.07),Color("6b5a3a"),turn)
			b.box(p+Vector3(.17,.008,0),Vector3(.02,.01,.16),STEEL,turn)
		"mug":b.rod(p,p+Vector3(0,.09,0),.04,one(rng,GOODS),7)
		"glass":b.rod(p,p+Vector3(0,.12,0),.032,Color("a9c0c4"),6)
		"bottle":
			var c=one(rng,["4f6f4a","6b4a2a","8fb0b4"])
			b.rod(p,p+Vector3(0,.18,0),.04,c,7)
			b.rod(p+Vector3(0,.18,0),p+Vector3(0,.27,0),.018,c,5)
		"bread":b.box(p+Vector3(0,.05,0),Vector3(.26,.1,.13),Color("7a6a42"),turn)
		"candle":
			b.rod(p,p+Vector3(0,.015,0),.05,STEEL,7)
			b.rod(p,p+Vector3(0,rng.randf_range(.05,.16),0),.022,Color("e2dcc4"),6)
		"cards":for k in 5:b.box(p+Vector3(rng.randf_range(-.1,.1),.006+.002*k,rng.randf_range(-.08,.08)),Vector3(.06,.003,.09),WHITE,Basis(Vector3.UP,rng.randf()*3.))
		"paper":for k in 2:b.box(p+Vector3(.03*k,.006+.005*k,0),Vector3(.2,.005,.28),one(rng,PAPERS),Basis(Vector3.UP,rng.randf_range(-.8,.8)))
		"book":b.box(p+Vector3(0,.02,0),Vector3(.14,.04,.2),one(rng,GOODS)*.8,turn)
		"books":for k in 3:b.box(p+Vector3(0,.02+k*.04,0),Vector3(.17,.036,.23),one(rng,GOODS)*.8,Basis(Vector3.UP,rng.randf_range(-.3,.3)))
		"photo":
			b.box(p+Vector3(0,.1,0),Vector3(.15,.2,.02),OAK,Basis(Vector3.RIGHT,-.2))
			b.box(p+Vector3(0,.1,.014),Vector3(.11,.15,.008),Color("b0a68c"),Basis(Vector3.RIGHT,-.2))
			b.box(p+Vector3(0,.08,.02),Vector3(.05,.08,.006),Color("5a5048"),Basis(Vector3.RIGHT,-.2))
		"pills":
			b.rod(p,p+Vector3(0,.08,0),.025,Color("b0622f"),6)
			b.rod(p+Vector3(0,.08,0),p+Vector3(0,.1,0),.028,WHITE,6)
		"clock":
			b.box(p+Vector3(0,.07,0),Vector3(.14,.14,.06),RED)
			b.box(p+Vector3(0,.07,.032),Vector3(.1,.1,.006),WHITE)
		"vase":
			b.rod(p,p+Vector3(0,.2,0),.05,one(rng,["3f6a8c","a5633f","dcd9cf"]),8,.035)
			for k in 3:b.rod(p+Vector3(0,.18,0),p+Vector3((k-1)*.08,.4,.03*(k%2)),.008,Color("7a6a3a"),3)
		"radio2":
			b.box(p+Vector3(0,.1,0),Vector3(.32,.2,.12),Color("5a4030"),turn)
			b.rod(p+Vector3(.12,.2,0),p+Vector3(.26,.5,0),.006,STEEL,3)
		"comb":
			b.box(p+Vector3(0,.01,0),Vector3(.16,.012,.04),DARK,turn)
			b.rod(p+Vector3(.12,0,0),p+Vector3(.12,.07,0),.025,Color("b98aa0"),6)
		"box":b.box(p+Vector3(0,.08,0),Vector3(.24,.16,.2),one(rng,["a98254","6f7f86","8a7a5a"]),turn)
		"remote":b.box(p+Vector3(0,.012,.08),Vector3(.05,.02,.17),DARK,turn)
		"jar":
			b.rod(p,p+Vector3(0,.13,0),.05,one(rng,["b08a4a","8fa09a","9a5a3f"]),7)
			b.rod(p+Vector3(0,.13,0),p+Vector3(0,.15,0),.053,STEEL,7)
		"knife":
			b.box(p+Vector3(0,.012,0),Vector3(.34,.02,.22),PINE,turn)
			b.box(p+Vector3(0,.03,0),Vector3(.2,.006,.03),STEEL,turn*Basis(Vector3.UP,.5))
		"plant":
			b.rod(p,p+Vector3(0,.12,0),.06,Color("9a5a3f"),7,.08)
			for k in 5:
				var a=Basis(Vector3.UP,k*1.3)
				b.box(p+Vector3(0,.2,0)+a*Vector3(.05,0,0),Vector3(.02,.2,.05),Color("7a6a3a"),a*Basis(Vector3.BACK,-.5))
		"can":b.rod(p,p+Vector3(0,.16,0),.06,one(rng,GOODS),8)
		"rag":b.box(p+Vector3(0,.02,0),Vector3(.24,.04,.18),one(rng,CLOTH),turn)
		"pan":
			b.rod(p+Vector3(.12,0,.1),p+Vector3(.12,.05,.1),.12,DARK,9)
			b.box(p+Vector3(.32,.04,.1),Vector3(.2,.02,.03),DARK)
		"keys2":b.box(p+Vector3(0,.006,0),Vector3(.1,.01,.05),YELLOW,turn)
		"hat":
			b.rod(p,p+Vector3(0,.1,0),.1,one(rng,["5d564c","35557a","7a3b34"]),8,.08)
			b.box(p+Vector3(0,.02,.12),Vector3(.16,.015,.12),Color("3a3a3a"))
		"torch":b.rod(p+Vector3(0,.03,0),p+Vector3(.2,.03,.05),.025,DARK,6,.035)
		"case":b.box(p+Vector3(0,.11,0),Vector3(.62,.22,.36),one(rng,["6b4a34","35445a","7a3b34"]),Basis(Vector3.UP,rng.randf_range(-.1,.1)))

# --- On the walls ------------------------------------------------------------------------

const HUNG:={"berths":["poster","family","drawing","drawing"],"mess":["clock2","notice","poster"],"passage":["notice","extinguisher","clock2"],"signal":["map2","clock2"],"medward":["chart","clock2"],"chief":["map2","picture"],"living":["picture","picture","family","clock2","calendar","shelf2"],"salon":["picture","family","calendar","clock2"],"bed":["picture","family","shelf2"],"bed2":["poster","poster","shelf2","drawing"],"study":["map2","picture","shelf2"],
	"kitchen":["clock2","calendar","pans","shelf2"],"hall":["picture","family","fuse","hooks"],"entry":["hooks","fuse"],"core":["fuse","extinguisher","notice"],"office":["calendar","clock2","notice","map2"],"class":["map2","drawing","drawing","clock2","notice"],
	"canteen":["clock2","notice","poster"],"store":["extinguisher","tools2"],"garage":["tools2","calendar","extinguisher"],"mill":["notice","extinguisher","clock2"],"depot":["extinguisher","notice"],"exam":["chart","clock2"],"ward":["chart","clock2"],
	"waiting":["clock2","poster","notice","extinguisher"],"reading":["picture","clock2","notice"],"cell":["tally","tally"],"dorm":["poster","family","notice"],"quarters":["poster","family","notice"],"lockers":["notice","poster"],"KAFE":["picture","menu","clock2"],
	"BAKKAL":["calendar","menu"],"BERBER":["poster","clock2"],"command":["map2","clock2"],"restaurant":["picture","picture","menu"],"admission":["clock2","notice","chart"],"ward2":["chart","clock2"],"openplan":["clock2","notice","calendar"],"meeting":["map2","picture"],
	"foyer":["poster","poster","menu"],"gate":["poster","clock2","notice"],"ticket":["map2","notice","clock2"],"gym":["poster","clock2"],"lab":["chart","notice"],"exhibit":["picture","picture","picture","notice"],"lounge":["picture","picture","clock2"],"courtroom":["clock2","picture"],"dressing":["poster","poster"],"arcade":["poster","poster","clock2"],"diner":["menu","picture","clock2","calendar"],"clubhouse":["poster","chart","clock2","notice"],"vet":["chart","poster","clock2"],"reptile":["map2","poster","notice"],"kiosk":["menu","calendar"],"ghost":["tally","picture"]}

# On one face of a wall: at its middle, looking along n, r to the right.
static func hang(b,what:String,at:Vector3,n:Vector3,rng:RandomNumberGenerator):
	var turn=Basis(Vector3.UP,atan2(n.x,n.z))
	# Some have slipped on their nail.
	var tilt=turn*Basis(Vector3.BACK,rng.randf_range(-.24,.24) if rng.randf()<.3 else 0.)
	var card=func(x:float,y:float,out:float,w:float,h:float,col:Color,deep:=.012):b.box(at+tilt*Vector3(x,y,out),Vector3(w,h,deep),col,tilt)
	match what:
		"picture":
			var w=rng.randf_range(.4,.8)
			card.call(0.,1.6,.02,w,w*.72,one(rng,["6d4e33","b08a3a","2b2e30"]),.03)
			card.call(0.,1.6,.038,w-.08,w*.72-.08,one(rng,["7f95a0","8a9a6a","b09a6a","6a5a4a"]))
			card.call(0.,1.6-w*.16,.046,w-.08,w*.24,one(rng,["5a6a42","4a5a66","7a5a3a"]))
		"family":
			for q in [[-.22,1.68],[.04,1.6],[.27,1.7]]:
				card.call(q[0],q[1],.016,.17,.21,OAK,.02)
				card.call(q[0],q[1],.03,.12,.16,Color("b0a68c"))
				card.call(q[0],q[1]-.02,.038,.05,.09,Color("5a5048"))
		"clock2":
			b.rod(at+turn*Vector3(0,1.85,.01),at+turn*Vector3(0,1.85,.04),.16,DARK,10)
			b.rod(at+turn*Vector3(0,1.85,.04),at+turn*Vector3(0,1.85,.045),.135,WHITE,10)
			for k in 2:
				var a=Basis(Vector3.BACK,rng.randf()*TAU)
				b.box(at+turn*(Vector3(0,1.85,.052)+a*Vector3(0,.045,0)),Vector3(.014,.1-.03*k,.006),DARK,turn*a)
		"calendar":
			card.call(0.,1.55,.014,.3,.42,WHITE)
			card.call(0.,1.67,.022,.3,.16,one(rng,["7f95a0","8a9a6a","b5483a"]))
			# The days crossed off, until they were not.
			for k in rng.randi_range(5,14):card.call(-.11+(k%5)*.055,1.53-(k/5)*.055,.022,.03,.03,RED)
		"shelf2":
			card.call(0.,1.5,.1,.7,.03,OAK,.2)
			for k in 5:if rng.randf()<.7:bit(b,["book","jar","photo","mug","vase","box"][rng.randi_range(0,5)],at+turn*Vector3(-.28+k*.14,1.515,.1),rng)
		"poster":
			var c=one(rng,["7a3b34","35557a","b08a3a","3a5f46","5a3f66"])
			card.call(0.,1.5,.012,.5,.72,c)
			card.call(0.,1.62,.02,.34,.3,one(rng,["d8d2c0","d0a13c","8fb0b4"]))
			card.call(0.,1.27,.02,.38,.06,WHITE)
			if rng.randf()<.4:card.call(.2,1.8,.03,.14,.16,c*.7)
		"drawing":
			for k in 3:
				card.call((k-1)*.3,1.5+.06*(k%2),.012,.24,.18,one(rng,PAPERS))
				card.call((k-1)*.3-.04,1.48+.06*(k%2),.02,.08,.07,one(rng,["b5483a","3f6a8c","4f7a55"]))
				card.call((k-1)*.3+.06,1.53+.06*(k%2),.02,.05,.05,YELLOW)
		"map2":
			card.call(0.,1.55,.012,1.,.68,Color("a9bcc0"))
			for k in 5:card.call(rng.randf_range(-.34,.34),1.55+rng.randf_range(-.2,.2),.02,rng.randf_range(.14,.36),rng.randf_range(.1,.24),one(rng,["b0a670","8a9a6a","b98a5a"]))
			for k in 3:card.call(rng.randf_range(-.36,.36),1.55+rng.randf_range(-.24,.24),.03,.03,.03,RED)
		"fuse":
			card.call(0.,1.6,.05,.3,.4,Color("a9aaa2"),.1)
			card.call(0.,1.6,.104,.22,.1,DARK)
			for k in 4:card.call(-.075+k*.05,1.6,.112,.025,.05,WHITE)
		"extinguisher":
			b.rod(at+turn*Vector3(0,.75,.1),at+turn*Vector3(0,1.2,.1),.075,RED,8)
			b.rod(at+turn*Vector3(0,1.2,.1),at+turn*Vector3(0,1.28,.1),.03,DARK,6)
			card.call(0.,1.5,.012,.18,.18,RED)
		"notice":
			card.call(0.,1.5,.02,.9,.62,Color("a9865a"),.03)
			for k in 6:card.call(-.34+(k%3)*.32,1.62-(k/3)*.27,.04,rng.randf_range(.14,.22),rng.randf_range(.16,.22),one(rng,PAPERS+["d0a13c","8fb0b4"]))
		"hooks":
			card.call(0.,1.65,.02,.6,.07,OAK,.03)
			for k in 4:
				card.call(-.22+k*.145,1.6,.05,.02,.04,STEEL,.04)
				if rng.randf()<.4:card.call(-.22+k*.145,1.35,.06,.12,.5,one(rng,CLOTH),.06)
		"pans":
			card.call(0.,1.75,.02,.8,.04,STEEL,.03)
			for k in 4:if rng.randf()<.75:
				var q=at+turn*Vector3(-.3+k*.2,1.55,.03)
				b.rod(q,q+turn*Vector3(0,0,.04),.07+.02*(k%2),DARK if k%2 else Color("a5633f"),8)
		"tools2":
			card.call(0.,1.5,.014,1.1,.7,Color("8a7a5a"),.02)
			for k in 7:card.call(-.45+k*.15,1.52+.05*(k%3),.034,.035,.3-.04*(k%3),STEEL if k%2 else RED,.02)
		"chart":
			card.call(0.,1.5,.012,.44,.62,WHITE)
			for k in 5:card.call(0.,1.72-k*.11,.02,.3-.05*k,.05-.006*k,DARK)
		"menu":
			card.call(0.,1.6,.02,.7,.8,Color("2f3a34"),.03)
			for k in 6:card.call(-.06,1.88-k*.1,.038,rng.randf_range(.26,.46),.025,WHITE)
		"tally":
			# Days, counted in fives.
			for g in rng.randi_range(3,7):
				for k in 4:card.call(-.5+(g%4)*.3+k*.045,1.5-(g/4)*.24,.006,.012,.15,Color("4a4640"),.004)
				b.box(at+tilt*Vector3(-.43+(g%4)*.3,1.5-(g/4)*.24,.009),Vector3(.24,.012,.004),Color("4a4640"),tilt*Basis(Vector3.BACK,.5))

# --- On the floor ------------------------------------------------------------------------

const RUGS:={"living":.85,"salon":.9,"bed":.6,"bed2":.6,"study":.7,"lounge":1.,"restaurant":.3,"hall":.35,"entry":.7}
static func rug(b,r:Rect2,y:float,rng:RandomNumberGenerator):
	var w=minf(r.size.x*.62,3.2)
	var d=minf(r.size.y*.62,2.3)
	if w<.7 or d<.6:return
	var c=r.get_center()
	var turn=Basis(Vector3.UP,rng.randf_range(-.05,.05))
	var base=one(rng,["7a3b34","6a4a3a","4a5a66","7a6a42","5a3f4a"])
	var edge=one(rng,["c9b98a","2f3a44","a8864a"])
	var at=Vector3(c.x,y+.006,c.y)
	b.tag.x=4.
	b.box(at,Vector3(w,.012,d),edge,turn)
	b.box(at+Vector3.UP*.003,Vector3(w-.16,.012,d-.16),base,turn)
	b.box(at+Vector3.UP*.006,Vector3(w-.5,.012,d-.5),base*1.18,turn)
	for k in 3:b.box(at+turn*Vector3((k-1)*w*.24,.009,0),Vector3(.24,.012,.24),edge,turn*Basis(Vector3.UP,PI*.25))
	b.tag.x=0.
