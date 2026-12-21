extends RefCounted
# Street walls share the town's 13 m lattice. Only straight streets can
# support party walls. Radial streets retain detached, freely rotated lots.
const Decay=preload("res://world/decay.gd")
const L=preload("res://world/land.gd")
const Props=preload("res://world/props.gd")
const Batch=preload("res://world/batch.gd")
const WIDTH=6.48
const DEPTH=4.25
const GLASS=Color("394953")
const IVORY=Color("e7dfcd")
const INK=Color("383d40")
const PAINT=["c58561","e0ccaa","d7a895","a8b1a1","d1bc9c","c2c6bd","bdb1ac"]
const SIGNS={"FIRIN":"9b5526","KAFE":"385747","ECZANE":"ae3030","MARKET":"2f6077","OTO":"ae3d2c","LASTIK":"35557a","SERVIS":"41484d",
	"OKUL":"8a3a2c","SAGLIK":"2e6e9e","POLIS":"2d3f5c","BELEDIYE":"5a4632","ITFAIYE":"a8291f","AKARYAKIT":"2f6b3a"}
# Five rows of three bits per letter. Faces are part of the damage mesh.
const FONT={"A":[2,5,7,5,5],"C":[7,4,4,4,7],"E":[7,4,6,4,7],"F":[7,4,6,4,4],
	"I":[7,2,2,2,7],"K":[5,5,6,5,5],"L":[4,4,4,4,7],"M":[5,7,7,5,5],
	"N":[5,7,7,7,5],"O":[7,5,5,5,7],"R":[6,5,6,5,5],"S":[7,4,7,1,7],
	"T":[7,2,2,2,2],"V":[5,5,5,5,2],"Z":[7,1,2,4,7],"U":[5,5,5,5,7],"P":[6,5,6,4,4],
	"B":[6,5,6,5,6],"D":[6,5,5,5,6],"Y":[5,5,2,2,2],"G":[7,4,5,5,7],"H":[5,5,7,5,5]}

static func zone(town,i,j,yaw):
	if town.size!=3 or absf(sin(2.*(yaw-town.angle)))>.001:return ""
	var across=absf(sin(yaw-town.angle))<.5
	var row=j if across else i
	var along=i if across else j
	if abs(row)>7 or abs(along)>7:return ""
	# Keep the old centre and the workshops on opposite sides of a town.
	var industrial_side=-1 if town.style in ["timber","plain"] else 1
	if row*industrial_side>=5 and abs(along)<=5:return "workshops"
	if abs(row)==2 or (abs(row)==4 and abs(along)<=4):return "apartments"
	return ""

static func fits(p,yaw):
	var h=L.y(p)
	for x in [-WIDTH,0.,WIDTH]:
		for z in [-DEPTH,DEPTH]:
			var q=p+Vector2(x,z).rotated(yaw)
			if L.dist(q)<4. or absf(L.y(q)-h)>.61 or absf(L.road_at(q)[0])<5.9:return false
	return true

static func signboard(b,x,y,z,label):
	var scale=.092
	Props.panel(b,x,y,z,3.82,.81,Color(SIGNS[label]))
	for k in label.length():
		var glyph=FONT[label[k]]
		for j in 5:
			var run=-1
			for i in 4:
				var lit=i<3 and (glyph[j]&(4>>i))!=0
				if lit and run<0:run=i
				if not lit and run>=0:
					var sx=(k*4+(i+run)*.5-(label.length()*4-1)*.5)*scale
					Props.panel(b,x+sx,y+(2-j)*scale,z+.025,(i-run)*scale,scale*1.01,IVORY)
					run=-1

static func shop(b,x,z,label):
	var trim=Color(SIGNS[label])
	Props.panel(b,x,1.55,z+.04,5.96,2.63,INK)
	for j in 4:
		var px=x+(j-1.5)*1.43
		b.tag.x=3.
		Props.panel(b,px,1.46,z+.067,1.34,2.3,Color("65777a") if j!=1 else GLASS)
		b.tag.x=0.
		Props.panel(b,px,2.22,z+.08,1.34,.063,INK)
	signboard(b,x,3.04,z+.07,label)
	if label=="ECZANE":return
	var pitch=Basis(Vector3.RIGHT,.29)
	b.box(Vector3(x,2.47,z+.65),Vector3(5.92,.1,1.48),trim,pitch)
	for j in 9:
		var left=x-2.95+j*.66
		var a=Vector3(left,2.74,z-.04)
		var u=Vector3(.29,0,0)
		var v=Vector3(0,-.42,1.4)
		b.quad(a,a+u,a+u+v,a+v,IVORY)

static func entrance(b,x,z,trim):
	Props.panel(b,x,1.44,z+.046,1.92,2.86,INK)
	Props.panel(b,x,1.42,z+.062,1.64,2.62,trim)
	for side in [-1.,1.]:
		Props.panel(b,x+side*.39,1.78,z+.078,.66,1.51,GLASS)
		var sx=x+side*2.03
		Props.panel(b,sx,1.88,z+.04,1.34,1.61,IVORY)
		Props.panel(b,sx,1.88,z+.067,1.2,1.45,GLASS)
		for j in 4:Props.panel(b,sx+(j-1.5)*.25,1.88,z+.082,.045,1.43,INK)
	b.box(Vector3(x,2.99,z+.51),Vector3(2.46,.17,1.13),trim)
	b.box(Vector3(x,.15,z+.26),Vector3(2.25,.31,.62),Color("aaa296"))

static func apartment(b,rng,x,top_floors,wall,label):
	var z=DEPTH
	var top=3.55+top_floors*2.82
	var trim=wall*.6
	b.tag.x=5.
	b.box(Vector3(x,(3.5+top)*.5,0),Vector3(WIDTH,top-3.5,2*z),wall)
	b.tag.x=0.
	if rng.randf()<.22:entrance(b,x,z,trim)
	else:shop(b,x,z,label)
	var balcony_side=-1. if rng.randf()<.5 else 1.
	for side in [0,1]:
		var start=b.verts.size()
		var bx=x if side==0 else -x
		if side==1:entrance(b,bx,z,trim)
		for f in top_floors:
			var base=3.55+f*2.82
			var y=base+1.52
			Props.panel(b,bx,base+.065,z+.025,WIDTH,.13,trim)
			for j in 3:
				var px=bx+(j-1)*1.93
				Props.panel(b,px,y,z+.041,1.67,1.84,IVORY)
				b.tag.x=3.
				Props.panel(b,px,y,z+.06,1.49,1.67,GLASS if rng.randf()<.74 else Color("84918d"))
				b.tag.x=0.
				Props.panel(b,px+.15,y,z+.078,.067,1.67,IVORY)
				Props.panel(b,px,y+.43,z+.082,1.47,.062,IVORY)
			if side==0 or balcony_side>0.:
				var cx=bx+balcony_side*1.66
				b.box(Vector3(cx,base+.13,z+.52),Vector3(2.98,.22,1.19),IVORY)
				b.box(Vector3(cx,base+.64,z+1.08),Vector3(2.96,.83,.115),trim)
				b.box(Vector3(cx,base+1.13,z+1.08),Vector3(3.,.09,.14),INK)
				for s in [-1.,1.]:
					b.box(Vector3(cx+1.43*s,base+.64,z+.55),Vector3(.12,.85,1.03),trim)
				if rng.randf()<.27:
					b.box(Vector3(cx,base+.99,z+1.22),Vector3(1.24,.26,.23),Color("974f38"))
					for k in 4:
						Props.panel(b,cx+(k-1.5)*.27,base+1.22,z+1.36,.36,rng.randf_range(.33,.68),Color("556631"))
			if side==0 and rng.randf()<.55:
				var ax=bx-balcony_side*2.04
				b.box(Vector3(ax,base+.49,z+.23),Vector3(.91,.56,.42),IVORY)
				Props.panel(b,ax,base+.49,z+.46,.47,.41,Color("747778"))
		if side==1:b.place(start,Vector3.ZERO,Basis(Vector3.UP,PI),Vector3.ZERO)
	b.box(Vector3(x,top,0),Vector3(WIDTH,.26,2*z+.56),IVORY)
	if rng.randf()<.59:
		var roof=Color(["924835","9f5944","b36446"][rng.randi_range(0,2)])
		b.tag.x=2.
		for s in [-1.,1.]:
			b.box(Vector3(x,top+.89,s*2.22),Vector3(WIDTH,.14,4.79),roof,Basis(Vector3.RIGHT,.32*s))
		b.tag.x=0.
		for s in [-1.,1.]:
			var a=Vector3(x+s*WIDTH*.5,top,-z)
			b.tri(a,a+Vector3(0,0,2*z),a+Vector3(0,1.62,z),wall)
		b.box(Vector3(x+1.9,top+1.53,-1.58),Vector3(.66,1.59,.72),trim)
	else:
		b.box(Vector3(x,top+.13,0),Vector3(WIDTH-.25,.12,2*z),Color("827f79"))
		b.box(Vector3(x-.94,top+.92,-1.7),Vector3(2.73,1.76,3.12),wall)
		b.box(Vector3(x-.94,top+1.83,-1.7),Vector3(2.94,.15,3.35),trim)
		b.rod(Vector3(x+1.54,top+.24,1.7),Vector3(x+1.54,top+1.65,1.7),.77,Color("526067"),10)

		# Low parapet along the exposed side of each flat roof.
		b.box(Vector3(x,top+.35,z),Vector3(WIDTH,.45,.18),IVORY)
		b.box(Vector3(x,top+.35,-z),Vector3(WIDTH,.45,.18),IVORY)

static func workshop(b,x,wall,label):
	var z=DEPTH
	var trim=Color(SIGNS[label])
	b.box(Vector3(x,4.68,0),Vector3(WIDTH,2.42,z*2),wall)
	Props.panel(b,x,2.23,z+.03,5.74,4.4,INK)
	b.tag.x=6.
	Props.panel(b,x,2.2,z+.06,5.37,4.13,trim.lerp(IVORY,.31))
	b.tag.x=0.
	for j in 6:Props.panel(b,x+(j-2.5)*.81,3.21,z+.082,.72,.39,GLASS)
	b.box(Vector3(x,4.53,z+.39),Vector3(WIDTH,.19,1.26),trim)
	signboard(b,x,5.13,z+.07,label)
	for s in [-1.,1.]:
		var rot=Basis(Vector3.BACK,-s*.29)
		b.box(Vector3(x+s*1.62,6.25,0),Vector3(3.32,.17,2*z+.42),Color("707980"),rot)
		for j in 6:
			b.box(Vector3(x+s*1.62,6.34,(j-2.5)*1.54),Vector3(3.31,.086,.085),Color("9b9e98"),rot)
		b.tri(Vector3(x-3.23,5.88,s*z),Vector3(x+3.23,5.88,s*z),Vector3(x,6.75,s*z),wall)
	if label=="OTO":
		b.rod(Vector3(x,6.63,-1.65),Vector3(x,8.19,-1.65),.27,INK,7)
		b.rod(Vector3(x,8.19,-1.65),Vector3(x,8.39,-1.65),.49,INK,7,.12)
	else:b.box(Vector3(x,6.81,-.82),Vector3(.84,.28,4.35),Color("abc2bf"))
	var start=b.verts.size()
	Props.panel(b,-x,1.32,z+.055,1.38,2.64,trim)
	for j in 4:Props.panel(b,-x+(j-1.5)*1.41,4.33,z+.051,1.29,.84,GLASS)
	b.place(start,Vector3.ZERO,Basis(Vector3.UP,PI),Vector3.ZERO)

static func build(rng,p,yaw,chill,plan):
	var b=Batch.new()
	b.chill=chill
	var industrial=plan=="workshops"
	var labels=["OTO","LASTIK","SERVIS"] if industrial else ["KAFE","ECZANE","FIRIN","MARKET"]
	var offset=rng.randi_range(0,labels.size()-1)
	# Split ground-floor walls into panels for impact deformation.
	b.tag.x=1.
	for k in 12:
		b.box(Vector3((k-5.5)*WIDTH/6.,1.41,0),Vector3(WIDTH/6.,4.13,DEPTH*2),Color("b4aa9a"))
	b.tag.x=0.
	var floors=rng.randi_range(2,4)
	var tops=[]
	for j in 2:
		var x=(j-.5)*WIDTH
		var wall=Color(PAINT[rng.randi_range(0,PAINT.size()-1)])
		var label=labels[(offset+j)%labels.size()]
		tops.append(5.87 if industrial else 3.55+floors*2.82)
		if industrial:workshop(b,x,wall,label)
		else:
			apartment(b,rng,x,floors,wall,label)
			floors=clampi(floors+rng.randi_range(-1,1),2,4)
	Decay.dress(b,p,WIDTH,DEPTH,tops)
	Props.finish_surfaces(b)
	b.place(0,Vector3.ZERO,Basis(Vector3.UP,-yaw),L.xyz(p))
	return {"kind":"house","plan":plan,"width":WIDTH,"depth":DEPTH,"batch":b,"p":p,"solids":Props.footprint(p,yaw,WIDTH,DEPTH)}
