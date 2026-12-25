extends RefCounted
# The inside of a storey as one mesh, made when somebody comes to the door: floors, walls with
# their windows, stairs and furniture from world/plans.gd, in the building's own frame.
#
# UV2.y is the finish read by rooms.gdshader: 0 plain, 1 boards, 2 tiles, 3 glass,
# 5 stone; from 10 up the same on a wall, which gives way between the eye and the walker.
# UV2.x is how much light falls there from the windows.
const Batch=preload("res://world/batch.gd")
const Props=preload("res://world/props.gd")
const Plans=preload("res://world/plans.gd")
const Decor=preload("res://world/decor.gd")
const WOOD:=Color("8a6844")
const OAK:=Color("6d4e33")
const PINE:=Color("b08d5c")
const WHITE:=Color("dcd9cf")
const STEEL:=Color("8e9598")
const DARK:=Color("2b2e30")
const CLOTH:=["7d4f46","5d6f7d","7d7a52","8a7a62","54655a","84606f"]
const GOODS:=["b5483a","d0a13c","4f7a55","3f6a8c","d9d0b8","8a4a6a","c9723a","6f7f86"]

const FLOORS:={"garden":[5.,"6f6a5c"],"seeds":[5.,"8d8a82"],"mess":[2.,"a9a89c"],"berths":[5.,"73757a"],"guard":[5.,"6d7274"],"medward":[2.,"c3cdca"],"signal":[5.,"5c6468"],"chief":[1.,"7a5c42"],"workshop":[5.,"77766f"],"passage":[5.,"7e8284"],"arcade":[5.,"57485e"],"ghost":[5.,"4a464c"],"reptile":[2.,"a3a184"],"vet":[2.,"c3c9c4"],"diner":[2.,"b89a7a"],"clubhouse":[2.,"a8adab"],"kiosk":[1.,"94754d"],"lobby":[2.,"b9b0a0"],"lounge":[1.,"7d5a42"],"checkout":[2.,"b3a58c"],"restaurant":[1.,"86694a"],"bigkitchen":[2.,"b7b9b2"],"checkin":[2.,"b4b7b6"],"security":[2.,"a9adad"],"gate":[2.,"9fa6a9"],"ticket":[2.,"b3a893"],"post":[2.,"b0a78f"],"admission":[2.,"c0cbc9"],"ward2":[2.,"bcc9c8"],"surgery":[2.,"a9bdb8"],"xray":[2.,"b2bdbd"],"lab":[2.,"b9b9ae"],"gym":[1.,"b08a55"],"weightroom":[5.,"5d6366"],"openplan":[5.,"7f868a"],"meeting":[1.,"6d5642"],"servers":[2.,"a6adb0"],"strongroom":[5.,"77746a"],"courtroom":[1.,"7a5c40"],"auditorium":[5.,"4f3a3c"],"stagehall":[5.,"573a3a"],"projection":[5.,"6b6a66"],"foyer":[5.,"6e4346"],"dressing":[1.,"84664c"],"exhibit":[1.,"8f7350"],"hosebay":[5.,"7c7b74"],"living":[1.,"9a7850"],"salon":[1.,"86694a"],"bed":[1.,"94744e"],"bed2":[1.,"94744e"],"study":[1.,"7d5f40"],"kitchen":[2.,"b9b3a2"],"bath":[2.,"c3cdcd"],"wc":[2.,"c3cdcd"],
	"hall":[1.,"85684a"],"entry":[2.,"a59c8a"],"core":[5.,"a7a296"],"store":[5.,"8d8a82"],"office":[1.,"8c7354"],"archive":[5.,"8d8a82"],"class":[1.,"9b7f57"],"reading":[1.,"8a6a48"],
	"garage":[5.,"77766f"],"mill":[5.,"77766f"],"barn":[0.,"8a744f"],"depot":[5.,"83827b"],"market":[2.,"c2c0b6"],"cell":[5.,"7f7e78"],"command":[5.,"5f6663"],"quarters":[5.,"7b7a71"],"arsenal":[5.,"6b6e68"],"medbay":[2.,"b7c2c0"],"decon":[2.,"a9b3b0"],"plant":[5.,"66655f"],"tanks":[5.,"6b706f"]}
const WALLS:={"garden":"b9c4ae","seeds":"b4ad98","mess":"c4bda6","berths":"9aa4a8","guard":"8f9b98","medward":"cddbd7","signal":"8a979c","chief":"b59f80","workshop":"a19f95","passage":"a3acad","arcade":"6f6190","ghost":"524a58","reptile":"a3ab86","vet":"cfdbd6","diner":"d8b78c","clubhouse":"b4c0c4","kiosk":"c9ab72","lobby":"c8c2b2","lounge":"a88f72","checkout":"b9a486","restaurant":"bda27e","bigkitchen":"cfd2cb","checkin":"c3c9cb","security":"b5bcbe","gate":"bcc5c9","ticket":"c5b594","post":"c7b48a","admission":"c6d5d3","ward2":"c4d3d2","surgery":"b3ccc5","xray":"bccbcb","lab":"cfcdb9","gym":"c9b48a","weightroom":"9aa3a6","openplan":"b9bfc0","meeting":"b5a890","servers":"aab3b6","strongroom":"9d9a8a","courtroom":"b49a78","auditorium":"6b4a4c","stagehall":"7a4e4c","projection":"8c8a84","foyer":"a97a72","dressing":"c9a99a","exhibit":"c9bb9b","hosebay":"b3897a","living":"cbbd9f","salon":"bfae8f","bed":"b9c0ae","bed2":"c6b59b","study":"b3a78d","kitchen":"d3cbb4","bath":"b7c9c9","wc":"b7c9c9","hall":"c9bfa8","entry":"c9bfa8","core":"bdc4ae",
	"store":"a9a496","office":"c7c1ae","class":"cfc7a6","reading":"c4b893","garage":"9d9a91","mill":"98a09c","barn":"8c6f4c","depot":"a2a6a4","market":"d2d2ca","cell":"a4a79f","ward":"c9d6d6","exam":"cdd8d6","drugs":"cdd8d6","command":"7f8a80","quarters":"9aa08e","arsenal":"848a7c","medbay":"b9c8c4","decon":"aebdb8","plant":"85867e","tanks":"849291"}

# Which stretch of wall a piece belongs to: what stands between two rooms, or one side of a
# room that is a side of the house. A stretch is cut low as a whole (life/sight.gd); its number
# goes with every corner as the alpha of its colour, 255 for what is no wall.
static func stretch(w:Array)->Vector3i:
	if w[5]>=0:return Vector3i(mini(w[4],w[5]),maxi(w[4],w[5]),-1)
	return Vector3i(w[4],-1,(0 if w[1]>0. else 2) if absf(w[2]-w[0])>absf(w[3]-w[1]) else (1 if w[0]>0. else 3))

static func stretches(p:Dictionary)->Dictionary:
	var out={}
	for w in p.walls:
		var k=stretch(w)
		if not out.has(k):out[k]=mini(out.size(),254)
	return out

static func mark(b,from:int,number:int):
	for k in range(from,b.colors.size()):b.colors[k].a=number/255.

# The number of the stretch a door hangs in.
static func door_in(p:Dictionary,d:Dictionary,rows:Dictionary)->int:
	var at=Vector2(d.x,d.z)
	var by=[]
	for k in p.rooms.size():
		if p.rooms[k].r.grow(.3).has_point(at):by.append(k)
	for a in by:
		if d.out>=0 and rows.has(Vector3i(a,-1,0)):return rows[Vector3i(a,-1,0)]
		for c in by:if d.out<0 and rows.has(Vector3i(a,c,-1)):return rows[Vector3i(a,c,-1)]
	return 255

static func paint(kind:String)->Color:
	return Color(WALLS.get(kind,"c4bca6"))

static func head(s:Dictionary,f:int)->float:
	return minf(Plans.HEAD,(s.h0 if f==0 else s.fh)-.2) if s.use!="hall" else 3.2

static func build(s:Dictionary,p:Dictionary)->Batch:
	var b=Batch.new()
	var f=p.f
	var y=Plans.level(s,f)
	var high=head(s,f)
	var shines=panes(s,p)
	for k in p.rooms.size():ground(b,s,p,k,y,shines)
	var rows=stretches(p)
	for w in p.walls:
		var from=b.verts.size()
		wall(b,s,p,w,y,high)
		mark(b,from,rows[stretch(w)])
	for d in p.doors:
		var from=b.verts.size()
		frame(b,d,y,shines)
		lintel(b,s,p,d,y,high)
		mark(b,from,door_in(p,d,rows))
	for q in p.panes:
		var from=b.verts.size()
		glass(b,s,q,y)
		mark(b,from,rows.get(Vector3i(q.room,-1,q.side),255))
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(s.seed,f,3))
	for t in p.things:
		var from=b.verts.size()
		b.chill=light_at(t.p,t.room,shines)
		# The dice are thrown all the same, so the others look as before.
		thing(b,t.k,rng)
		# What lies on it has dice of its own.
		var own=RandomNumberGenerator.new()
		own.seed=hash(Vector3(t.p.x,t.p.y,s.seed%9973+f))
		Decor.top(b,t.k,Plans.SIZE[t.k],own)
		if t.has("gone"):
			b.cut(from)
			continue
		var turn=Basis(Vector3.UP,t.t*PI*.5)
		b.place(from,Vector3.ZERO,turn,Vector3(t.p.x,y,t.p.y))
	stairs(b,s,p,y)
	if s.kind!="eden":litter(b,p,y,rng,shines)
	adorn(b,s,p,y,shines,rows)
	Props.finish_surfaces(b)
	return b

# Where daylight comes in: [point, room, strength].
static func panes(s:Dictionary,p:Dictionary)->Array:
	if s.kind=="eden":return Plans.Eden.shines(p)
	var out=[]
	var hw=s.w*.5
	var hd=s.d*.5
	for q in p.panes:
		var u=q.u if q.side in [0,3] else -q.u
		out.append([[Vector2(u,hd),Vector2(hw,u),Vector2(u,-hd),Vector2(-hw,u)][q.side],q.room,sqrt(q.w*q.h)*(1. if q.k!="balcony" else 1.3)])
	for d in p.doors:
		if d.out<0:continue
		for k in p.rooms.size():
			if not p.rooms[k].r.grow(.3).has_point(Vector2(d.x,d.z)):continue
			var shop=p.rooms[k].k==p.rooms[k].k.to_upper() or p.rooms[k].k=="market"
			out.append([Vector2(d.x,d.z),k,2.6 if shop else .5])
	return out

static func light_at(q:Vector2,room:int,shines:Array)->float:
	var sum=0.
	for o in shines:
		if o[1]!=room:continue
		sum+=o[2]*.62/(1.+q.distance_squared_to(o[0])*.16)
	return minf(sum,1.)

static func ground(b,s:Dictionary,p:Dictionary,k:int,y:float,shines:Array):
	var q=p.rooms[k]
	var r:Rect2=q.r.grow(.07)
	var look=FLOORS.get(q.k,[2.,"b3ab99"])
	var col=Color(look[1])
	var f=Plans.flight(s)
	var hole=Rect2() if f.is_empty() or q.k!="core" or p.f==0 else Rect2(f.x,f.b,Plans.FLIGHT,f.a-f.b)
	var nx=ceili(r.size.x/1.1)
	var nz=ceili(r.size.y/1.1)
	if hole.size.x>0.:
		# Around the stairs coming up.
		for part in [Rect2(r.position,Vector2(r.size.x,hole.position.y-r.position.y)),Rect2(Vector2(r.position.x,hole.end.y),Vector2(r.size.x,r.end.y-hole.end.y)),
				Rect2(Vector2(r.position.x,hole.position.y),Vector2(hole.position.x-r.position.x,hole.size.y)),Rect2(Vector2(hole.end.x,hole.position.y),Vector2(r.end.x-hole.end.x,hole.size.y))]:
			if part.size.x>.1 and part.size.y>.1:tiles(b,part,maxi(1,ceili(part.size.x/1.1)),maxi(1,ceili(part.size.y/1.1)),y,col,look[0],k,shines)
		return
	tiles(b,r,nx,nz,y,col,look[0],k,shines)

static func tiles(b,r:Rect2,nx:int,nz:int,y:float,col:Color,finish:float,k:int,shines:Array):
	b.tag.x=finish
	var glow=PackedFloat32Array()
	for j in nz+1:
		for i in nx+1:glow.append(light_at(r.position+r.size*Vector2(float(i)/nx,float(j)/nz),k,shines))
	for j in nz:
		for i in nx:
			var a=r.position+r.size*Vector2(float(i)/nx,float(j)/nz)
			var c=r.position+r.size*Vector2(float(i+1)/nx,float(j+1)/nz)
			var from=b.uv2s.size()
			b.quad(Vector3(a.x,y,c.y),Vector3(c.x,y,c.y),Vector3(c.x,y,a.y),Vector3(a.x,y,a.y),col)
			var g=[glow[(j+1)*(nx+1)+i],glow[(j+1)*(nx+1)+i+1],glow[j*(nx+1)+i+1],glow[j*(nx+1)+i]]
			# Batch.quad emits a,c,b and a,d,c of its corners.
			for m in 6:b.uv2s[from+m]=Vector2(g[[0,2,1,0,3,2][m]],0.)
	b.tag.x=0.

static func wall(b,s:Dictionary,p:Dictionary,w:Array,y:float,high:float):
	var outer=w[5]<0
	var half=(Plans.OUTER if outer else Plans.INNER)*.5
	var along=absf(w[2]-w[0])>absf(w[3]-w[1])
	var a=Vector3(w[0],y,w[1])
	var c=Vector3(w[2],y,w[3])
	var out=Vector3(0,0,half) if along else Vector3(half,0,0)
	var up=Vector3.UP*high
	# The room on the lower side of the line and the one on the upper side.
	var ra:Rect2=p.rooms[w[4]].r
	var lower=ra.get_center().y<w[1] if along else ra.get_center().x<w[0]
	var inside=paint(p.rooms[w[4]].k)
	var beyond=s.wall if outer else paint(p.rooms[w[5]].k)
	var wet=[p.rooms[w[4]].k in ["bath","wc","kitchen"],not outer and p.rooms[w[5]].k in ["bath","wc","kitchen"]]
	b.chill=.16 if s.kind!="eden" else .52
	for k in 2:
		var side=(-1. if lower else 1.)*(1. if k==0 else -1.)
		b.tag.x=12. if wet[k] else 10.
		var u=a+out*side
		var v=c+out*side
		# Seen from its own side a face is to run to the right: the shader tells the two apart.
		if (v-u).dot(Vector3.UP.cross(out*side))<0.:
			u=c+out*side
			v=a+out*side
		b.quad(u,v,v+up,u+up,inside if k==0 else beyond)
	b.tag.x=10.
	# Ends and top, seen where a wall stops at a door or is cut away.
	for e in [a,c]:b.quad(e-out,e+out,e+out+up,e-out+up,Color("5a5449"))
	b.quad(a-out+up,c-out+up,c+out+up,a+out+up,Color("4b463d"))
	b.tag.x=0.

static func frame(b,d:Dictionary,y:float,shines:Array):
	var u=Vector3(1,0,0) if d.axis==0 else Vector3(0,0,1)
	var n=Vector3(0,0,1) if d.axis==0 else Vector3(1,0,0)
	var deep=(Plans.OUTER if d.out>=0 else Plans.INNER)+.05
	var at=Vector3(d.x,y,d.z)
	b.chill=.2
	b.tag.x=10.
	for x in [-1.,1.]:b.box(at+u*x*(d.w*.5+.02)+Vector3.UP*1.05,(u*.07+n*deep+Vector3.UP*2.1).abs(),WHITE*.86)
	b.box(at+Vector3.UP*2.12,(u*(d.w+.1)+n*deep+Vector3.UP*.08).abs(),WHITE*.86)
	if d.out<0:
		# The leaf stands open against the wall.
		var side=1. if (int(d.x*7.)+int(d.z*5.))%2==0 else -1.
		b.box(at+u*side*(d.w*.5-.03)+n*(d.w*.5)+Vector3.UP*1.,(u*.05+n*(d.w-.1)+Vector3.UP*2.).abs(),WHITE*.78)
	b.tag.x=0.
	b.box(at+Vector3.UP*.008,(u*d.w+n*deep+Vector3.UP*.016).abs(),OAK)

# The wall goes on over the door.
static func lintel(b,s:Dictionary,p:Dictionary,d:Dictionary,y:float,high:float):
	if high<2.3:return
	var u=Vector3(1,0,0) if d.axis==0 else Vector3(0,0,1)
	var n=Vector3(0,0,1) if d.axis==0 else Vector3(1,0,0)
	var deep=Plans.OUTER if d.out>=0 else Plans.INNER
	var at=Vector3(d.x,y,d.z)
	b.chill=.16 if s.kind!="eden" else .52
	b.tag.x=10.
	for side in [-1.,1.]:
		var look=s.wall if d.out>=0 else Color("c4bca6")
		var by=Vector2(d.x,d.z)+Vector2(n.x,n.z)*side*(deep*.5+.2)
		for q in p.rooms:if q.r.has_point(by):look=paint(q.k)
		var a=at+n*side*deep*.5-u*d.w*.5
		var c=a+u*d.w
		if (c-a).dot(Vector3.UP.cross(n*side))<0.:
			var t=a
			a=c
			c=t
		b.quad(a+Vector3.UP*2.16,c+Vector3.UP*2.16,c+Vector3.UP*high,a+Vector3.UP*high,look)
	var half=n*deep*.5
	var k=u*d.w*.5
	b.quad(at-k-half+Vector3.UP*high,at+k-half+Vector3.UP*high,at+k+half+Vector3.UP*high,at-k+half+Vector3.UP*high,Color("4b463d"))
	b.tag.x=0.

static func glass(b,s:Dictionary,q:Dictionary,y:float):
	var n=[Vector3.BACK,Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT][q.side]
	var r=[Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK][q.side]
	var half=(s.d if q.side%2==0 else s.w)*.5
	var h=q.h if q.k!="balcony" else 2.05
	var low=q.y if q.k!="balcony" else .06
	for face in [-1.,1.]:
		var at=n*(half-Plans.OUTER*.5+face*(Plans.OUTER*.5+.012))+r*q.u+Vector3.UP*(y+low+h*.5)
		b.chill=1.
		b.tag.x=10.
		Props.card(b,at,n*face,q.w+.14,h+.14,WHITE*.92)
		b.tag.x=13.
		for k in (2 if q.w>.8 else 1):
			var pw=q.w/(2. if q.w>.8 else 1.)-.05
			Props.card(b,at+n*face*.012+r*((k-.5)*(pw+.05) if q.w>.8 else 0.),n*face,pw,h,Color("aebdc2"))
	b.tag.x=10.
	b.chill=.8
	if q.k!="balcony":b.box(n*(half-Plans.OUTER-.09)+r*q.u+Vector3.UP*(y+low-.05),(r*(q.w+.2)+n*.18+Vector3.UP*.05).abs(),WHITE)
	b.tag.x=0.

static func stairs(b,s:Dictionary,p:Dictionary,y:float):
	var f=Plans.flight(s)
	if f.is_empty():return
	b.chill=.32
	var steps=16
	var x=f.x+Plans.FLIGHT*.5
	var open=f.x+(Plans.FLIGHT if f.side<0. else 0.)
	# Up from here, and the ones coming up from below.
	for way in 2:
		if way==0 and p.f>=s.floors-1 or way==1 and p.f==0:continue
		var low=y if way==0 else Plans.level(s,p.f-1)
		var rise=(Plans.level(s,p.f+1) if way==0 else y)-low
		for k in steps:
			var z=lerpf(f.a,f.b,(k+.5)/steps)
			var h=rise*(k+1)/steps
			b.box(Vector3(x,low+h-.09,z),Vector3(Plans.FLIGHT,.18,(f.a-f.b)/steps+.02),Color("9c968a")*(1. if k%2 else .94))
		if way==0:
			for k in 9:
				var t=(k+.5)/9.
				b.box(Vector3(open,low+rise*t+.5,lerpf(f.a,f.b,t)),Vector3(.04,.95,.04),DARK)
			b.quad(Vector3(open-.03,low+.95,f.a),Vector3(open+.03,low+.95,f.a),Vector3(open+.03,low+rise+.95,f.b),Vector3(open-.03,low+rise+.95,f.b),OAK)
	if p.f>0:
		for k in 8:b.box(Vector3(open,y+.48,lerpf(f.a,f.b,k/7.)),Vector3(.04,.95,.04),DARK)
		b.box(Vector3(open,y+.96,(f.a+f.b)*.5),Vector3(.07,.06,f.a-f.b),OAK)
	if p.f==s.floors-1:b.box(Vector3(x,y+.6,f.a),Vector3(Plans.FLIGHT,1.,.05),DARK)

# Rugs, and what hangs on the walls where nothing tall stands before it.
static func adorn(b,s:Dictionary,p:Dictionary,y:float,shines:Array,rows:Dictionary):
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector3i(s.seed,p.f,4242))
	for k in p.rooms.size():
		var q=p.rooms[k]
		var r:Rect2=q.r
		if rng.randf()<Decor.RUGS.get(q.k,0.):
			b.chill=light_at(r.get_center(),k,shines)
			Decor.rug(b,r,y,rng)
		if not Decor.HUNG.has(q.k):continue
		var list=Decor.HUNG[q.k]
		var tall=[]
		for t in p.things:if t.room==k and Plans.SIZE[t.k].z>1.3:tall.append(t.r.grow(.2))
		var n=clampi(int(r.get_area()/5.)+1,1,5)
		for i in n*3:
			if n<=0:break
			var w=p.walls[rng.randi_range(0,p.walls.size()-1)]
			if w[4]!=k and w[5]!=k:continue
			var along=absf(w[2]-w[0])>absf(w[3]-w[1])
			var size=absf(w[2]-w[0]) if along else absf(w[3]-w[1])
			if size<1.3:continue
			var u=rng.randf_range(.6,size-.6)
			var at=Vector2(minf(w[0],w[2])+u,w[1]) if along else Vector2(w[0],minf(w[1],w[3])+u)
			var half=(Plans.OUTER if w[5]<0 else Plans.INNER)*.5
			var n2=Vector2(0.,signf(r.get_center().y-at.y)) if along else Vector2(signf(r.get_center().x-at.x),0.)
			var on=at+n2*(half+.004)
			if not r.grow(.02).has_point(on+n2*.1) or tall.any(func(o):return o.has_point(on+n2*.15)):continue
			if p.panes.any(func(o):return o.room==k and pane_at(s,o).distance_to(on)<o.w*.5+.75):continue
			tall.append(Rect2(on-Vector2.ONE*.6,Vector2.ONE*1.2))
			b.chill=light_at(on+n2*.2,k,shines)
			# It goes with the wall when that is cut away.
			b.tag.x=10.
			var from=b.verts.size()
			Decor.hang(b,list[rng.randi_range(0,list.size()-1)],Vector3(on.x,y,on.y),Vector3(n2.x,0.,n2.y),rng)
			mark(b,from,rows[stretch(w)])
			b.tag.x=0.
			n-=1

static func pane_at(s:Dictionary,q:Dictionary)->Vector2:
	var u=q.u if q.side in [0,3] else -q.u
	return [Vector2(u,s.d*.5),Vector2(s.w*.5,u),Vector2(u,-s.d*.5),Vector2(-s.w*.5,u)][q.side]

# Paper, broken glass and dust nobody swept.
static func litter(b,p:Dictionary,y:float,rng:RandomNumberGenerator,shines:Array):
	for k in p.rooms.size():
		var r:Rect2=p.rooms[k].r.grow(-.3)
		if r.size.x<.4 or r.size.y<.4:continue
		for j in clampi(int(r.get_area()*.35),1,14):
			var q=r.position+r.size*Vector2(rng.randf(),rng.randf())
			b.chill=light_at(q,k,shines)
			var u=Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(.06,.17)
			var v=u.orthogonal()*rng.randf_range(.5,1.)
			var c=Color(["cfc9b8","b9ad93","8f8674","6f7a78","a08a68"][rng.randi_range(0,4)])
			var h=y+.011+.002*(j%3)
			b.quad(Vector3(q.x-u.x-v.x,h,q.y-u.y-v.y),Vector3(q.x+u.x-v.x,h,q.y+u.y-v.y),Vector3(q.x+u.x+v.x,h,q.y+u.y+v.y),Vector3(q.x-u.x+v.x,h,q.y-u.y+v.y),c)

# --- Furniture --------------------------------------------------------------------------

# Each in its own frame: x along the wall, its back at -z, on the floor.
static func thing(b,name:String,rng:RandomNumberGenerator):
	var s:Vector3=Plans.SIZE[name]
	var w=s.x
	var d=s.y
	var h=s.z
	var back=-d*.5
	var cloth=Color(CLOTH[rng.randi_range(0,CLOTH.size()-1)])
	var wood=[WOOD,OAK,PINE][rng.randi_range(0,2)]*rng.randf_range(.85,1.08)
	var box=func(x:float,y:float,z:float,sx:float,sy:float,sz:float,col:Color):b.box(Vector3(x,y,z),Vector3(sx,sy,sz),col)
	match name:
		"growbed":
			# Earth in a long trough, and the lamp that has to be its sun.
			box.call(0.,.32,0.,w,.64,d,Color("6f7a7c"))
			box.call(0.,.645,0.,w-.1,.02,d-.1,Color("4a3727"))
			var kind_=rng.randi_range(0,3)
			for i in 9:
				for j in 3:
					if rng.randf()<.16:continue
					var x=-w*.5+.24+i*(w-.48)/8.
					var z=(j-1)*.32
					var tall=[.2,.44,.3,.14][kind_]*rng.randf_range(.7,1.15)
					var green=[Color("6fa04a"),Color("4f8a42"),Color("86ab4f"),Color("5d9a5c")][kind_]*rng.randf_range(.85,1.1)
					# Three leaves that rise and bend, a face each.
					for k in 3:
						var way=Vector3.RIGHT.rotated(Vector3.UP,k*2.09+i+j)*(.15-.02*k)
						var wide=way.cross(Vector3.UP)*.62
						var foot=Vector3(x,.65,z)
						var tip=foot+way+Vector3.UP*tall*(.7+.15*k)
						b.quad(foot-wide*.55,foot+wide*.55,tip+wide,tip-wide,green*(.85+.12*k))
					if kind_==1 and rng.randf()<.35:box.call(x+.07,.65+tall*.6,z+.05,.06,.06,.06,Color("b8432f"))
			for x in [-1.,1.]:b.rod(Vector3(x*(w*.5-.05),.6,0.),Vector3(x*(w*.5-.05),h,0.),.022,STEEL,5)
			box.call(0.,h,0.,w,.06,.22,STEEL*.9)
			var was=b.chill
			b.chill=1.4
			box.call(0.,h-.045,0.,w-.2,.03,.16,Color("f3e6ff"))
			b.chill=was
		"transmitter":
			box.call(0.,.38,.1,w,.76,d-.2,Color("55616a"))
			box.call(0.,.79,.12,w,.06,d-.16,Color("3c464d"))
			box.call(0.,1.42,back+.17,w,1.26,.34,Color("4a565e"))
			for k in 3:
				var x=-w*.33+k*w*.33
				box.call(x,1.72,back+.35,.5,.34,.02,Color("1c2326"))
				b.rod(Vector3(x,1.26,back+.34),Vector3(x,1.26,back+.39),.1,Color("c8c4b4"),12)
			var was=b.chill
			b.chill=1.5
			for k in 9:box.call(-w*.44+k*w*.11,1.04,back+.35,.045,.045,.02,[Color("e8b04a"),Color("7ed0a0"),Color("d8553e")][k%3])
			box.call(w*.33,1.72,back+.362,.42,.03,.01,Color("7ed0a0"))
			b.chill=was
			# The microphone, on a neck of steel.
			b.rod(Vector3(-.2,.82,.14),Vector3(-.2,1.08,.2),.014,STEEL,5)
			b.rod(Vector3(-.2,1.06,.2),Vector3(-.2,1.18,.24),.036,DARK,8)
			for k in 8:box.call(.12+k*.09,.835,.16,.05,.03,.05,WHITE*.8)
		"longtable":
			box.call(0.,h-.03,0.,w,.06,.72,STEEL*1.05)
			for x in [-1.,1.]:
				box.call(x*(w*.5-.3),h*.5,0.,.07,h,.5,STEEL*.7)
				box.call(0.,.44,x*.63,w-.1,.05,.32,STEEL*.86)
				for e in [-1.,1.]:box.call(e*(w*.5-.35),.22,x*.63,.06,.44,.24,STEEL*.65)
			for k in 6:
				if rng.randf()<.5:b.rod(Vector3(-w*.4+(k/2)*w*.38,h,(-.2 if k%2 else .2)),Vector3(-w*.4+(k/2)*w*.38,h+.03,(-.2 if k%2 else .2)),.1,WHITE,8,.13)
		"sofa","armchair":
			box.call(0.,.24,0.,w,.3,d,cloth*.8)
			box.call(0.,.62,back+.13,w,.5,.24,cloth)
			for x in [-1.,1.]:box.call(x*(w*.5-.1),.42,.02,.19,.42,d-.04,cloth*.92)
			var n=2 if name=="sofa" else 1
			for k in n:box.call((k-(n-1)*.5)*(w-.42)/n,.44,.1,(w-.46)/n,.14,d-.32,cloth*1.14)
			if name=="sofa" and rng.randf()<.6:b.box(Vector3(-w*.28,.6,-.04),Vector3(.4,.34,.13),Color("c9b27c"),Basis(Vector3.RIGHT,-.4))
		"tv":
			box.call(0.,.24,0.,w,.46,d,wood)
			box.call(0.,.5,0.,w+.04,.04,d+.02,wood*.8)
			box.call(0.,.9,-.06,1.02,.62,.07,DARK)
			box.call(0.,.9,-.02,.94,.54,.01,Color("16191b"))
			for x in [-.35,.35]:box.call(x,.25,d*.5+.005,.6,.34,.01,wood*1.15)
		"books","shelf","drugs","archive":
			var metal=name=="shelf"
			var col=STEEL*.8 if metal else (WHITE*.95 if name=="drugs" else wood)
			for x in [-1.,1.]:box.call(x*(w*.5-.02),h*.5,0.,.04,h,d,col*.9)
			box.call(0.,h*.5,back+.01,w,h,.02,col*.7)
			for k in 5:
				var y=.08+k*(h-.12)/4.
				box.call(0.,y,0.,w,.035,d,col)
				if k==4:break
				var x=-w*.5+.06
				while x<w*.5-.12:
					var bw=rng.randf_range(.04,.07) if name=="books" else rng.randf_range(.1,.26)
					var bh=rng.randf_range(.22,.36) if name=="books" else rng.randf_range(.12,.34)
					if rng.randf()<(.72 if name=="books" else .45):
						var c=Color(GOODS[rng.randi_range(0,7)]) if name!="drugs" else Color(["e8e6de","b9d0d6","d98f7d","cfe0c8"][rng.randi_range(0,3)])
						box.call(x+bw*.5,y+.02+bh*.5,-.02,bw*.92,bh,d*.7,c*.82)
					x+=bw+.01
		"sideboard","dresser","cabinet","night","shoes","locker","pantry","wardrobe":
			var metal=name in ["cabinet","locker"]
			var col=STEEL if metal else (WHITE*.9 if name=="pantry" else wood)
			box.call(0.,h*.5+.03,0.,w,h-.06,d,col)
			box.call(0.,h+.01,0.,w+.04,.04,d+.03,col*.78)
			var tall=h>1.5
			var cols=maxi(1,roundi(w/(.5 if tall else .55)))
			var rows=1 if tall else maxi(1,roundi(h/.3))
			for i in cols:
				for j in rows:
					var pw=w/cols-.05
					var ph=(h-.14)/rows-.04
					var cx=((i+.5)/cols-.5)*w
					var cy=.1+(j+.5)*(h-.14)/rows
					# One stands open, as it was left.
					if tall and i==0 and rng.randf()<.3:
						box.call(cx,cy,d*.5+.004,pw,ph,.008,DARK)
						box.call(cx-pw*.5,cy,d*.5+pw*.4,.03,ph,pw*.8,col*1.1)
						continue
					box.call(cx,cy,d*.5+.006,pw,ph,.012,col*1.12)
					box.call(cx+(pw*.36 if tall else 0.),cy,d*.5+.02,.03 if tall else .12,.12 if tall else .025,.02,DARK)
		"bed","cot":
			box.call(0.,.2,0.,w,.22,d,wood)
			box.call(0.,.55,back+.04,w,.8,.07,wood*.9)
			box.call(0.,.39,.04,w-.06,.2,d-.12,WHITE*.95)
			box.call(0.,.45,.28,w-.02,.14,d*.68,cloth*1.05)
			for k in (2 if name=="bed" else 1):box.call((k-.5)*.74 if name=="bed" else 0.,.54,back+.34,.62,.13,.36,WHITE)
		"counter":
			box.call(0.,.44,0.,w,.86,d,WHITE*.88)
			box.call(0.,.89,0.,w+.02,.05,d+.04,Color("6d6a63"))
			for k in 3:box.call((k-1)*w/3.,.46,d*.5+.006,w/3.-.05,.7,.012,WHITE)
			box.call(w*.2,.915,0.,.5,.012,.36,STEEL)
			box.call(w*.2,1.05,back+.08,.03,.26,.03,STEEL)
			box.call(0.,1.72,back+.16,w,.6,.31,WHITE*.92)
			for k in 3:box.call((k-1)*w/3.,1.72,back+.325,w/3.-.05,.54,.012,WHITE*1.02)
			box.call(-w*.3,.99,.05,.22,.16,.22,Color("a8412f"))
		"stove":
			box.call(0.,h*.5,0.,w,h,d,WHITE*.96)
			box.call(0.,.45,d*.5+.006,w-.1,.5,.012,DARK)
			for x in [-.14,.14]:
				for z in [-.13,.13]:box.call(x,h+.01,z,.17,.02,.17,DARK)
		"fridge","cooler":
			var glassy=name=="cooler"
			box.call(0.,h*.5,0.,w,h,d,WHITE if not glassy else Color("3f5d73"))
			if glassy:
				for k in 2:
					box.call((k-.5)*w*.5,h*.48,d*.5+.006,w*.5-.07,h*.82,.012,Color("20282c"))
					for j in 4:
						if rng.randf()<.5:box.call((k-.5)*w*.5+rng.randf_range(-.1,.1),.36+j*.42,d*.5+.016,.2,.16,.01,Color(GOODS[rng.randi_range(0,7)])*.7)
			else:
				box.call(0.,h*.72,d*.5+.004,w,.02,.01,DARK)
				box.call(w*.38,h*.52,d*.5+.03,.03,.42,.03,STEEL)
		"table","desk","chair3":
			if name=="chair3":
				for k in 3:
					box.call((k-1)*.56,.44,.02,.5,.06,.46,cloth)
					box.call((k-1)*.56,.7,back+.06,.5,.42,.05,cloth*.9)
				box.call(0.,.36,0.,w,.05,.08,DARK)
				for x in [-.7,.7]:box.call(x,.18,0.,.05,.36,.4,DARK)
			else:
				box.call(0.,h-.03,0.,w,.06,d,wood)
				for x in [-1.,1.]:
					for z in [-1.,1.]:box.call(x*(w*.5-.05),h*.5-.03,z*(d*.5-.05),.06,h-.06,.06,wood*.75)
				if name=="desk":
					box.call(-w*.3,.4,0.,.38,.6,d-.06,wood*.9)
					box.call(w*.08,h+.14,-.12,.42,.3,.04,DARK)
					box.call(w*.3,h+.01,.05,.22,.02,.3,WHITE)
					# The chair pushed back.
					box.call(.12,.45,d*.5+.28,.42,.06,.42,cloth)
					box.call(.12,.72,d*.5+.47,.42,.46,.05,cloth*.9)
					box.call(.12,.22,d*.5+.28,.06,.42,.06,DARK)
				else:
					for k in 2:
						var side=1. if k==0 else -1.
						box.call(side*(w*.5+.13),.44,0.,.36,.05,.38,wood*.85)
						box.call(side*(w*.5+.3),.7,0.,.04,.5,.38,wood*.85)
						for z in [-.15,.15]:box.call(side*(w*.5+.13),.21,z,.3,.42,.04,wood*.7)
					box.call(.1,h+.05,.1,.2,.1,.2,Color("b9a878"))
		"wc":
			box.call(0.,.2,.06,.36,.4,.48,WHITE)
			box.call(0.,.42,.08,.4,.05,.5,WHITE*.94)
			box.call(0.,.62,back+.1,.42,.42,.18,WHITE)
		"basin":
			box.call(0.,.4,-.06,.16,.8,.16,WHITE*.94)
			box.call(0.,.84,0.,w,.14,d,WHITE)
			box.call(0.,.905,.02,w-.14,.02,d-.14,Color("aebfc2"))
			box.call(0.,1.55,back+.09,.58,.66,.16,WHITE*.92)
			box.call(0.,1.55,back+.175,.5,.56,.01,Color("8fa3a8"))
		"tub":
			box.call(0.,h*.5,0.,w,h,d,WHITE)
			box.call(0.,h+.004,0.,w-.18,.01,d-.18,Color("9fb0b3"))
		"shower":
			box.call(0.,.06,0.,w,.12,d,WHITE)
			box.call(0.,1.1,back+.05,.05,1.9,.05,STEEL)
			box.call(0.,2.,back+.16,.18,.04,.2,STEEL)
			box.call(-w*.5+.01,1.05,0.,.015,1.8,d,Color("a9bcc0"))
		"washer":
			box.call(0.,h*.5,0.,w,h,d,WHITE)
			b.rod(Vector3(0,.42,d*.5),Vector3(0,.42,d*.5+.03),.2,DARK,10)
			box.call(0.,h-.08,d*.5+.006,w-.06,.1,.012,WHITE*.8)
		"coats":
			box.call(0.,1.66,back+.03,w,.14,.05,wood)
			for k in 4:
				if rng.randf()<.55:box.call((k-1.5)*w*.25,1.2,back+.12,.17,.82,.13,Color(CLOTH[(k*5+rng.randi_range(0,5))%6])*.9)
				else:box.call((k-1.5)*w*.25,1.6,back+.09,.03,.05,.09,STEEL)
		"crates":
			box.call(-.08,.26,0.,.74,.52,d*.85,Color("a98254"))
			b.box(Vector3(.06,.75,-.04),Vector3(.62,.44,.55),Color("b58f60"),Basis(Vector3.UP,.3))
			box.call(-.08,.525,0.,.1,.012,d*.86,Color("d6c79a"))
		"till":
			box.call(0.,.48,0.,w,.96,d,wood)
			box.call(0.,.99,0.,w+.08,.06,d+.06,wood*.7)
			box.call(w*.24,1.14,0.,.36,.26,.34,DARK)
			b.box(Vector3(w*.24,1.33,.02),Vector3(.3,.18,.04),Color("4d6a5c"),Basis(Vector3.RIGHT,-.4))
			for k in 3:box.call((k-1)*w/3.,.5,d*.5+.006,w/3.-.06,.74,.012,wood*1.12)
		"rack":
			box.call(0.,.08,0.,w,.16,d,STEEL*.7)
			box.call(0.,h*.5,0.,w,h,.04,STEEL*.85)
			for k in 4:
				var y=.18+k*.42
				for z in [-1.,1.]:
					box.call(0.,y,z*d*.27,w,.03,d*.44,STEEL)
					var x=-w*.5+.05
					while x<w*.5-.16:
						var bw=rng.randf_range(.1,.22)
						if rng.randf()<.38:
							var bh=rng.randf_range(.14,.3)
							box.call(x+bw*.5,y+.015+bh*.5,z*d*.27,bw*.9,bh,d*.32,Color(GOODS[rng.randi_range(0,7)])*.85)
						x+=bw+.02
		"bench":
			box.call(0.,h-.05,0.,w,.1,d,WOOD)
			for x in [-1.,1.]:box.call(x*(w*.5-.1),h*.5-.05,0.,.1,h-.1,d-.1,OAK)
			box.call(-w*.28,h+.1,-.05,.2,.2,.26,Color("4a5a66"))
			box.call(w*.2,h+.05,.05,.42,.1,.2,Color("a8412f"))
			box.call(0.,1.5,back+.02,w,.7,.03,WOOD*.8)
			for k in 6:box.call((k-2.5)*w*.15,1.5+(k%2)*.12,back+.05,.05,.34-.05*(k%3),.02,STEEL)
		"tyres":
			for k in 4:b.rod(Vector3(0,.02+k*.23,0),Vector3(0,.23+k*.23,0),.35,Color("26282a")*(1.+.12*(k%2)),10)
		"drum":b.rod(Vector3.ZERO,Vector3(0,h,0),.29,Color(["35557a","8a4a32","55624a"][rng.randi_range(0,2)]),10)
		"machine":
			box.call(0.,.45,0.,w,.9,d,Color("55685f"))
			box.call(-w*.25,1.15,-.1,.6,.5,.6,Color("64786e"))
			box.call(w*.25,1.02,.05,.7,.16,.5,STEEL)
			b.rod(Vector3(w*.25,1.05,.3),Vector3(w*.25,1.05,.42),.24,STEEL,9)
		"hay":
			box.call(0.,.3,0.,w,.6,d,Color("b89a52"))
			box.call(-.18,.82,0.,w*.7,.46,d*.9,Color("c5a75c"))
			for x in [-.4,.4]:box.call(x,.3,0.,.04,.62,d+.02,Color("7d6535"))
		"trough":
			box.call(0.,.3,0.,w,.5,d,OAK)
			box.call(0.,.555,0.,w-.14,.01,d-.14,Color("4b4334"))
		"board":
			# Goes with the wall it hangs on.
			b.tag.x=10.
			box.call(0.,1.5,0.,w,1.1,.05,Color("2f4a3c"))
			box.call(0.,.93,.05,w,.05,.1,wood)
			for k in 4:box.call(-.7+k*.4,1.6-.12*(k%2),.03,.26,.03,.01,WHITE)
			b.tag.x=0.
		"pew":
			box.call(0.,.72,-.3,w,.05,.45,PINE)
			for x in [-1.,1.]:box.call(x*(w*.5-.08),.36,-.3,.05,.7,.4,DARK)
			box.call(0.,.43,.32,w,.05,.34,PINE*.92)
			box.call(0.,.68,.5,w,.3,.04,PINE*.92)
			for x in [-1.,1.]:box.call(x*(w*.5-.08),.21,.34,.05,.42,.3,DARK)
		"oven":
			box.call(0.,h*.5,0.,w,h,d,Color("8a5140"))
			box.call(0.,1.05,d*.5+.01,.9,.5,.02,DARK)
			box.call(0.,.74,d*.5+.1,1.1,.06,.24,STEEL)
		"barber":
			box.call(0.,.48,.12,.56,.14,.56,Color("7a2f2b"))
			box.call(0.,.88,.36,.54,.7,.12,Color("7a2f2b"))
			box.call(0.,.2,.12,.14,.4,.14,STEEL)
			box.call(0.,1.5,back+.02,.7,.9,.03,Color("8fa3a8"))
			box.call(0.,.9,back+.14,.74,.06,.26,WHITE)
		"radiator":
			for k in 9:box.call((k-4)*w/9.,.36,0.,.08,.52,.11,WHITE*.93)
		"bunk":
			# Two beds of steel tube, one above the other.
			for x in [-1.,1.]:for z in [-1.,1.]:box.call(x*(w*.5-.03),h*.5,z*(d*.5-.04),.05,h,.05,Color("5c6343"))
			for y in [.42,1.28]:
				box.call(0.,y,0.,w-.04,.06,d-.04,Color("5c6343")*.9)
				box.call(0.,y+.1,0.,w-.1,.14,d-.12,Color("cfcab8"))
				if rng.randf()<.75:b.box(Vector3(rng.randf_range(-.06,.06),y+.19,.3),Vector3(w-.06,.08,d*.6),Color("6b7152")*rng.randf_range(.85,1.05),Basis(Vector3.UP,rng.randf_range(-.12,.12)))
				box.call(0.,y+.21,back+.28,.56,.1,.32,WHITE*.92)
		"console":
			# A desk of switches with three dead screens over it.
			box.call(0.,.38,0.,w,.76,d,Color("59625c"))
			b.box(Vector3(0,.82,.08),Vector3(w,.06,d*.72),Color("77827a"),Basis(Vector3.RIGHT,.18))
			box.call(0.,1.15,back+.16,w,.72,.3,Color("4c5550"))
			for k in 3:
				box.call((k-1)*w*.32,1.2,back+.32,.46,.36,.02,Color("14201b"))
				if rng.randf()<.4:b.box(Vector3((k-1)*w*.32+.08,1.22,back+.335),Vector3(.02,.4,.01),Color("8fa09a"),Basis(Vector3.BACK,rng.randf_range(-.9,.9)))
			for k in 14:box.call(-w*.45+k*w*.069,.87-.012*(k%3),.02+.13*(k%3),.045,.04,.045,Color(["b8483c","c9a03c","d8d4c4","4f7a55"][rng.randi_range(0,3)]))
			box.call(w*.3,.9,.2,.09,.06,.26,DARK)
			box.call(-.1,.44,d*.5+.36,.44,.06,.44,DARK)
			box.call(-.1,.72,d*.5+.56,.44,.5,.05,DARK)
		"maptable":
			for x in [-1.,1.]:for z in [-1.,1.]:box.call(x*(w*.5-.09),h*.5-.05,z*(d*.5-.09),.09,h-.1,.09,Color("4c5550"))
			box.call(0.,h-.05,0.,w,.1,d,Color("4c5550"))
			box.call(0.,h+.005,0.,w-.12,.012,d-.12,Color("b9b48f"))
			for k in 7:b.box(Vector3(rng.randf_range(-.7,.7),h+.014,rng.randf_range(-.4,.4)),Vector3(rng.randf_range(.2,.55),.006,.02),Color(["6f8a6a","7d5a42","5b7f95"][k%3]),Basis(Vector3.UP,rng.randf()*3.))
			for k in 4:box.call(rng.randf_range(-.7,.7),h+.04,rng.randf_range(-.4,.4),.05,.07,.05,Color("a92d28") if k%2 else Color("2f4a6b"))
		"genset":
			box.call(0.,.14,0.,w,.28,d,DARK)
			box.call(-w*.16,.74,0.,w*.6,.9,d*.72,Color("6d7a4c"))
			for k in 6:box.call(-w*.4+k*.2,.78,d*.36+.004,.05,.56,.01,DARK)
			b.rod(Vector3(w*.2,.68,0),Vector3(w*.46,.68,0),.34,Color("55604a"),10)
			box.call(w*.3,1.16,0.,.4,.34,.3,STEEL)
			b.rod(Vector3(-w*.3,1.1,-.1),Vector3(-w*.3,2.35,-.1),.08,Color("7d4a34"),7)
			box.call(w*.3,1.2,.155,.26,.2,.01,Color("d8d4c4"))
		"cistern":
			b.rod(Vector3(0,.12,0),Vector3(0,h-.2,0),.58,Color("7f959b"),12)
			b.rod(Vector3(0,h-.2,0),Vector3(0,h,0),.56,Color("8ca3a9"),12,.2)
			for y in [.5,1.3]:b.rod(Vector3(0,y,0),Vector3(0,y+.05,0),.6,STEEL*.7,12)
			b.rod(Vector3(.3,.4,.5),Vector3(.3,.4,.72),.05,Color("a8412f"),6)
			box.call(-.2,1.75,.57,.2,.3,.02,WHITE)
		"gunrack":
			box.call(0.,h*.5,back+.03,w,h,.05,Color("565d44"))
			for x in [-1.,1.]:box.call(x*(w*.5-.03),h*.5,0.,.06,h,d,Color("4a5139"))
			for y in [.12,1.02]:box.call(0.,y,.02,w,.07,d*.7,Color("4a5139"))
			for k in 7:
				# Most of them were taken along.
				if rng.randf()<.68:continue
				var x=-w*.43+k*w*.143
				b.rod(Vector3(x,.16,.1),Vector3(x,.62,.04),.04,Color("5b4128"),4,.03)
				b.rod(Vector3(x,.6,.04),Vector3(x,1.4,-.06),.022,DARK,5,.014)
		"ammo":
			for k in 3:
				var y=.15+k*.28
				b.box(Vector3(rng.randf_range(-.05,.05),y,rng.randf_range(-.04,.04)),Vector3(w-.08,.26,d-.08),Color("59633f")*rng.randf_range(.85,1.08),Basis(Vector3.UP,rng.randf_range(-.08,.08)))
				box.call(0.,y+.02,d*.5-.03,.34,.1,.02,Color("c9b04a"))
				for x in [-.42,.42]:box.call(x,y,d*.5-.02,.05,.16,.03,STEEL*.7)
		"suits":
			box.call(0.,1.72,back+.05,w,.06,.1,STEEL)
			for k in 4:
				if rng.randf()<.3:continue
				var x=(k-1.5)*w*.25
				var col=Color("c9b04a") if rng.randf()<.7 else Color("8f9a7a")
				box.call(x,1.25,back+.16,.22,.8,.16,col)
				box.call(x,1.6,back+.16,.2,.2,.18,col*.92)
				box.call(x,1.6,back+.255,.13,.1,.01,DARK)
				box.call(x,.55,back+.16,.18,.6,.14,col*.95)
			for k in 3:box.call((k-1)*.34,.09,.05,.22,.18,.28,DARK)
		_:if not Decor.thing(b,name,s,rng):box.call(0.,h*.5,0.,w,h,d,wood)
