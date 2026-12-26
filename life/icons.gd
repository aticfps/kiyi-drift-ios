extends RefCounted
# Pictures of what is made by hand, 24 pixels around c, for the bag and the list of things to
# make. life/screen.gd draws the rest.
const STEEL:=Color("c3ccd0")
const FLINT:=Color("52606b")
const WOOD:=Color("8a6238")
const HIDE:=Color("7d4f30")
const CLAY:=Color("a85f3c")
const STRAW:=Color("cdb877")
const LEAF:=Color("4f8061")

static func v(x:float,y:float)->Vector2:
	return Vector2(x,y)

static func poly(hud,c:Vector2,pts:Array,col:Color):
	var out=PackedVector2Array()
	for p in pts:out.append(c+p)
	hud.pen.face(out,col)

static func line(hud,c:Vector2,a:Vector2,b:Vector2,col:Color,w:=2.):
	hud.pen.line(c+a,c+b,col,w,true)

static func dot(hud,c:Vector2,at:Vector2,r:float,col:Color):
	hud.pen.circle(c+at,r,col,true,-1,true)

# A pot, jug or jar: half widths at heights from the top down.
static func vase(hud,c:Vector2,shape:Array,col:Color):
	var pts=[]
	for s in shape:pts.append(v(s[0],s[1]))
	for k in range(shape.size()-1,-1,-1):pts.append(v(-shape[k][0],shape[k][1]))
	poly(hud,c,pts,col)
	line(hud,c,v(-shape[0][0],shape[0][1]),v(shape[0][0],shape[0][1]),col.darkened(.35),2.2)

static func plant(hud,c:Vector2,stem:Color,tip:Color,size:float):
	for k in 3:
		var top=v(-6+k*6,-7+absf(k-1)*3)
		line(hud,c,v(0,10),top,stem,1.8)
		line(hud,c,v(0,10).lerp(top,.5),v(0,10).lerp(top,.5)+v(5 if k%2 else -5,-3),stem,2.4)
		dot(hud,c,top,size,tip)

static func gun(hud,id:String,c:Vector2):
	match id:
		"revolver":
			line(hud,c,v(-3,-4),v(10,-4),STEEL,3.4)
			hud.draw_rect(Rect2(c.x-4,c.y-7,6,7),STEEL.darkened(.25))
			line(hud,c,v(-5,-2),v(-8,8),WOOD.darkened(.25),5.)
		"sawn":
			line(hud,c,v(-1,1),v(8,-7),STEEL,4.4)
			line(hud,c,v(-8,8),v(-1,1),Color("7d5432"),5.)
		"carbine":
			line(hud,c,v(2,-2),v(12,-11),STEEL.darkened(.3),2.4)
			line(hud,c,v(-11,10),v(3,-3),Color("3d4540"),4.6)
			line(hud,c,v(-1,2),v(4,8),Color("23282a"),3.4)
			line(hud,c,v(-6,5),v(-4,10),Color("3d4540"),2.6)
		"smg":
			line(hud,c,v(-6,1),v(9,-7),Color("3d4540"),4.6)
			line(hud,c,v(1,-1),v(4,8),Color("23282a"),3.4)
			line(hud,c,v(-5,2),v(-4,9),Color("3d4540"),3.)
			line(hud,c,v(-6,1),v(-11,6),STEEL.darkened(.3),2.)
		"rifle":
			line(hud,c,v(-1,1),v(12,-11),STEEL,2.)
			line(hud,c,v(-11,10),v(5,-5),Color("7d5432"),4.4)
			line(hud,c,v(-2,1),v(2,4),STEEL,2.)

# True when it knew the thing.
static func draw(hud,i:Dictionary,c:Vector2)->bool:
	match i.id:
		"helmet":
			var col=Color(i.get("tint","56603f"))
			hud.pen.arc(c+v(0,2),7.,PI,TAU,16,col,5.,true)
			poly(hud,c,[v(-10,2),v(10,2),v(10,5),v(-10,5)],col.darkened(.25))
			line(hud,c,v(-6,5),v(-3,10),HIDE,1.6)
			line(hud,c,v(6,5),v(3,10),HIDE,1.6)
		"gasmask":
			dot(hud,c,v(0,-1),8.4,Color("464d49"))
			for s in [-1,1]:dot(hud,c,v(3.8*s,-3),2.9,Color("8fb6b9"))
			dot(hud,c,v(0,6),4.2,Color("2a2e2c"))
			dot(hud,c,v(0,6),1.8,STEEL)
		"nvg":
			line(hud,c,v(-10,-4),v(10,-4),Color("5c5038"),3.)
			for s in [-1,1]:
				line(hud,c,v(4.4*s,-4),v(4.4*s,7),Color("59624f"),6.4)
				dot(hud,c,v(4.4*s,8),3.,Color("7fe08f"))
		"heatgog":
			line(hud,c,v(-10,-4),v(10,-4),Color("5c5038"),3.)
			poly(hud,c,[v(-8,-7),v(8,-7),v(8,5),v(-8,5)],Color("4a5157"))
			dot(hud,c,v(0,-1),4.4,Color("e8743a"))
			dot(hud,c,v(0,-1),2.2,Color("ffd87a"))
		"plate_vest":
			var col=Color(i.get("tint","545c40")).lightened(.08)
			poly(hud,c,[v(-7,-10),v(-3,-10),v(-2,-6),v(2,-6),v(3,-10),v(7,-10),v(9,-3),v(8,10),v(-8,10),v(-9,-3)],col)
			for x in [-5.6,-1.4,2.8]:poly(hud,c,[v(x,1),v(x+3,1),v(x+3,7),v(x,7)],col.darkened(.35))
		"filter":
			poly(hud,c,[v(-7,-6),v(7,-6),v(7,7),v(-7,7)],Color("59624f"))
			for x in [-4,0,4]:line(hud,c,v(x,-4),v(x,5),Color("2a2e2c"),1.6)
			line(hud,c,v(-4,-9),v(4,-9),STEEL,3.)
		"batteries":
			for x in [-5.5,0,5.5]:
				line(hud,c,v(x,-5),v(x,8),Color("2f3a44"),4.6)
				line(hud,c,v(x,-7),v(x,-3),Color("c9903c"),4.6)
				line(hud,c,v(x,-9),v(x,-8),STEEL,2.)
		"binoculars":
			for s in [-1,1]:
				line(hud,c,v(3*s,-7),v(5.4*s,5),Color("4b564d"),6.)
				dot(hud,c,v(5.6*s,6.4),4.,Color("2c322e"))
				dot(hud,c,v(5.6*s,6.4),2.2,Color("8fb6d0"))
			line(hud,c,v(-3,-2),v(3,-2),STEEL,2.)
		"field_radio":
			poly(hud,c,[v(-8,-5),v(8,-5),v(8,10),v(-8,10)],Color("59624a"))
			line(hud,c,v(6,-5),v(6,-13),STEEL,1.6)
			dot(hud,c,v(-3,3),4.,Color("23282a"))
			for y in [0,4]:dot(hud,c,v(4.6,y),1.6,STRAW)
		"medkit":
			poly(hud,c,[v(-10,-5),v(10,-5),v(10,9),v(-10,9)],Color("59624a"))
			line(hud,c,v(-3,-7),v(3,-7),Color("59624a"),2.4)
			dot(hud,c,v(0,2),5.4,Color("efe8d8"))
			line(hud,c,v(-3.4,2),v(3.4,2),Color("c0392f"),2.4)
			line(hud,c,v(0,-1.4),v(0,5.4),Color("c0392f"),2.4)
		"ration":
			poly(hud,c,[v(-8,-9),v(8,-9),v(9,9),v(-9,9)],Color("7a704e"))
			line(hud,c,v(-8,-6),v(8,-6),Color("5c5338"),1.4)
			poly(hud,c,[v(-5,-2),v(5,-2),v(5,4),v(-5,4)],Color("d8cfae"))
		"mil_rounds":
			for x in [-5,0,5]:
				line(hud,c,v(x,9),v(x,-3),Color("c9a03c"),3.6)
				line(hud,c,v(x,-3),v(x,-8),Color("a8683c"),2.4)
		"grenade":
			dot(hud,c,v(0,3),6.6,Color("4d5a38"))
			line(hud,c,v(0,-3),v(0,-7),STEEL,3.4)
			line(hud,c,v(0,-7),v(7,-1),STEEL,2.)
			hud.pen.arc(c+v(-4,-8),2.6,0,TAU,12,STRAW,1.4,true)
		"bayonet":
			line(hud,c,v(-8,9),v(-3,3),Color("2c312f"),4.4)
			line(hud,c,v(-6,1),v(-1,6),STEEL.darkened(.3),2.4)
			line(hud,c,v(-3,3),v(9,-9),STEEL,3.)
		"scope":
			line(hud,c,v(-9,6),v(8,-6),STEEL.darkened(.45),6.)
			dot(hud,c,v(9,-7),4.6,STEEL.darkened(.3))
			dot(hud,c,v(9,-7),2.8,Color("7fc4d8"))
			dot(hud,c,v(-9,6),3.8,STEEL.darkened(.55))
		"silencer":
			line(hud,c,v(-8,6),v(8,-6),STEEL.darkened(.5),8.)
			dot(hud,c,v(8,-6),1.8,Color("15191c"))
		"choke":
			vase(hud,c,[[6,-7],[6,-1],[4.4,7]],STEEL.darkened(.15))
			for k in 3:line(hud,c,v(-5,-4+k*3),v(5,-4+k*3),STEEL.darkened(.45),1.2)
		"gunlamp":
			line(hud,c,v(-8,3),v(3,3),STEEL.darkened(.4),6.)
			poly(hud,c,[v(3,-1),v(8,-4),v(8,10),v(3,7)],STEEL.darkened(.25))
			line(hud,c,v(9,-3),v(9,9),Color("fff0b8"),2.4)
			line(hud,c,v(-6,-5),v(4,-5),HIDE,3.)
		"strap":
			hud.pen.arc(c+v(0,-4),9.,.1,PI-.1,18,HIDE,4.,true)
			for s in [-1.,1.]:dot(hud,c,v(9*s,-4),2.6,STEEL)
		"gun_oil":
			vase(hud,c,[[2,-9],[2,-5],[6,-2],[6,9]],Color("3f5d3a"))
			hud.draw_rect(Rect2(c.x-5,c.y+1,10,4),Color("d9b52c"))
		"bark","willow_bark":
			var col=Color("6b4c33") if i.id=="bark" else Color("8f8a5c")
			for k in 3:
				poly(hud,c,[v(-9+k*6,-8+k),v(-4+k*6,-9+k),v(-3+k*6,8),v(-8+k*6,9)],col.lightened(.08*k))
				line(hud,c,v(-7+k*6,-4),v(-6+k*6,5),col.darkened(.35),1.2)
		"resin":
			for q in [[-3,2,6.],[5,4,4.],[3,-5,4.4]]:dot(hud,c,v(q[0],q[1]),q[2],Color("e09a34"))
			dot(hud,c,v(-5,0),1.8,Color("ffe0a0"))
		"pitch":
			vase(hud,c,[[7,-3],[8,3],[5,8]],Color("8d8a7a"))
			poly(hud,c,[v(-6,-4),v(6,-4),v(5,0),v(1,4),v(-2,0)],Color("241c1a"))
		"reed":
			for k in 4:
				line(hud,c,v(-7+k*4,10),v(-5+k*4,-8),Color("b9b066"),2.)
				if k%2==0:line(hud,c,v(-5+k*4,-10),v(-5+k*4,-4),Color("7a5638"),3.6)
		"nettle":
			line(hud,c,v(0,10),v(0,-9),LEAF.darkened(.25),2.)
			for k in 4:
				for s in [-1.,1.]:poly(hud,c,[v(0,6-k*4),v(s*(9-k*1.4),2-k*4),v(0,2-k*4)],Color("4f8a45").lightened(.05*k))
		"yarrow":plant(hud,c,LEAF,Color("eeead8"),4.)
		"wort":plant(hud,c,LEAF,Color("f0c62e"),3.6)
		"thyme":plant(hud,c,Color("6c8a5c"),Color("b98ac4"),2.8)
		"linden":
			for q in [v(-4,-4),v(4,-6),v(0,3)]:
				poly(hud,c+q,[v(0,-5),v(5,0),v(0,6),v(-5,0)],Color("a8b070"))
				line(hud,c+q,v(0,-4),v(0,5),Color("7d8450"),1.2)
			for q in [v(-6,7),v(6,6),v(1,-10)]:dot(hud,c,q,2.2,Color("ecd98a"))
		"novel":
			hud.box(Rect2(c-v(8,9),v(16,18)),Color("4a5f7a"),3)
			hud.draw_rect(Rect2(c+v(5,-7),v(2,14)),Color("eee7d6"))
			dot(hud,c,v(-1,-1),3.4,Color("e8c45a"))
			line(hud,c,v(-5,5),v(3,5),Color("eee7d6"),1.6)
		"harmonica":
			hud.box(Rect2(c-v(11,5),v(22,10)),STEEL,3)
			hud.draw_rect(Rect2(c+v(-9,-1),v(18,3)),Color("3a4650"))
			for k in 5:line(hud,c,v(-7+k*3.5,-1),v(-7+k*3.5,2),STEEL,1.2)
		"cards":
			for k in 2:
				var turn=-.25+.4*k
				var at=v(-3+k*5,0)
				var turned=func(pts):return pts.map(func(q):return at+q.rotated(turn))
				poly(hud,c,turned.call([v(-5.5,-8.5),v(5.5,-8.5),v(5.5,8.5),v(-5.5,8.5)]),Color("eee7d6").darkened(.16*(1-k)))
				poly(hud,c,turned.call([v(0,-4),v(3,0),v(0,4),v(-3,0)]),Color("c9443c"))
		"thread":
			for y in [-8,8]:line(hud,c,v(-6,y),v(6,y),WOOD,3.)
			hud.draw_rect(Rect2(c+v(-4,-7),v(8,14)),Color("e6ddca"))
			for k in 4:line(hud,c,v(-4,-5+k*3.4),v(4,-6+k*3.4),Color("a89c80"),1.)
		"cloth":
			poly(hud,c,[v(-9,-5),v(5,-8),v(10,4),v(-4,8)],Color("b8a98a"))
			line(hud,c,v(-6,-1),v(7,-4),Color("8f8266"),1.4)
			line(hud,c,v(-5,3),v(8,0),Color("8f8266"),1.4)
		"scraped","leather":
			var col=Color("cdb08c") if i.id=="scraped" else HIDE
			poly(hud,c,[v(-9,-8),v(-3,-5),v(3,-5),v(9,-8),v(6,0),v(9,8),v(0,5),v(-9,8),v(-6,0)],col)
			if i.id=="leather":
				for k in 4:line(hud,c,v(-5+k*3.3,-2),v(-4+k*3.3,2),col.lightened(.35),1.2)
		"lace":
			for k in 3:hud.pen.arc(c+v(-1,k*2-2),7.5-k,0,TAU,18,HIDE.lightened(.12),1.8,true)
			line(hud,c,v(5,3),v(10,10),HIDE.lightened(.12),2.)
		"plank":
			for k in 3:
				poly(hud,c,[v(-10,-5+k*5),v(8,-9+k*5),v(10,-6+k*5),v(-8,-2+k*5)],Color("c79a63").darkened(.12*k))
		"nail":
			for k in 3:
				line(hud,c,v(-7+k*6,-7+k),v(-5+k*6,8),STEEL,2.)
				line(hud,c,v(-10+k*6,-7+k),v(-4+k*6,-8+k),STEEL,2.4)
		"scrap":
			poly(hud,c,[v(-9,1),v(-3,-7),v(5,-5),v(8,2),v(1,5),v(-4,8)],Color("7d6a5c"))
			line(hud,c,v(-6,7),v(9,-7),Color("9aa3a8"),3.4)
			dot(hud,c,v(0,0),1.8,Color("3c3632"))
		"mesh":
			hud.pen.arc(c+v(-3,0),8.,0,TAU,18,Color("8e999c"),2.2,true)
			hud.pen.arc(c+v(-3,0),4.4,0,TAU,14,Color("6d767a"),1.6,true)
			for k in 4:
				line(hud,c,v(-1+k*3.2,-8),v(4+k*3.2,8),Color("a9b4b7"),1.1)
				line(hud,c,v(4+k*3.2,-8),v(-1+k*3.2,8),Color("a9b4b7"),1.1)
		"barbed":
			for k in 3:hud.pen.arc(c,9.-k*2.4,0,TAU,20,Color("8a6a55").lightened(.08*k),1.6,true)
			for k in 7:
				var a=k*TAU/7.
				line(hud,c,v(cos(a)*6.5,sin(a)*6.5),v(cos(a+.25)*11.,sin(a+.25)*11.),STEEL,1.3)
		"cement","lime","sack":
			var bag=Color("a8b0ae") if i.id=="cement" else (Color("e4e0d4") if i.id=="lime" else Color("b39a68"))
			poly(hud,c,[v(-7,-9),v(7,-9),v(9,-3),v(8,9),v(-8,9),v(-9,-3)],bag)
			line(hud,c,v(-7,-6),v(7,-6),bag.darkened(.3),1.6)
			if i.id=="cement":hud.draw_rect(Rect2(c+v(-5,-1),v(10,5)),Color("3d6a8a"))
			elif i.id=="lime":hud.draw_rect(Rect2(c+v(-5,-1),v(10,5)),Color("8a8f7d"))
			else:
				for k in 3:line(hud,c,v(-7,-1+k*3.6),v(7,-1+k*3.6),bag.darkened(.14),1.1)
		"raw_lime":
			for q in [[-4,3,6.],[5,4,5.],[1,-4,5.5]]:
				poly(hud,c+v(q[0],q[1]),[v(-q[2],0),v(-q[2]*.4,-q[2]*.8),v(q[2]*.7,-q[2]*.6),v(q[2],q[2]*.3),v(0,q[2]*.8)],Color("d2ccba"))
				line(hud,c+v(q[0],q[1]),v(-q[2]*.4,-q[2]*.5),v(q[2]*.4,-q[2]*.3),Color("a8a290"),1.2)
		"tin":
			poly(hud,c,[v(-10,-5),v(6,-10),v(10,5),v(-6,10)],Color("8e999c"))
			for k in 5:line(hud,c,v(-8+k*3.4,-5.4-k*1.05),v(-4+k*3.4,9.2-k*1.05),Color("646f73"),1.4)
			dot(hud,c,v(5,2),1.6,Color("8a5636"))
		"glass":
			poly(hud,c,[v(-7,-10),v(8,-8),v(7,10),v(-8,8)],Color("9fd0d6",.55))
			line(hud,c,v(-4,2),v(3,-6),Color("eafcff"),1.8)
			line(hud,c,v(-1,5),v(5,-2),Color("eafcff"),1.2)
			for q in [[-7,-10,8,-8],[8,-8,7,10],[7,10,-8,8],[-8,8,-7,-10]]:line(hud,c,v(q[0],q[1]),v(q[2],q[3]),Color("d5eef0"),1.4)
		"can":
			hud.draw_rect(Rect2(c+v(-6,-6),v(12,14)),Color("b9c0c0"))
			for k in 3:line(hud,c,v(-6,-2+k*3.4),v(6,-2+k*3.4),Color("8b979c"),1.2)
			poly(hud,c,[v(-6,-6),v(-9,-10),v(1,-10),v(6,-6)],Color("d8dede"))
		"coal":
			for q in [[-4,3,6.],[5,4,5.],[1,-4,5.5]]:
				poly(hud,c+v(q[0],q[1]),[v(-q[2],0),v(-q[2]*.4,-q[2]*.8),v(q[2]*.7,-q[2]*.6),v(q[2],q[2]*.3),v(0,q[2]*.8)],Color("2b272b"))
				line(hud,c+v(q[0],q[1]),v(-q[2]*.4,-q[2]*.5),v(q[2]*.4,-q[2]*.3),Color("66606a"),1.2)
		"ash":
			poly(hud,c,[v(-10,7),v(-4,-1),v(1,-5),v(5,0),v(10,7)],Color("a9a7a2"))
			for q in [v(-3,3),v(3,2),v(0,-1),v(6,5)]:dot(hud,c,q,1.2,Color("5e5b58"))
		"raw_pot","clay_pot","raw_jug","clay_jug","raw_jar","clay_jar","raw_lamp","clay_lamp","oil_lamp","raw_brick","brick":
			var col=Color("a3927e") if i.id.begins_with("raw") else CLAY
			match i.id.get_slice("_",1) if i.id!="brick" else "brick":
				"pot":vase(hud,c,[[7,-6],[9,0],[8,5],[4,8]],col)
				"jug":
					hud.pen.arc(c+v(6,-2),4.4,-1.4,1.6,10,col,2.2,true)
					vase(hud,c,[[3,-10],[3,-5],[7,0],[7,5],[4,9]],col)
				"jar":
					vase(hud,c,[[6,-7],[8,-3],[8,5],[6,9]],col)
					line(hud,c,v(-7,-9),v(7,-9),col.darkened(.2),3.)
				"lamp":
					poly(hud,c,[v(-10,0),v(6,0),v(10,-2),v(6,5),v(-5,6)],col)
					if i.id=="oil_lamp":poly(hud,c,[v(7,-2),v(9,-10),v(12,-3)],hud.GOLD)
				_:
					for k in 2:
						poly(hud,c,[v(-10,-5+k*7),v(6,-7+k*7),v(9,-4+k*7),v(9,1+k*7),v(-7,3+k*7),v(-10,1+k*7)],col.darkened(.1*k))
						line(hud,c,v(-7,-2+k*7),v(9,-4+k*7),col.lightened(.2),1.2)
		"flask":
			poly(hud,c,[v(-2,-7),v(2,-7),v(7,0),v(6,7),v(-6,7),v(-7,0)],HIDE)
			line(hud,c,v(0,-11),v(0,-7),STRAW,3.)
			hud.pen.arc(c+v(0,-4),8.,PI*1.1,TAU*.95,12,HIDE.lightened(.2),1.6,true)
		"hammer","stone_hammer":
			line(hud,c,v(-6,10),v(3,-5),WOOD,3.)
			poly(hud,c,[v(-4,-9),v(5,-12),v(10,-3),v(3,0)] if i.id=="stone_hammer" else [v(-5,-9),v(-3,-12),v(10,-5),v(8,-1)],Color("85847c") if i.id=="stone_hammer" else STEEL)
		"saw","flint_saw":
			line(hud,c,v(-9,7),v(-3,3),WOOD,5.)
			poly(hud,c,[v(-5,0),v(9,-9),v(10,-5),v(-1,6)],STEEL if i.id=="saw" else WOOD.lightened(.2))
			for k in 4:poly(hud,c,[v(1+k*2.5,4.6-k*2.8),v(4+k*2.5,2.-k*2.8),v(4+k*2.4,5.6-k*2.8)],STEEL if i.id=="saw" else FLINT)
		"pickaxe","iron_pick":
			line(hud,c,v(-8,10),v(3,-4),WOOD,3.2)
			var iron=STEEL if i.id=="pickaxe" else Color("8b949a")
			hud.pen.arc(c+v(-3,6),14.,-PI*.52,PI*.02,16,iron,3.4,true)
		"sledge":
			line(hud,c,v(-9,11),v(4,-5),WOOD,3.4)
			poly(hud,c,[v(-3,-8),v(2,-13),v(12,-3),v(7,2)],Color("6d767c"))
			line(hud,c,v(-3,-8),v(2,-13),STEEL,2.)
			line(hud,c,v(7,2),v(12,-3),STEEL,2.)
		"screwdriver":
			line(hud,c,v(-9,9),v(-2,2),Color("c8622e"),6.)
			line(hud,c,v(-2,2),v(8,-8),STEEL,2.4)
			line(hud,c,v(1,11),v(5,7),Color("2f7f86"),5.)
			line(hud,c,v(5,7),v(11,1),STEEL,2.)
		"pliers":
			line(hud,c,v(-9,10),v(1,-2),Color("2f5f8a"),3.6)
			line(hud,c,v(4,11),v(1,-2),Color("2f5f8a"),3.6)
			poly(hud,c,[v(-2,-2),v(1,-11),v(3,-11),v(3,-3)],STEEL)
			poly(hud,c,[v(2,0),v(5,-11),v(7,-10),v(6,-1)],STEEL.darkened(.15))
			dot(hud,c,v(2,-1),2.6,Color("59636b"))
		"multitool":
			hud.box(Rect2(c+v(-9,0),v(18,7)),Color("b04434"),3)
			poly(hud,c,[v(-8,0),v(-10,-9),v(-6,-10),v(-4,0)],STEEL)
			line(hud,c,v(1,0),v(2,-9),STEEL,2.)
			poly(hud,c,[v(5,0),v(11,-6),v(12,-3),v(8,1)],STEEL.darkened(.12))
		"rake":
			line(hud,c,v(-9,11),v(3,-3),WOOD,2.6)
			line(hud,c,v(-3,-9),v(9,3),WOOD.lightened(.15),3.)
			for k in 5:line(hud,c,v(-3+k*3,-9+k*3),v(0+k*3,-12+k*3),STEEL,1.6)
		"pitchfork":
			line(hud,c,v(-10,11),v(0,1),WOOD,2.8)
			line(hud,c,v(-3,-3),v(4,4),STEEL.darkened(.3),2.4)
			for k in 4:line(hud,c,v(-3+k*2.4,-3+k*2.4),v(5+k*2.2,-11+k*2.2),STEEL,1.7)
		"scythe":
			line(hud,c,v(-8,11),v(3,-8),WOOD,2.8)
			line(hud,c,v(-3,3),v(1,5),WOOD,2.4)
			poly(hud,c,[v(2,-10),v(5,-10),v(11,-5),v(12,3),v(8,-2),v(3,-6)],STEEL)
		"tape":
			dot(hud,c,v(0,0),9.5,Color("a88a4c"))
			dot(hud,c,v(0,0),5.4,Color("d8c08a"))
			dot(hud,c,v(0,0),4.2,Color("1f2a30"))
			line(hud,c,v(3,9),v(11,9),Color("a88a4c"),2.6)
		"chainsaw":
			poly(hud,c,[v(-1,-3),v(13,-7),v(14,-4),v(0,3)],STEEL)
			for k in 4:dot(hud,c,v(2+k*3.2,-5.2-k*.9),.9,Color("3a4147"))
			hud.box(Rect2(c+v(-11,-4),v(11,10)),Color("c8622e"),3)
			hud.pen.arc(c+v(-6,-4),4.6,PI,TAU,10,Color("2b3033"),2.4,true)
		"power_drill":
			hud.box(Rect2(c+v(-9,-8),v(13,7)),Color("2f7f86"),2)
			poly(hud,c,[v(-7,-2),v(-2,-2),v(-4,7),v(-9,7)],Color("2b3033"))
			hud.box(Rect2(c+v(-11,6),v(9,5)),Color("23282a"),1)
			line(hud,c,v(4,-4.5),v(7,-4.5),Color("59636b"),4.)
			line(hud,c,v(7,-4.5),v(13,-4.5),STEEL,1.8)
		"grinder":
			line(hud,c,v(-9,9),v(1,-1),Color("c8a02e"),6.)
			dot(hud,c,v(5,-4),7.6,Color("6b5a4a"))
			dot(hud,c,v(5,-4),5.6,Color("87745f"))
			dot(hud,c,v(5,-4),1.8,STEEL)
		"sickle":
			line(hud,c,v(-7,10),v(-3,3),WOOD,4.)
			hud.pen.arc(c+v(2,-2),8.,PI*.75,PI*1.95,16,STEEL,3.,true)
		"needle","bone_needle":
			var col=STEEL if i.id=="needle" else Color("e3dcc8")
			line(hud,c,v(-8,8),v(8,-8),col,2.2)
			dot(hud,c,v(7,-7),2.6,col)
			hud.pen.arc(c+v(1,2),6.,-.6,2.6,12,STRAW,1.4,true)
		"whetstone":
			poly(hud,c,[v(-10,2),v(5,-7),v(10,-3),v(-5,7)],Color("8b979c"))
			line(hud,c,v(-6,3),v(6,-4),Color("c3ccd0"),1.6)
		"candle":
			hud.draw_rect(Rect2(c+v(-3,-3),v(6,13)),Color("ece0bd"))
			line(hud,c,v(0,-3),v(0,-6),Color("3a2c22"),1.4)
			poly(hud,c,[v(-2.4,-6),v(0,-12),v(2.4,-6),v(0,-4)],hud.GOLD)
		"snowshoes":
			for x in [-5,5]:
				hud.pen.arc(c+v(x,-2),4.6,PI,TAU,12,WOOD,2.,true)
				for s in [-4.6,4.6]:line(hud,c,v(x+s,-2),v(x,10),WOOD,2.)
				for k in 3:line(hud,c,v(x-4+k,-1+k*3),v(x+4-k,-1+k*3),STRAW,1.2)
		"nailed_bat":
			line(hud,c,v(-8,9),v(0,0),Color("a3743f"),3.)
			line(hud,c,v(0,0),v(8,-9),Color("a3743f"),7.)
			for q in [[v(2,-7),v(-2,-10)],[v(7,-2),v(11,1)],[v(5,-10),v(3,-13)],[v(3,1),v(6,5)]]:line(hud,c,q[0],q[1],STEEL,1.6)
		"molotov":
			poly(hud,c,[v(-6,11),v(-6,0),v(-2,-4),v(-2,-8),v(2,-8),v(2,-4),v(6,0),v(6,11)],Color("7fa08a"))
			poly(hud,c,[v(-5,10),v(-5,3),v(5,3),v(5,10)],Color("d9a441"))
			poly(hud,c,[v(-3,-7),v(-4,-11),v(0,-15),v(4,-10),v(3,-7)],Color("ff8a3c"))
		"lasso":
			var rope=Color("c9b182")
			hud.pen.arc(c+v(-3,3),7.4,0.,TAU,22,rope,2.4,true)
			hud.pen.arc(c+v(-2,2),5.2,.5,TAU-.4,18,rope.darkened(.22),1.8,true)
			hud.pen.arc(c+v(6,-7),4.2,0.,TAU,16,rope.lightened(.12),1.8,true)
			line(hud,c,v(3,-3),v(4,-4),rope,2.2)
		"sling":
			hud.pen.arc(c+v(0,-2),7.,-.4,PI+.4,14,HIDE.lightened(.2),1.8,true)
			line(hud,c,v(-6,-5),v(2,-11),HIDE.lightened(.2),1.8)
			line(hud,c,v(6,-5),v(4,-11),HIDE.lightened(.2),1.8)
			dot(hud,c,v(0,5),4.,Color("9a988e"))
		"iron_arrow":
			line(hud,c,v(-9,9),v(6,-6),Color("a98a5a"),1.8)
			poly(hud,c,[v(4,-8),v(11,-11),v(8,-4)],STEEL)
			for k in 2:line(hud,c,v(-9+k*3,9-k*3),v(-10+k*3,3-k*3),Color("e6ddca"),2.2)
		"alarm":
			line(hud,c,v(-11,-8),v(11,-8),STRAW,1.6)
			for k in 3:
				line(hud,c,v(-7+k*7,-8),v(-7+k*7,-3),STRAW,1.)
				hud.draw_rect(Rect2(c+v(-10+k*7,-3),v(5.4,8)),Color("b9c0c0") if k!=1 else Color("b8483c"))
		"soup":
			vase(hud,c,[[9,-2],[8,3],[5,8]],Color("b9c0c0"))
			poly(hud,c,[v(-8,-4),v(8,-4),v(8,-1),v(-8,-1)],Color("6f9a48"))
		"omelette":
			hud.pen.arc(c+v(0,2),8.,PI,TAU,16,Color("e8c45a"),1.,true)
			poly(hud,c,[v(-10,4),v(-7,-4),v(0,-7),v(7,-4),v(10,4)],Color("e8c45a"))
			for q in [v(-3,-1),v(3,1),v(1,-4)]:dot(hud,c,q,1.5,Color("b9783a"))
		"pickles","jam":
			var col=Color("9cc47c") if i.id=="pickles" else Color("7a2f4a")
			vase(hud,c,[[6,-7],[8,-3],[8,5],[6,9]],CLAY)
			poly(hud,c,[v(-5,-9),v(5,-9),v(6,-6),v(-6,-6)],col)
			hud.draw_rect(Rect2(c+v(-5,-1),v(10,5)),col)
		"dried_mushroom","dried_apple":
			var col=Color("b08a62") if i.id=="dried_mushroom" else Color("e2c890")
			for q in [v(-5,-3),v(4,-5),v(-2,5),v(6,4)]:
				dot(hud,c,q,4.4,col)
				hud.pen.arc(c+q,2.4,0,TAU,10,col.darkened(.3),1.2,true)
		"poultice":
			poly(hud,c,[v(-9,-4),v(6,-7),v(9,4),v(-6,7)],Color("e6ddca"))
			dot(hud,c,v(0,0),4.6,Color("5f7d48"))
		"wort_oil":
			vase(hud,c,[[2.4,-10],[2.4,-5],[6,-2],[6,9]],Color(1.,1.,1.,.3))
			hud.draw_rect(Rect2(c+v(-6,0),v(12,9)),Color("c4452e"))
			dot(hud,c,v(0,4),2.4,Color("f0c62e"))
		"splint":
			for x in [-5,5]:line(hud,c,v(x,-10),v(x,10),WOOD,3.4)
			for y in [-5,1,7]:line(hud,c,v(-8,y),v(8,y-1),Color("e6ddca"),3.)
		"soap":
			hud.box(Rect2(c+v(-9,-3),v(18,10)),Color("e8dfc4"),4)
			for q in [[-4,-7,2.6],[3,-8,3.4],[8,-5,1.8]]:hud.pen.circle(c+v(q[0],q[1]),q[2],Color(1.,1.,1.,.75),false,1.2,true)
		"magazine":
			hud.box(Rect2(c+v(-8,-10),v(16,20)),Color("e6dcc4"),1)
			hud.draw_rect(Rect2(c+v(-8,-10),v(16,6)),Color("c0392b"))
			hud.draw_rect(Rect2(c+v(-5,-1),v(10,7)),Color("2f6f73"))
			for k in 2:line(hud,c,v(-3+k*5,-1),v(-3+k*5,-3),Color("2f6f73"),1.4)
		"chip":
			hud.box(Rect2(c+v(-7,-5),v(14,10)),Color("23272b"),1)
			for k in 4:for s in [-1.,1.]:line(hud,c,v(-5+k*3.4,5*s),v(-5+k*3.4,9*s),Color("d5dada"),1.6)
			dot(hud,c,v(-4,-2),1.3,Color("8b979c"))
		"circuit":
			hud.box(Rect2(c+v(-10,-8),v(20,16)),Color("2e7d4f"),2)
			for q in [[-7,-4,3,-4],[3,-4,3,3],[-7,3,-2,3],[6,-5,6,5]]:line(hud,c,v(q[0],q[1]),v(q[2],q[3]),Color("d9c06a"),1.4)
			hud.draw_rect(Rect2(c+v(-5,-2),v(6,4)),Color("23272b"))
			for q in [v(-7,-4),v(6,5),v(-7,3)]:dot(hud,c,q,1.6,Color("e8e2c8"))
		"solder":
			for k in 3:hud.pen.arc(c+v(0,2),3.+k*2.4,0,TAU,20,Color("c3cacd"),1.7,true)
			line(hud,c,v(6,-2),v(10,-10),Color("c3cacd"),1.7)
		"solder_iron":
			line(hud,c,v(-9,9),v(-1,1),Color("c0642e"),5.)
			line(hud,c,v(-1,1),v(7,-7),STEEL,2.8)
			line(hud,c,v(7,-7),v(10,-10),Color("ff9a4a"),1.8)
		"cell","solar":
			hud.box(Rect2(c+v(-10,-8),v(20,16)),Color("9aa3a8"),1)
			hud.draw_rect(Rect2(c+v(-9,-7),v(18,14)),Color("22396a"))
			var many=1 if i.id=="cell" else 2
			for k in range(1,many*2):line(hud,c,v(-9+18./(many*2)*k,-7),v(-9+18./(many*2)*k,7),Color("8fa6c9"),1.)
			line(hud,c,v(-9,0),v(9,0),Color("8fa6c9"),1.)
		"dynamo":
			dot(hud,c,v(-1,2),7.,Color("5d646b"))
			dot(hud,c,v(-1,2),3.,Color("c0642e"))
			line(hud,c,v(-1,2),v(8,-6),STEEL,2.4)
			line(hud,c,v(8,-6),v(8,-11),Color("8a6238"),3.4)
		"lure":
			hud.box(Rect2(c+v(-8,-2),v(11,11)),Color("8b9298"),2)
			poly(hud,c,[v(3,1),v(10,-5),v(10,9),v(3,5)],Color("4a5359"))
			dot(hud,c,v(-3,3),2.,Color("e04a3a"))
			for k in 2:hud.pen.arc(c+v(-3,-4),4.+k*3.4,-PI*.8,-PI*.2,10,Color("ffd98a"),1.5,true)
		"sensor":
			hud.box(Rect2(c+v(-7,-3),v(14,10)),Color("3d4a45"),2)
			hud.pen.arc(c+v(0,-3),4.6,PI,TAU,12,Color("e8e2c8"),3.4,true)
			dot(hud,c,v(0,3),1.9,Color("e04a3a"))
			for s in [-1.,1.]:hud.pen.arc(c+v(0,-2),10.,-PI*.5+s*.5,-PI*.5+s*1.1,8,Color("ffd98a"),1.5,true)
		"dead_set":
			hud.box(Rect2(c+v(-10,-8),v(20,15)),Color("5a4636"),2)
			hud.draw_rect(Rect2(c+v(-8,-6),v(12,11)),Color("2a363b"))
			for q in [[-6,-5,-2,0],[-2,0,-5,4],[-2,0,3,1]]:line(hud,c,v(q[0],q[1]),v(q[2],q[3]),Color("a9b8bd"),1.)
			for k in 2:dot(hud,c,v(7,-3+k*5),1.5,Color("c9a04a"))
		"dead_flashlight","dead_radio","dead_heater","dead_coolbox","dead_generator":
			# The device itself, with a red cross on it.
			hud.life_screen.thing({"id":i.id.substr(5),"n":1},c)
			for s in [-1.,1.]:line(hud,c,v(4,5-4*s),v(11,5+4*s),Color("ff6a55"),2.6)
		_:return false
	return true
