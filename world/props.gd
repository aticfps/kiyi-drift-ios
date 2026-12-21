extends RefCounted
# Breakable things, built as data on a worker thread. settlement.place() makes the nodes.
# Each returns a spec: kind (house, pole, pile), batch in world space, ground point p,
# solids, and strength. Piles also carry the loose logs they collapse into.
const Decay=preload("res://world/decay.gd")
const Identity=preload("res://world/identity.gd")
const Sign=preload("res://world/sign.gd")
const TRADES=["BAKKAL","BAKKAL","BAKKAL","FIRIN","BERBER","KAFE","ECZANE"]
const L=preload("res://world/land.gd")
const Batch=preload("res://world/batch.gd")
const Flora=preload("res://world/flora.gd")

# Visible facades use local +Z. Every plan rotates its collider with the mesh.
const PALETTES={
	"coast":["ebd8b8","dcae91","f3e2cd","376b6b","b65d3b"],
	"highland":["84766a","c3b49a","916040","583627","465061"],
	"timber":["eee4d1","e3cfb0","f4e7ce","5b4131","a35136"],
	"plain":["ba845a","edd1a3","d7aa71","72523c","a74f33"]
}
const HOMES={
	"coast":["villa","villa","terrace","inn"],
	"highland":["chalet","lodge","chalet","barn"],
	"timber":["lodge","chalet","mill","lodge"],
	"plain":["terrace","villa","barn","barn"]
}

# Tag surfaces before rotating the batch. Keep texture coordinates in metres,
# relative to the building, so even distant towns have crisp masonry and tiles.
static func finish_surfaces(b):
	for k in b.verts.size():
		var v=b.verts[k]
		var n=b.normals[k].abs()
		var material=b.uvs[k].x
		b.uv2s[k].y=material
		if material==2.:
			b.uvs[k]=Vector2(v.x,v.z) if n.z>n.x else Vector2(v.z,v.x)
		else:
			b.uvs[k]=Vector2(v.x if n.z>n.x else v.z,v.y)

# Outward facing cards keep the window details cheap even on multi-storey houses.
static func panel(b,x,y,z,w,h,col):
	var a=Vector3(x-w*.5,y-h*.5,z)
	var u=Vector3.RIGHT*w
	var v=Vector3.UP*h
	b.quad(a,a+u,a+u+v,a+v,col)

# A card facing any horizontal direction n, for windows on wings and side walls.
static func card(b,c:Vector3,n:Vector3,w:float,h:float,col:Color):
	var right=Vector3.UP.cross(n)*w
	var up=Vector3.UP*h
	var a=c-right*.5-up*.5
	b.quad(a,a+right,a+right+up,a+up,col)

static func window(b,c:Vector3,n:Vector3,w:float,h:float,frame:Color,lit:bool):
	card(b,c+n*.02,n,w+.16,h+.16,frame)
	b.tag.x=3.
	card(b,c+n*.04,n,w,h,Color("758083") if lit else Color("3b4c51"))
	b.tag.x=0.
	card(b,c+n*.055,n,.05,h,frame)
	card(b,c+n*.058+Vector3.DOWN*(h*.5+.07),n,w+.3,.1,frame)

# Rear wings make L, T and U plans. Wings are a floor lower than the main block,
# with their own windows and a flat or lean-to roof.
static func wings(b,rng,shape,w,d,floors,wall,trim,roof,pitched)->Array:
	var out=[]
	var count=2 if shape=="U" else 1
	var levels=maxi(1,floors-1)
	var h=levels*2.8+.22
	var wd=rng.randf_range(1.,1.25)
	var ww=rng.randf_range(1.3,1.8) if shape=="T" else rng.randf_range(1.15,1.55)
	for k in count:
		var side=1. if k==0 else -1.
		if shape=="L" and rng.randf()<.5:side=-1.
		var ox=0. if shape=="T" else side*(w-ww)
		var oz=-(d+wd-.15)
		var c=Vector3(ox,0,oz)
		b.tag.x=1.
		b.box(c+Vector3.UP*(h-1.1)*.5,Vector3(2*ww,h+1.1,2*wd),wall*.95)
		b.tag.x=0.
		b.box(c+Vector3.UP*.05,Vector3(2*ww+.1,.18,2*wd+.1),Color("70665b"))
		for f in levels:
			var y=1.75+2.8*f
			var lit=rng.randf()<.25
			window(b,c+Vector3(0,y,-wd),Vector3.BACK*-1.,1.,1.3,trim,lit)
			var out_x=signf(ox) if ox!=0. else (1. if rng.randf()<.5 else -1.)
			window(b,c+Vector3(out_x*ww,y,0),Vector3(out_x,0,0),.9,1.3,trim,false)
		if pitched:
			b.tag.x=2.
			b.box(c+Vector3(0,h+.32,.05),Vector3(2*ww+.5,.18,2*wd+.55),roof*.95,Basis(Vector3.RIGHT,.26))
			b.tag.x=0.
		else:
			b.box(c+Vector3.UP*h,Vector3(2*ww+.2,.24,2*wd+.2),trim)
			b.box(c+Vector3.UP*(h+.13),Vector3(2*ww-.2,.06,2*wd-.2),Color("99968c"))
		out.append([Vector2(ox,oz),ww,wd])
	return out

static func pipe(b,a:Vector3,c:Vector3,col:Color):
	b.rod(a,c,.055,col,5,-1,false)

# Air conditioner on a wall facing n.
static func aircon(b,c:Vector3,n:Vector3):
	var right=Vector3.UP.cross(n)
	b.box(c,(right*.82+Vector3.UP*.56+n*.3).abs(),Color("d6d3c8"))
	card(b,c+n*.16+right*.13,n,.38,.38,Color("4b5054"))
	card(b,c+n*.17+right*.13,n,.3,.04,Color("8a8d88"))
	b.box(c+Vector3.DOWN*.33,(right*.7+Vector3.UP*.05+n*.34).abs(),Color("5d5e5a"))

static func dish(b,c:Vector3,n:Vector3):
	b.box(c-n*.12,(n*.25+Vector3(.06,.06,.06)).abs()+Vector3(.06,.06,.06),Color("6d6f6c"))
	var face=(n+Vector3.UP*.55).normalized()
	b.rod(c,c+face*.07,.36,Color("dcdcd5"),10,.31)
	b.rod(c+face*.05,c+face*.42,.018,Color("6d6f6c"),3,-1,false)

# Solar water heater, common on Turkish roofs: tilted collector and a white tank.
static func solar_heater(b,c:Vector3,yaw:float):
	var turn=Basis(Vector3.UP,yaw)
	var tilt=turn*Basis(Vector3.RIGHT,-.62)
	b.tag.x=3.
	b.box(c+turn*Vector3(0,.55,0),Vector3(1.05,.06,1.75),Color("29384d"),tilt)
	b.tag.x=0.
	b.box(c+turn*Vector3(0,.56,0),Vector3(1.13,.04,1.83),Color("9a9c98"),tilt)
	var tank=c+turn*Vector3(0,1.18,-.72)
	b.rod(tank-turn*Vector3(.62,0,0),tank+turn*Vector3(.62,0,0),.24,Color("e6e4dc"),8)
	for x in [-.45,.45]:
		b.rod(c+turn*Vector3(x,0,.62),c+turn*Vector3(x,.25,.62),.03,Color("6d6f6c"),3,-1,false)
		b.rod(c+turn*Vector3(x,0,-.72),c+turn*Vector3(x,1.,-.72),.035,Color("6d6f6c"),3,-1,false)

static func antenna(b,c:Vector3,height:float):
	b.rod(c,c+Vector3.UP*height,.035,Color("6d6f6c"),4,-1,false)
	for k in 3:
		var y=height-.25-k*.32
		var len=.75-k*.15
		b.box(c+Vector3.UP*y,Vector3(len,.03,.03),Color("7c7e7a"))
		b.box(c+Vector3(0,y,.18),Vector3(.03,.03,.36),Color("7c7e7a"))

# Steel fire escape on a side wall facing +X, with landings and alternating flights.
static func fire_escape(b,x:float,floors:int,d:float):
	var steel=Color("5a3d30")
	for f in range(1,floors):
		var y=f*2.8+.18
		b.box(Vector3(x+.5,y,0),Vector3(.95,.07,2.5),steel)
		for z in [-1.22,1.22]:b.rod(Vector3(x+.95,y,z),Vector3(x+.95,y+1.,z),.025,steel,3,-1,false)
		b.box(Vector3(x+.95,y+.98,0),Vector3(.04,.04,2.5),steel)
		b.box(Vector3(x+.5,y+.98,1.25),Vector3(.95,.04,.04),steel)
		var sign_z=1. if f%2 else -1.
		if f>1:
			var from=Vector3(x+.5,y-2.8,-sign_z*.9)
			var to=Vector3(x+.5,y,sign_z*.9)
			var mid=(from+to)*.5
			var span=to-from
			b.box(mid,Vector3(.6,.07,span.length()),steel,Basis(Vector3.RIGHT,atan2(span.y,absf(span.z))*-sign_z))
	b.rod(Vector3(x+.92,.1,-1.15),Vector3(x+.92,(floors-1)*2.8+1.2,-1.15),.03,steel,3,-1,false)

static func veranda(b,w:float,d:float,wall:Color,trim:Color,roof:Color):
	var depth=1.45
	var half=w*.82
	b.box(Vector3(0,.18,d+depth*.5+.05),Vector3(half*2,.3,depth),Color("8b6a4c"))
	for x in [-half+.12,-half*.33,half*.33,half-.12]:
		b.box(Vector3(x,1.45,d+depth-.08),Vector3(.13,2.4,.13),trim)
	b.box(Vector3(0,.82,d+depth-.08),Vector3(half*2,.07,.07),trim)
	b.tag.x=2.
	b.box(Vector3(0,2.72,d+depth*.5),Vector3(half*2+.3,.12,depth+.35),roof*.9,Basis(Vector3.RIGHT,.2))
	b.tag.x=0.

static func garage_door(b,x:float,d:float):
	b.box(Vector3(x,1.13,d+.1),Vector3(2.35,2.25,.12),Color("6a6e6b"))
	for k in 7:b.box(Vector3(x,.24+k*.31,d+.17),Vector3(2.2,.24,.05),Color("bdbab0")*(.92+.02*k))

static func facade(b,width,depth,floors,side,timber,coast,shop,trim,seed):
	var start=b.verts.size()
	var frame=Color("513e31") if timber else Color("ebdac0")
	var rim=Color("aa886b") if coast else Color("695143")
	var count=4 if width>3.7 else 3
	for f in floors:
		var z=depth+(.49 if timber and f>0 else .0)
		var y=1.83+2.8*f
		if f==0 and shop and side==0:continue
		for j in count:
			var x=((j+.5)*2./count-1.)*width
			if f==0 and side%2==0 and absf(x)<1.13:continue
			var w=.91 if timber else (1.06 if coast else 1.29)
			var h=1.61 if timber or coast else 1.42
			panel(b,x,y,z+.018,w+.22,h+.22,rim)
			panel(b,x,y,z+.033,w+.12,h+.12,frame)
			b.tag.x=3.
			panel(b,x,y,z+.051,w,h,Color("3b4c51") if (j+f+side+seed)%4 else Color("758083"))
			b.tag.x=0.
			panel(b,x,y,z+.065,.055,h,frame)
			panel(b,x,y+.21,z+.068,w,.06,frame)
			panel(b,x,y-h*.5-.095,z+.07,w+.33,.115,frame)
			if coast and count==3:
				for sign_x in [-1.,1.]:
					b.tag.x=4.
					panel(b,x+sign_x*(w*.5+.28),y,z+.022,.37,h+.08,trim)
					b.tag.x=0.
		if timber and f>0:
			for x in [-width+.08,0.,width-.08]:panel(b,x,y-.21,z+.029,.13,2.8,frame)
	if side%2==0 and not (shop and side==0):
		panel(b,0,1.39,depth+.026,1.68,2.46,rim)
		panel(b,0,1.33,depth+.05,1.35,2.32,trim)
		for x in [-.32,.32]:
			panel(b,x,1.05,depth+.066,.52,1.35,trim*.72)
			panel(b,x,2.11,depth+.066,.52,.51,Color("37474b"))
		b.box(Vector3(0,.13,depth+.28),Vector3(1.87,.25,.6),Color("b7a389"))
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,side*PI*.5),Vector3.ZERO)

static func hip_roof(b,w,d,top,roof,rng,timber):
	var over=.45 if timber else .42
	w+=over
	d+=over
	var h=clampf(d*rng.randf_range(.4,.65),1.32,2.53)
	var ridge=maxf(.46,w-d*.84)
	var a=Vector3(-w,top,d)
	var c=Vector3(w,top,d)
	var e=Vector3(w,top,-d)
	var g=Vector3(-w,top,-d)
	var l=Vector3(-ridge,top+h,0)
	var r=Vector3(ridge,top+h,0)
	b.box(Vector3(0,top-.08,0),Vector3(w*2,.18,d*2),Color("5e4436"))
	b.tag.x=2.
	b.quad(a,c,r,l,roof)
	b.quad(e,g,l,r,roof*.92)
	b.tri(c,e,r,roof*.91)
	b.tri(g,a,l,roof*.96)
	b.tag.x=0.
	for line in [[a,l],[c,r],[e,r],[g,l],[l,r]]:
		b.rod(line[0],line[1],.092,roof*1.15,5)
	for k in rng.randi_range(1,2):
		var x=w*(.52 if k else -.52)
		var y=top+h+.38
		var z=d*rng.randf_range(-.45,.45)
		b.tag.x=1.
		b.box(Vector3(x,(top+y)*.5,z),Vector3(.55,y-top,.58),Color("be9474"))
		b.tag.x=0.
		b.box(Vector3(x,y,z),Vector3(.74,.15,.76),Color("705046"))
		b.box(Vector3(x,y+.17,z),Vector3(.42,.22,.43),Color("784836"))

static func house(rng:RandomNumberGenerator,p:Vector2,yaw:float,chill:float,town:Dictionary,i:int,j:int)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var palette=PALETTES[town.style]
	var wall=Color(palette[rng.randi_range(0,2)])*rng.randf_range(.91,1.05)
	var trim=Color(palette[3])
	var roof=Color(palette[4])*rng.randf_range(.82,1.12)
	var plan=HOMES[town.style][rng.randi_range(0,3)]
	var core=p.distance_to(town.p)<63.
	var zone=Vector2i(floori(i/4.),floori(j/4.))
	var trade=L.hash2(town.cell.x*31+zone.x,town.cell.y*31+zone.y,103)
	if town.size==3:
		if core:
			if i==1 and j==1:plan="clock"
			elif trade<.6:plan=["shop","flats","inn","shop"][rng.randi_range(0,3)]
			elif rng.randf()<.62:plan="flats"
		elif trade<.35:plan="mill" if rng.randf()<.58 else "garage"
		elif rng.randf()<.53:plan="flats"
	elif town.size==2 and core and rng.randf()<.5:plan="shop" if trade<.65 else "inn"
	# Trade on the ground floor: every shop has a sign, and some blocks of flats near
	# the centre let their street floor to a grocer, a barber, a bakery or a bank.
	var label=""
	var ring=p.distance_to(town.p)/town.radius
	var pick=L.hash2(town.cell.x*79+i,town.cell.y*79+j,700)
	if plan=="shop":label=TRADES[int(pick*TRADES.size())]
	elif plan in ["flats","inn"] and town.size>=2 and ring<.6 and L.hash2(town.cell.x*83+i,town.cell.y*83+j,701)<.32:
		label="BANKA" if ring<.35 and pick<.15 else TRADES[int(pick*TRADES.size())]
	var coast=town.style=="coast"
	var timber=town.style=="timber" and plan not in ["garage","mill","barn","clock"]
	var historic=(coast or timber) and plan not in ["garage","mill","barn","clock"]
	var details=RandomNumberGenerator.new()
	details.seed=rng.seed^75241
	if coast:trim=Color(["416e72","637857","7f4638","435a70"][details.randi_range(0,3)])
	var big=plan in ["mill","barn","flats","garage","inn"]
	var w=4. if big else rng.randf_range(2.52,3.46)
	var d=2.95 if big else rng.randf_range(2.04,2.65)
	var floors=rng.randi_range(2,3) if plan=="flats" else (2 if plan in ["inn","lodge","clock"] else 1)
	if historic:
		w=details.randf_range(3.7,4.18) if big else details.randf_range(3.23,3.92)
		d=details.randf_range(2.92,3.37)
		if timber:
			# Allow room for both the projecting floor and the eaves on diagonal lots.
			w=minf(w,3.84)
			d=minf(d,3.18)
		floors=maxi(2,floors)
		if timber and details.randf()<.29:floors=3
	if historic and plan in ["shop","villa","chalet"] and details.randf()<.53:floors=1
	if historic:roof=Color(["99432c","b45e3c","c7764b","864332","9b5139"][details.randi_range(0,4)])
	var top=.22+floors*2.8
	var dark=Color("283841")
	var cream=Color("f0deb8")
	if plan=="barn":wall=Color("983f31")
	if plan in ["mill","garage"]:wall=Color("7a8c8a")
	# Plan shape: most ordinary detached houses get a rear wing (L, T or U).
	var shape=""
	if plan in ["villa","chalet","lodge","terrace","inn","flats"] and not core and details.randf()<.62:
		shape=["L","L","T","U"][details.randi_range(0,3)]
		d=minf(d,2.35)
		w=minf(w,3.5)
	b.box(Vector3(0,-.42,0),Vector3(w*2+.12,1.33,d*2+.12),Color("70665b"))
	# Ground floor panels keep dents local on wide buildings.
	b.tag.x=1.
	var stone=Color("9c8973") if timber else (wall*.91 if coast else wall)
	for side in [-1.,1.]:
		for k in 6:
			b.box(Vector3(w*((k+.5)/3.-1.),1.62,side*(d-.11)),Vector3(w/3.,2.8,.22),stone)
			b.box(Vector3(side*(w-.11),1.62,d*((k+.5)/3.-1.)),Vector3(.22,2.8,d/3.),stone*.92)
	b.tag.x=0.
	if floors>1:
		var extra=.48 if timber else 0.
		b.tag.x=1. if coast and plan!="flats" else 5.
		b.box(Vector3(0,3.02+(top-3.02)*.5,0),Vector3(2*w+extra*2,top-3.02,2*d+extra*2),wall)
		b.tag.x=0.
		for f in range(1,floors+1):
			b.box(Vector3(0,f*2.8+.22,0),Vector3(2*(w+extra)+.2,.19,2*(d+extra)+.2),trim if timber else wall*.75)
	var service=plan in ["mill","barn","garage","shop","inn"] or label!=""
	for side in 4:
		var width=w if side%2==0 else d
		var depth=d if side%2==0 else w
		facade(b,width,depth,floors,side,timber,coast,service,trim,details.randi_range(0,7))
	if plan in ["shop","inn"]:
		var stripe=[Color("b73e26"),trim,Color("dd982f"),Color("345d4a")][rng.randi_range(0,3)]
		for k in 11:
			var x=w*((k+.5)/5.5-1.)
			b.box(Vector3(x,2.58,d+.63),Vector3(2*w/11.,.14,1.45),cream if k%2 else stripe,Basis(Vector3.RIGHT,.24))
		panel(b,0,1.37,d+.06,1.4,2.36,trim)
		panel(b,0,1.51,d+.08,1.15,1.83,dark)
		for x in [-.62,.62]:b.box(Vector3(w*x,1.36,d+.17),Vector3(w*.67,1.95,.13),dark)
		b.box(Vector3(0,3.24,d),Vector3(4.,.9,.25),trim)
		if label!="":Sign.board(b,0.,3.24,d+.14,label)
	if label!="" and plan!="shop":
		# Shopfront let into the ground floor of the block.
		panel(b,0,1.4,d+.07,2*w-.4,2.5,Color("383d40"))
		b.tag.x=3.
		for k in 3:panel(b,(k-1)*(2*w-.6)/3.,1.35,d+.09,(2*w-.6)/3.-.15,2.1,Color("2a3a44") if k!=1 else Color("1f2a30"))
		b.tag.x=0.
		Sign.board(b,0.,2.95,d+.1,label)
	if plan in ["barn","garage","mill"]:
		var paint=cream if plan=="barn" else Color("e3a33c")
		b.box(Vector3(0,1.42,d+.16),Vector3(3.8,2.77,.15),trim)
		if plan=="barn":
			for k in [-1,1]:b.box(Vector3(0,1.42,d+.26),Vector3(4.5,.17,.08),paint,Basis(Vector3.BACK,k*.61))
		else:
			for k in 7:b.box(Vector3(0,.4+k*.36,d+.25),Vector3(3.69,.32,.07),paint*(.78+.03*k))
	if not timber and plan in ["flats","lodge","villa"]:
		# Balconies differ floor by floor: open rails, glazed-in (cam balkon) or none.
		var span=details.randf_range(.9,1.7)*w
		var shift=details.randf_range(-1.,1.)*(1.7*w-span)*.5
		for f in range(0 if floors==1 else 1,floors):
			var h=f*2.8+.24
			var kind=details.randi_range(0,4)
			if kind==4 and floors>2:continue
			b.box(Vector3(shift,h,d+.52),Vector3(span,.17,1.25),cream)
			if kind==3:
				b.box(Vector3(shift,h+.45,d+1.08),Vector3(span,.8,.08),wall*.9)
				b.tag.x=3.
				b.box(Vector3(shift,h+1.42,d+1.08),Vector3(span-.1,1.15,.05),Color("50646b"))
				b.tag.x=0.
				for k in 4:b.box(Vector3(shift+(k-1.5)*span/3.,h+1.42,d+1.11),Vector3(.06,1.15,.06),Color("d9d6cc"))
				b.box(Vector3(shift,h+2.04,d+.95),Vector3(span+.1,.08,.4),Color("d9d6cc"))
				continue
			var posts=maxi(3,int(span/.55))
			for k in posts:b.box(Vector3(shift+(k-(posts-1)*.5)*span/posts,h+.43,d+1.),Vector3(.082,.82,.092),trim)
			b.box(Vector3(shift,h+.85,d+1.),Vector3(span-.01,.11,.12),trim)
	if timber and floors>=2 and details.randf()<.67:
		# Supported central bay with a tiled hood.
		var z=d+1.4
		b.box(Vector3(0,4.4,z-.55),Vector3(3.32,2.8,1.1),wall)
		for x in [-1.43,1.43]:
			b.box(Vector3(x,2.55,d+.81),Vector3(.19,.21,1.62),trim,Basis(Vector3.RIGHT,-.73))
		for x in [-1.,0.,1.]:
			panel(b,x,4.55,z+.01,.91,1.88,trim)
			panel(b,x,4.55,z+.03,.73,1.67,dark)
			panel(b,x,4.78,z+.05,.73,.07,trim)
		for y in [3.02,5.78]:b.box(Vector3(0,y,z-.54),Vector3(3.58,.19,1.29),trim)
		b.tag.x=2.
		b.box(Vector3(0,5.94,z-.32),Vector3(3.76,.16,1.73),roof,Basis(Vector3.RIGHT,.28))
		b.tag.x=0.
	var flat=false
	if historic and not (coast and plan in ["terrace","flats","shop"] and details.randf()<.63):
		hip_roof(b,w+(.48 if timber else 0.),d+(.48 if timber else 0.),top,roof,details,timber)
	elif historic or plan in ["terrace","garage","shop","clock"] or (plan=="flats" and rng.randf()<.57):
		flat=true
		b.box(Vector3(0,top,0),Vector3(2*w+.4,.29,2*d+.42),trim)
		b.box(Vector3(0,top+.15,0),Vector3(2*w-.24,.1,2*d-.24),Color("99968c"))
		if plan=="clock":
			b.box(Vector3(0,top+1.42,0),Vector3(2.56,3.,2.56),wall)
			for side in [-1.,1.]:
				var face=Vector3(0,top+1.55,side*1.31)
				b.rod(face,face+Vector3(0,0,side*.09),.91,cream,12)
				b.box(face+Vector3(.23,.25,side*.12),Vector3(.13,.83,.08),dark,Basis(Vector3.BACK,-.71))
			b.rod(Vector3.UP*(top+2.9),Vector3.UP*(top+5.22),2.36,trim,4,.09)
		elif plan=="garage" or (plan=="flats" and rng.randf()<.4):
			for k in 3:
				var x=(k-1)*w*.56
				var frame=Basis(Vector3.RIGHT,.23)
				b.box(Vector3(x,top+.56,0),Vector3(.52*w,.1,2.65),cream,frame)
				b.box(Vector3(x,top+.62,0),Vector3(.49*w,.06,2.52),Color("344a61"),frame)
		elif plan=="terrace" or (plan=="shop" and rng.randf()<.5):
			for x in [-1,1]:
				for z in [-1,1]:b.box(Vector3(w*.55+x*.88,top+.88,z*1.32),Vector3(.14,1.5,.14),trim)
			for k in 6:b.box(Vector3(w*.55,top+1.64,(k-2.5)*.55),Vector3(2.25,.13,.38),trim)
		else:
			b.box(Vector3(-w*.48,top+.55,0),Vector3(1.54,.75,1.92),wall)
			b.rod(Vector3(w*.57,top+.2,-.56),Vector3(w*.57,top+1.24,-.56),.57,Color("4c5961"),10)
	else:
		var count=2 if plan=="mill" else 1
		var half=w/count
		var rise=half*(1.2 if plan=="chalet" else (.33 if plan=="mill" else .64))
		for k in count:
			var cx=-w+half*(1.+k*2.)
			for side in [-1.,1.]:
				var z=d*side
				b.tri(Vector3(cx-half,top,z),Vector3(cx+half,top,z),Vector3(cx,top+rise,z),wall)
				var angle=atan2(rise,half)
				b.tag.x=2.
				b.box(Vector3(cx+side*half*.5,top+rise*.5,0),Vector3(Vector2(half,rise).length()+.68,.22,2*d+.83),roof,Basis(Vector3.BACK,-side*angle))
			b.tag.x=0.
			b.box(Vector3(cx,top+rise+.07,0),Vector3(.22,.18,2*d+.87),roof*.7)
		if plan=="mill":
			b.rod(Vector3(w*.65,top,-1.),Vector3(w*.65,top+4.7,-1.),.55,Color("944d35"),9,.38)
		else:b.box(Vector3(-w*.6,top+rise*.51,-.9),Vector3(.59,2.04,.62),Color("78483a"))
	if coast and historic and floors>1 and details.randf()<.69:
		# Flower boxes on the balcony rail or below the street-facing windows.
		var z=d+(1.11 if plan in ["flats","villa"] else .22)
		var blossom=Color(["c14e76","a1355c","e8b5a3"][details.randi_range(0,2)])
		for x in [-w*.63,w*.63]:
			b.box(Vector3(x,3.71,z),Vector3(1.49,.26,.34),Color("a25c41"))
			for k in 7:
				var px=x+(k-3)*.21
				var py=details.randf_range(3.79,4.01)
				panel(b,px,py,z+.19,.32,details.randf_range(.26,.61),Color("42623b"))
				panel(b,px+.04,py+.07,z+.21,.17,.15,blossom)
	var extras=[]
	if shape!="":extras=wings(b,details,shape,w,d,floors,wall,trim,roof,not flat)
	var modern=not timber and plan not in ["barn","mill","clock"]
	var grey=Color("5b5f5e")
	# Downpipes at the front corners and a gutter under pitched eaves.
	if plan not in ["barn","clock"]:
		for x in [-1.,1.]:pipe(b,Vector3(x*(w+.08),.05,d+.08),Vector3(x*(w+.08),top+.05,d+.08),grey)
		if not flat:b.box(Vector3(0,top+.02,d+.5),Vector3(2*w+.85,.1,.12),grey)
	if modern:
		for f in range(0 if plan=="shop" else 1,floors):
			for x in [-1.,1.]:
				if details.randf()<.42:aircon(b,Vector3(x*(w+.17),f*2.8+.95,details.randf_range(-.5,.5)*d),Vector3(x,0,0))
		if plan in ["flats","terrace","villa","shop","inn"] and details.randf()<.55:
			var x=1. if details.randf()<.5 else -1.
			dish(b,Vector3(x*(w+.2),top-.75,d*.55),Vector3(x,0,.4).normalized())
	if flat and plan not in ["clock"]:
		var units=details.randi_range(0,3) if town.style!="timber" else 0
		for k in units:solar_heater(b,Vector3(-w*.55+k*1.25,top+.2,-d*.2),0.)
	elif not flat and details.randf()<.5:
		antenna(b,Vector3(w*.35,top+.6,-d*.25),3.4)
	if plan=="flats" and floors>=3 and not historic and details.randf()<.6:
		fire_escape(b,w,floors,d)
	var rich=Identity.wealth(town,i,j)
	# Poor streets: starter bars left on flat roofs for a floor never built, and a
	# corrugated lean-to against the side wall for coal and tools.
	if rich<.45 and flat and modern and plan not in ["shop","clock"] and details.randf()<.55:
		rebar(b,w,d,top,details)
	var shed=0.
	if rich<.36 and shape=="" and plan not in ["clock","mill","terrace","shop"] and details.randf()<.5:
		shed=lean_to(b,w,d,details)
	if plan in ["chalet","lodge","villa","barn"] and floors<=2 and not (timber and floors>=2) and details.randf()<.45:
		veranda(b,w,d,wall,trim,roof)
	elif plan in ["villa","chalet"] and details.randf()<.4:
		garage_door(b,w*.45,d)
	# Back yards: a pool behind the better-off villas (green and leaf-strewn once the
	# owners left), a chicken coop with its wire run behind the poor houses.
	var yard=[]
	var yard_kind=""
	if shape=="" and plan in ["villa","chalet","lodge"] and rich>.68 and d<=4. and details.randf()<.55:
		yard=pool(b,w,d,Decay.condition_at(p),details)
		yard_kind="pool"
	elif shape=="" and plan not in ["clock","mill","shop","flats","inn"] and rich<.42 and details.randf()<.4:
		yard=place_coop(b,p,yaw,w,d,shed,details)
		yard_kind="coop"
	Decay.dress(b,p,w,d,[top],.48 if timber and floors>1 else 0.)
	finish_surfaces(b)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	var solids=footprint(p,yaw,w,d)
	for c in yard:
		var q=p+Vector2(c.x,c.y).rotated(yaw)
		solids.append(Vector3(q.x,q.y,c.z))
	if shed!=0.:
		for z in [-.8,.6]:
			var q=p+Vector2(shed,z).rotated(yaw)
			solids.append(Vector3(q.x,q.y,.8))
	for wing in extras:
		var centre=p+wing[0].rotated(yaw)
		for q in footprint(centre,yaw,wing[1]+.3,wing[2]+.3):solids.append(Vector3(q.x,q.y,.9))
	return {"kind":"house","plan":plan,"label":label,"shape":shape,"yard":yard_kind if not yard.is_empty() else "","width":w,"depth":d,"batch":b,"p":p,"solids":solids}

static func footprint(p,yaw,w,d):
	var solids=[]
	var nx=ceili((w-1.)*1.33)
	var nz=ceili((d-1.)*1.33)
	for x in nx+1:
		for z in nz+1:
			var q=p+Vector2((2.*x/nx-1.)*(w-1.),(2.*z/nz-1.)*(d-1.)).rotated(yaw)
			solids.append(Vector3(q.x,q.y,1.))
	return solids

static func pile(rng:RandomNumberGenerator,p:Vector2,yaw:float,rows:int,chill:float)->Dictionary:
	var along=Vector3(cos(yaw),0,sin(yaw))
	var across=Vector3(-along.z,0,along.x)
	var base=L.xyz(p)
	var length=rng.randf_range(2.6,3.4)
	var b=Batch.new()
	b.chill=chill
	var r=.19
	for row in rows:
		var count=rows+1-row
		for i in count:
			var at=base+across*((i-(count-1)*.5)*r*2.05)+Vector3.UP*(r+row*r*1.75)
			var shift=along*rng.randf_range(-.15,.15)
			b.rod(at-along*length*.5+shift,at+along*length*.5+shift,r*rng.randf_range(.88,1.08),Color("6b4a30")*rng.randf_range(.85,1.1),7)
			b.rod(at+along*(length*.5+.01)+shift,at+along*(length*.5+.03)+shift,r*.8,Color("d8b07a"),7)
	for s in [-1,1]:b.box(base+across*s*(rows*r*1.1+.1)+Vector3.UP*.6,Vector3(.12,1.3,.12),Color("4d3322"))
	var loose=Batch.new()
	for i in int(rows*(rows+3)*.5):
		var a=yaw+rng.randf_range(-.9,.9)
		var dir=Vector3(cos(a),0,sin(a))
		var at=p+Vector2(rng.randf_range(-2.2,2.2),rng.randf_range(-2.2,2.2))
		var y=L.xyz(at,r*.9)
		loose.rod(y-dir*length*.5,y+dir*length*.5,r,Color("6b4a30")*rng.randf_range(.8,1.05),7)
	var solids=[]
	for k in [-.6,.6]:
		var q=p+Vector2(along.x,along.z)*length*.5*k
		solids.append(Vector3(q.x,q.y,.62+rows*.08))
	return {"kind":"pile","batch":b,"loose":loose,"p":p,"solids":solids,"strength":1.}

static func sapling(rng:RandomNumberGenerator,p:Vector2,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	Flora.pine(b,rng,p,rng.randf_range(2.2,3.4))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.16)],"strength":.55}

# Road marker post with a reflective band.
static func post(p:Vector2,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var a=L.xyz(p)
	b.box(a+Vector3.UP*.4,Vector3(.145,.91,.145),Color("f3e7cf"))
	b.box(a+Vector3.UP*.66,Vector3(.15,.23,.15),Color("b63520"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.13)],"strength":.35}

# Wooden power pole with a cross arm. Spans are connected after both poles load.
static func power_pole(p:Vector2,yaw:float,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var at=L.xyz(p)
	b.rod(at-Vector3.UP*.4,at+Vector3.UP*6.2,.145,Color("926041"),8,.105)
	var arm=Basis(Vector3.UP,-yaw)
	b.box(at+Vector3.UP*5.85,Vector3(2.9,.16,.13),Color("5c4436"),arm)
	for z in [-1.2,0.,1.2]:
		b.box(at+Vector3(0,6.03,0)+arm*Vector3(z,0,0),Vector3(.14,.29,.14),Color("382e29"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.18)],"strength":1.}

static func lamp(p:Vector2,chill:float)->Dictionary:
	var b=Batch.new()
	b.chill=chill
	var at=L.xyz(p)
	b.rod(at,at+Vector3.UP*4.2,.07,Color("2d3134"),6,.05)
	b.box(at+Vector3(0,4.25,0),Vector3(.5,.16,.34),Color("2d3134"))
	b.box(at+Vector3(0,4.14,0),Vector3(.36,.06,.24),Color("ffe2a1"))
	return {"kind":"pole","batch":b,"p":p,"solids":[Vector3(p.x,p.y,.12)],"strength":.7}

# Columns cast up to a stub with steel starter bars standing out of them.
static func rebar(b,w,d,top,rng:RandomNumberGenerator):
	var rust=Color("6e4a34")
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var c=Vector3(x*(w-.25),top,z*(d-.25))
			var stub=rng.randf_range(.1,.7)
			b.box(c+Vector3(0,stub*.5,0),Vector3(.32,stub,.32),Color("9a968e"))
			for k in 4:
				var o=Vector3((k%2-.5)*.18,0,(k/2-.5)*.18)
				b.box(c+o+Vector3(0,stub+.55,0),Vector3(.025,1.1,.025),rust,Basis(Vector3.RIGHT,rng.randf_range(-.08,.08)))

# Pool behind the house, kept inside the lot circle; returns local solids.
static func pool(b,w,d,wear:float,rng:RandomNumberGenerator)->Array:
	var hw=1.6
	var hd=minf((5.4-d)*.5,1.5)
	if hd<.7:return []
	var z=-(d+.45+hd)
	var stone=Color("d8d2c4")
	var old=b.tag
	b.tag=Vector2(1.,0.)
	b.box(Vector3(0,.07,z),Vector3(hw*2.+.5,.14,hd*2.+.5),stone)
	b.tag=Vector2(3.,0.)
	var water=Color("3f9cc4").lerp(Color("4d6a3a"),smoothstep(.35,.7,wear))
	b.box(Vector3(0,.145,z),Vector3(hw*2.-.1,.02,hd*2.-.1),water)
	b.tag=Vector2(0.,0.)
	if wear>.5:
		for k in 5:b.box(Vector3(rng.randf_range(-hw,hw)*.8,.16,z+rng.randf_range(-hd,hd)*.8),Vector3(.25,.01,.18),Color("7a5a30"))
	for x in [-.25,.25]:b.rod(Vector3(hw-.3+x,.15,z+hd+.1),Vector3(hw-.3+x,.9,z+hd+.1),.03,Color("c8ccd0"),4)
	b.tag=old
	return [Vector3(-hw*.5,z,hd+.2),Vector3(hw*.5,z,hd+.2)]

# The camera looks north and the sun stands in the north: behind a house a coop is out
# of sight, in front of its south wall it is in shadow. Prefer the east or west wall.
static func place_coop(b,p:Vector2,yaw:float,w:float,d:float,shed:float,rng:RandomNumberGenerator)->Array:
	var spots=[]
	for v in [Vector2(0,-1),Vector2(1,0),Vector2(-1,0)]:
		if shed*v.x>0.:continue
		var n=v.rotated(yaw)
		spots.append([absf(n.y)-.1*n.x,v])
	spots.sort_custom(func(m,o):return m[0]<o[0])
	var state=rng.state
	for spot in spots:
		var v:Vector2=spot[1]
		var from=b.verts.size()
		rng.state=state
		var solids=coop(b,d if v.x==0. else w,rng)
		if solids.is_empty():continue
		var turn=Basis(Vector3.UP,-PI*.5*v.x)
		b.place(from,Vector3.ZERO,turn,Vector3.ZERO)
		var out=[]
		var clear=true
		for s in solids:
			var q=turn*Vector3(s.x,0,s.y)
			out.append(Vector3(q.x,q.z,s.z))
			if absf(L.road_at(p+Vector2(q.x,q.z).rotated(yaw))[0])<4.7+s.z:clear=false
		if clear:return out
		b.cut(from)
	return []

# Plank coop with a wire run, behind a wall `d` from the middle; returns local solids.
static func coop(b,d,rng:RandomNumberGenerator)->Array:
	var zc=-(d+1.15)
	var room=6.3*6.3-(absf(zc)+.7)*(absf(zc)+.7)
	if room<1.:return []
	var side=1. if rng.randf()<.5 else -1.
	var x=side*minf(sqrt(room)-.9,1.6)
	var plank=Color("a68a68")*rng.randf_range(.85,1.05)
	# Kept off the moss pass (finish 7, like cracks) so it reads against the yard.
	var old=b.tag
	b.tag=Vector2(7.,0.)
	b.box(Vector3(x,.65,zc),Vector3(1.6,1.3,1.1),plank)
	for k in 4:b.box(Vector3(x-.6+k*.4,.65,zc+.56),Vector3(.05,1.3,.02),plank*.7)
	var sheet=Color(["8a8f8c","b0543a","4f6f8a"][rng.randi_range(0,2)])*rng.randf_range(.8,1.)
	b.box(Vector3(x,1.38,zc),Vector3(1.8,.06,1.4),sheet,Basis(Vector3.RIGHT,.15))
	b.box(Vector3(x+side*.35,.4,zc+.56),Vector3(.32,.38,.02),Color("2a2622"))
	b.box(Vector3(x+side*.35,.14,zc+.8),Vector3(.25,.04,.5),plank*.9,Basis(Vector3.RIGHT,-.3))
	# Wire run beside it, toward the middle of the yard, with a few birds left.
	var rx=x-side*1.3
	var mesh=Color("4c5356")
	for c in [Vector2(-.55,-.5),Vector2(.55,-.5),Vector2(-.55,.5),Vector2(.55,.5)]:
		b.box(Vector3(rx+c.x,.45,zc+c.y),Vector3(.06,.9,.06),Color("5d4a3a"))
	b.box(Vector3(rx,.45,zc+.5),Vector3(1.1,.8,.02),mesh)
	b.box(Vector3(rx-side*.55,.45,zc),Vector3(.02,.8,1.),mesh)
	b.box(Vector3(rx,.9,zc),Vector3(1.1,.02,1.),mesh)
	for k in rng.randi_range(1,3):
		var hen=Vector3(rx+rng.randf_range(-.35,.35),.14,zc+rng.randf_range(-.3,.3))
		var feather=Color("ece6d6") if rng.randf()<.6 else Color("9a5a2e")
		b.box(hen,Vector3(.26,.2,.16),feather)
		b.box(hen+Vector3(.13,.1,0),Vector3(.1,.12,.1),feather)
		b.box(hen+Vector3(.17,.17,0),Vector3(.05,.04,.04),Color("c0392b"))
	b.tag=old
	return [Vector3(x,zc,.85),Vector3(rx,zc,.7)]

# Returns the local x of the lean-to's centre.
static func lean_to(b,w,d,rng:RandomNumberGenerator)->float:
	var side=1. if rng.randf()<.5 else -1.
	var sheet=Color("8a8f8c")*rng.randf_range(.8,1.05)
	var depth=minf(d*1.4,2.6)
	var x=side*(w+.75)
	b.box(Vector3(x,1.05,-.1),Vector3(1.4,.05,depth),sheet,Basis(Vector3.BACK,side*.18))
	for z in [-1.,1.]:
		b.box(Vector3(side*(w+1.35),.5,z*(depth*.5-.1)-.1),Vector3(.07,1.,.07),Color("5d4a3a"))
	b.box(Vector3(side*(w+1.38),.45,-.1),Vector3(.04,.9,depth-.2),sheet*.85)
	for k in 3:
		b.box(Vector3(side*(w+.6),.2+k*.06,rng.randf_range(-.6,.6)),Vector3(.5,.18,.4),Color("2a2a28"))
	return side*(w+.75)
