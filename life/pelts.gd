extends RefCounted
# The bodies of the animals: rings along the trunk, neck and head, legs with a hock and a
# hoof, and a coat that is painted over them. Head towards -Z, feet at 0. The parts are
# told to life/beast.gdshader by tag: 0 trunk, 1 neck and head, 2..5 legs, 6 and 7 wings,
# 8 tail, 9 ears; second number: 1 below the knee, 2 an eye.
const Batch=preload("res://world/batch.gd")

# Rings along the body: [height, along, half width, half height]. paint: Callable(u, z, k)
# gives the colour of a patch; u is 0 at the belly and 1 at the back, k counts them.
static func hull(b,rings:Array,paint:Callable,n:=8):
	for i in rings.size()-1:
		var p=rings[i]
		var q=rings[i+1]
		for k in n:
			var a=TAU*(k+.5)/n
			var c=TAU*(k+1.5)/n
			var u=.5+.5*sin((a+c)*.5)
			var col=paint.call(u,(p[1]+q[1])*.5,i*n+k)
			b.quad(Vector3(cos(a)*p[2],p[0]+sin(a)*p[3],p[1]),Vector3(cos(c)*p[2],p[0]+sin(c)*p[3],p[1]),Vector3(cos(c)*q[2],q[0]+sin(c)*q[3],q[1]),Vector3(cos(a)*q[2],q[0]+sin(a)*q[3],q[1]),col)
	for e in [0,rings.size()-1]:
		var p=rings[e]
		for k in n:
			var a=TAU*(k+.5)/n
			var c=TAU*(k+1.5)/n
			b.tri(Vector3(0,p[0],p[1]),Vector3(cos(c)*p[2],p[0]+sin(c)*p[3],p[1]),Vector3(cos(a)*p[2],p[0]+sin(a)*p[3],p[1]),paint.call(.6,p[1],k))

# The same body in shorter pieces, for a coat with patches.
static func finer(rings:Array,step:float)->Array:
	var out=[rings[0]]
	for i in rings.size()-1:
		var n=maxi(1,roundi(absf(rings[i+1][1]-rings[i][1])/step))
		for j in n:out.append(range(4).map(func(c):return lerpf(rings[i][c],rings[i+1][c],(j+1.)/n)))
	return out

# From the belly over the flank to a dark line along the back.
static func coat(belly:Color,flank:Color,back:Color)->Callable:
	return func(u,_z,k):
		var c=belly.lerp(flank,smoothstep(.12,.34,u)).lerp(back,smoothstep(.72,.95,u))
		return c*(.96+.08*fposmod(k*.618,1.))

static func plain(c:Color)->Callable:
	return func(_u,_z,k):return c*(.96+.08*fposmod(k*.618,1.))

# Four legs. x: half track. joints: height of hip and knee. r: thickness at hip, knee, ankle.
# bend: how far the hip lies before the hock, for the angle of the hind leg.
static func legs(b,x:float,front:float,hind:float,hip:float,knee:float,r:Array,col:Color,sock:Color,hoof:Color,bend:=.06):
	for k in 4:
		var s=-1. if k%2==0 else 1.
		var back=k>1
		var z=hind if back else front
		b.tag=Vector2(2.+k,0.)
		if back:
			# A broad haunch, drawn in towards the hock.
			var mid=lerpf(hip,knee,.52)
			b.rod(Vector3(s*x*.92,hip,z-bend*1.2),Vector3(s*x,mid,z-bend*.9),r[0]*1.5,col,6,r[0]*1.02)
			b.rod(Vector3(s*x,mid,z-bend*.9),Vector3(s*x,knee,z),r[0]*1.,col,6,r[1])
		else:
			b.rod(Vector3(s*x,hip,z+.02),Vector3(s*x,knee,z),r[0]*1.12,col,6,r[1])
		b.tag=Vector2(2.+k,1.)
		b.rod(Vector3(s*x,knee,z),Vector3(s*x,r[2]*1.6,z-(.015 if back else 0.)),r[1],sock,6,r[2])
		b.rod(Vector3(s*x,r[2]*1.7,z-(.015 if back else 0.)),Vector3(s*x,.018,z-.03),r[2]*1.1,hoof,6,r[2]*1.4)

static func eyes(b,x:float,y:float,z:float,r:float):
	b.tag=Vector2(1.,2.)
	for s in [-1.,1.]:b.box(Vector3(s*x,y,z),Vector3.ONE*r,Color("15110f"))
	b.tag=Vector2(1.,0.)

# A pair of ears that can be moved on their own; the inside is lighter.
static func ear(b,x:float,y:float,z:float,out:Vector3,wide:float,col:Color,inside:Color):
	b.set_meta("ears",Vector2(y,z))
	b.tag=Vector2(9.,0.)
	for s in [-1.,1.]:
		var c=Vector3(s*x,y,z)
		var tip=c+Vector3(s*out.x,out.y,out.z)
		var side=Vector3(wide,0,wide*.35*s)
		b.tri(c-side,c+side,tip,inside)
		b.tri(c+side+Vector3(0,0,.012),c-side+Vector3(0,0,.012),tip,col)
	b.tag=Vector2(1.,0.)

# A tail as a chain of rings hanging from its root: [point, thickness].
static func tail(b,line:Array,paint:Callable):
	b.tag=Vector2(8.,0.)
	for i in line.size()-1:b.rod(line[i][0],line[i+1][0],line[i][1],paint.call(i/float(line.size()-1),line[i][0].z,i),6,line[i+1][1])

# From far above a head has to be a little larger than life to be read at all, and the neck
# a little shorter. from: the corners at which neck and head begin, root: where the neck
# joins the trunk, end: where the head sits on it, neck and head: how much.
static func bust(b,from:int,skull:int,root:Vector2,end:Vector2,neck:float,head:float):
	var to=root+(end-root)*neck
	var move=func(q:Vector2)->Vector2:return to+(q-end)*head
	for i in range(from,b.verts.size()):
		var v=b.verts[i]
		var q=Vector2(v.y,v.z)
		q=root+(q-root)*neck if i<skull else move.call(q)
		b.verts[i]=Vector3(v.x*(head if i>=skull else 1.),q.x,q.y)
	if b.has_meta("ears"):b.set_meta("ears",move.call(b.get_meta("ears")))

# The mesh and what the shader needs to know: {"mesh","high","along","graze"}.
static func body(form:String,male:bool)->Dictionary:
	var b=Batch.new()
	match form:
		"deer":return deer(b,male)
		"rabbit":return rabbit(b)
		"boar":return boar(b,male)
		"wolf":return wolf(b)
		"fox":return fox(b)
		"dog":return dog(b)
		"cat":return cat(b)
		"bear":return bear(b)
		"sheep":return sheep(b,male)
		"goat":return goat(b,male)
		"cow":return cow(b,male)
		"hen":return hen(b,male)
	return waterfowl(b,form=="duck",male)

static func out(b,high:Vector3,along:Vector3,graze:float,wag:=.06,supple:=.05)->Dictionary:
	return {"mesh":b.mesh(),"high":high,"along":along,"graze":graze,"ears":b.get_meta("ears",Vector2(high.z,along.z)),"wag":wag,"supple":supple}

static func deer(b,male:bool)->Dictionary:
	var belly=Color("e6cfa4")
	var flank=Color("c4854c")
	var back=Color("8f5530")
	var rump=Color("ead9b4")
	var hide=coat(belly,flank,back)
	hull(b,[[1.05,.74,.05,.08],[1.04,.64,.155,.19],[1.02,.36,.182,.215],[.99,.04,.195,.235],[1.,-.28,.188,.255],[1.06,-.5,.125,.2]],func(u,z,k):return rump*(.97+.05*(k%2)) if z>.6 and u<.86 else hide.call(u,z,k),10)
	tail(b,[[Vector3(0,1.13,.72),.045],[Vector3(0,.98,.79),.03]],func(_t,_z,_k):return Color("6b3c22"))
	b.tag=Vector2(1.,0.)
	var n=b.verts.size()
	# The neck rises forward; a stag has a dark mane under it.
	var mane=Color("5a3520")
	var throat=coat(mane if male else belly,flank,back)
	hull(b,[[1.09,-.4,.125,.2],[1.24,-.58,.1 if male else .082,.165 if male else .135],[1.42,-.73,.078 if male else .064,.125 if male else .105],[1.54,-.82,.06,.082]],throat,8)
	var h=b.verts.size()
	hull(b,[[1.585,-.77,.05,.06],[1.59,-.88,.07,.078],[1.545,-1.01,.05,.058],[1.49,-1.14,.036,.042],[1.475,-1.18,.024,.026]],coat(belly,flank,back),8)
	b.box(Vector3(0,1.485,-1.185),Vector3(.05,.04,.03),Color("1d1614"))
	eyes(b,.066,1.61,-.93,.03)
	ear(b,.055,1.645,-.8,Vector3(.17,.08,.04),.042,flank,Color("e3cda6"))
	if male:
		# Antlers: a beam that sweeps back and up, with tines.
		var horn=Color("c3ab80")
		for s in [-1.,1.]:
			var pts=[Vector3(.035,1.655,-.83),Vector3(.15,1.86,-.72),Vector3(.27,2.08,-.74),Vector3(.25,2.3,-.86)]
			for i in 3:b.rod(pts[i]*Vector3(s,1,1),pts[i+1]*Vector3(s,1,1),.027-.005*i,horn,5,.022-.005*i)
			b.rod(Vector3(s*.06,1.71,-.81),Vector3(s*.1,1.79,-1.03),.017,horn.lightened(.12),4,.007)
			b.rod(Vector3(s*.16,1.9,-.72),Vector3(s*.21,1.96,-.95),.016,horn.lightened(.12),4,.006)
			b.rod(Vector3(s*.27,2.08,-.74),Vector3(s*.37,2.24,-.61),.015,horn.lightened(.12),4,.006)
	bust(b,n,h,Vector2(1.09,-.4),Vector2(1.54,-.82),.82,1.22)
	legs(b,.115,-.33,.52,.98,.52,[.074,.038,.024],Color("9a6238"),Color("7d5132"),Color("1f1916"),.07)
	return out(b,Vector3(.98,.52,1.1),Vector3(-.33,.52,-.42),1.5)

static func rabbit(b)->Dictionary:
	var belly=Color("e2d3b6")
	var hide=coat(belly,Color("a58a68"),Color("6f5a44"))
	hull(b,[[.12,.2,.035,.045],[.15,.14,.085,.1],[.155,.03,.086,.1],[.14,-.08,.062,.074],[.15,-.13,.04,.05]],hide,8)
	b.tag=Vector2(8.,0.)
	b.box(Vector3(0,.17,.215),Vector3(.065,.065,.05),Color("f4ede0"))
	b.tag=Vector2(1.,0.)
	hull(b,[[.185,-.085,.036,.042],[.205,-.145,.05,.055],[.195,-.21,.036,.038],[.188,-.24,.017,.02]],hide,7)
	eyes(b,.045,.215,-.165,.02)
	ear(b,.022,.24,-.125,Vector3(.03,.17,.06),.024,Color("7d674e"),Color("d8b39c"))
	legs(b,.047,-.075,.1,.11,.055,[.034,.021,.016],Color("957b5b"),Color("ab9271"),Color("8a7256"),.02)
	return out(b,Vector3(.11,.055,.17),Vector3(-.075,.1,-.1),.7,0.,.3)

static func boar(b,male:bool)->Dictionary:
	var belly=Color("6b5a4a")
	var flank=Color("574538")
	var back=Color("2b2320")
	var hide=coat(belly,flank,back)
	# High in the shoulder, narrow behind, and a wedge of a head.
	hull(b,[[.58,.62,.045,.06],[.57,.53,.145,.165],[.57,.24,.185,.215],[.61,-.08,.215,.265],[.65,-.34,.2,.275],[.63,-.5,.15,.215]],hide,9)
	# Bristles along the ridge, highest over the shoulders.
	for i in 13:
		var z=-.46+.08*i
		var top=.93-.018*maxf(0.,i-2.)-.03*maxf(0.,1.-i)
		b.tri(Vector3(-.03,top-.05,z),Vector3(.03,top-.05,z+.06),Vector3(0,top+.075,z+.07),back.darkened(.2+.15*(i%2)))
		b.tri(Vector3(.03,top-.05,z),Vector3(-.03,top-.05,z+.06),Vector3(0,top+.075,z+.07),back.darkened(.1+.15*(i%2)))
	tail(b,[[Vector3(0,.66,.62),.016],[Vector3(.02,.47,.67),.012],[Vector3(.02,.4,.67),.024]],func(_t,_z,_k):return back)
	b.tag=Vector2(1.,0.)
	hull(b,[[.62,-.42,.165,.225],[.585,-.58,.13,.17],[.525,-.73,.088,.112],[.46,-.89,.055,.064],[.44,-.95,.05,.056]],func(u,z,k):return hide.call(u,z,k).lerp(Color("8a7564"),smoothstep(-.66,-.86,z)*.8),9)
	b.box(Vector3(0,.44,-.96),Vector3(.09,.085,.024),Color("a27c6f"))
	eyes(b,.105,.61,-.66,.028)
	ear(b,.1,.72,-.5,Vector3(.045,.15,.02),.055,back,Color("7d6656"))
	for s in ([-1.,1.] if male else []):
		b.rod(Vector3(s*.055,.42,-.85),Vector3(s*.095,.5,-.88),.018,Color("efe6cf"),4,.012)
		b.rod(Vector3(s*.095,.5,-.88),Vector3(s*.085,.56,-.86),.012,Color("efe6cf"),4,.004)
	legs(b,.12,-.3,.43,.5,.25,[.078,.042,.028],Color("4a3a30"),Color("332824"),Color("171210"),.05)
	return out(b,Vector3(.5,.25,.64),Vector3(-.3,.43,-.4),.5)

# Wolf, fox and dog are built alike; what sets them apart are the measures and the coat.
static func canine(b,k:float,m:Dictionary)->Dictionary:
	var hide=m.hide
	var deep=m.get("deep",1.)
	hull(b,[[.66*k,.5*k,.045*k,.06*k],[.665*k,.43*k,.1*k,.115*k],[.64*k,.18*k,.105*k*deep,.115*k*deep],[.61*k,-.1*k,.128*k*deep,.165*k*deep],[.645*k,-.31*k,.13*k*deep,.18*k*deep],[.7*k,-.44*k,.1*k,.135*k]],hide,9)
	tail(b,m.tail,m.brush)
	b.tag=Vector2(1.,0.)
	# The head is carried hardly higher than the back.
	var n=b.verts.size()
	var y=m.get("up",0.)*k
	hull(b,[[.7*k,-.35*k,.12*k*m.ruff,.155*k*m.ruff],[.77*k+y*.5,-.49*k,.1*k*m.ruff,.125*k*m.ruff],[.825*k+y,-.6*k,.08*k,.092*k]],m.neck,8)
	var s_=m.snout
	var h=b.verts.size()
	hull(b,[[.85*k+y,-.55*k,.068*k,.07*k],[.855*k+y,-.655*k,.09*k,.087*k],[.815*k+y,-.755*k,.055*k,.058*k],[.79*k+y,(-.755-.15*s_)*k,.036*k,.038*k],[.785*k+y,(-.775-.17*s_)*k,.022*k,.024*k]],m.face,8)
	b.box(Vector3(0,.8*k+y,(-.785-.17*s_)*k),Vector3(.036,.03,.022)*k,Color("14100e"))
	eyes(b,.064*k,.875*k+y,-.715*k,.022*k)
	ear(b,.058*k,.92*k+y,-.61*k,m.ear*k,m.get("lobe",.04)*k,m.tips,m.get("pink",Color("c9ac93")))
	bust(b,n,h,Vector2(.7*k,-.35*k),Vector2(.825*k+y,-.6*k),.84,m.get("skull",1.24))
	var g=m.get("leg",1.)
	legs(b,.088*k,-.28*k,.37*k,.6*k,.32*k,[.056*k*g,.031*k*g,.021*k*g],m.limbs,m.socks,m.socks.darkened(.35),.06*k)
	return out(b,Vector3(.6*k,.32*k,.71*k),Vector3(-.28*k,.37*k,-.37*k),.98,.14,.16)

static func wolf(b)->Dictionary:
	var pale=Color("d3c6ab")
	var grey=Color("a39a8a")
	var dark=Color("57545a")
	var hide=coat(pale,grey,dark)
	return canine(b,1.08,{"hide":func(u,z,k):return hide.call(u,z,k).lerp(dark,.35*smoothstep(.45,.7,u)*float(k%3==0)),"ruff":1.2,"snout":.86,"ear":Vector3(.012,.11,.0),
		"neck":coat(pale,Color("a39a88"),dark),"face":func(u,z,_k):return pale.lerp(Color("6e675f"),smoothstep(.55,.85,u)*(1.-smoothstep(-.8,-.98,z)*.4)),"tips":Color("4a4540"),"limbs":Color("9b907c"),"socks":Color("bfb196"),
		"tail":[[Vector3(0,.72,.52),.045],[Vector3(0,.58,.64),.075],[Vector3(0,.42,.72),.062],[Vector3(0,.31,.75),.016]],"brush":func(t,_z,_k):return grey.lerp(dark,t)})

static func fox(b)->Dictionary:
	var white=Color("f1e6d2")
	var rust=Color("d0702c")
	var dark=Color("a04a1c")
	return canine(b,.6,{"hide":coat(white,rust,dark),"ruff":1.,"snout":.95,"skull":1.3,"ear":Vector3(.03,.14,.0),"lobe":.05,"leg":.9,
		"neck":coat(white,rust,dark),"face":func(u,z,_k):return white if u<.42 else rust.lerp(dark,.3*float(z<-.46)),"tips":Color("2a201c"),"limbs":Color("8f451f"),"socks":Color("2c211d"),
		# A brush as long as the trunk, with its white end.
		"tail":[[Vector3(0,.42,.28),.03],[Vector3(0,.37,.4),.058],[Vector3(0,.3,.54),.066],[Vector3(0,.25,.66),.05],[Vector3(0,.23,.74),.014]],"brush":func(t,_z,_k):return white if t>.6 else rust})

# A shepherd's dog gone wild: pale coat, black mask, a tail curled over the back. The tint
# of its coat makes the others out of it.
static func dog(b)->Dictionary:
	var pale=Color("f2e4c6")
	var sand=Color("dcbf8e")
	var hide=coat(pale,sand,Color("bb9a68"))
	return canine(b,.98,{"hide":hide,"ruff":1.14,"snout":.72,"up":.03,"deep":.96,"ear":Vector3(.055,-.07,-.03),"lobe":.036,"leg":1.06,
		"neck":hide,"face":func(_u,z,_k):return sand.lerp(Color("2b2320"),smoothstep(-.68,-.76,z)),"tips":Color("3a2e27"),"limbs":sand,"socks":pale,
		"tail":[[Vector3(0,.7,.48),.036],[Vector3(0,.84,.56),.038],[Vector3(.02,.94,.5),.034],[Vector3(.05,.93,.41),.012]],"brush":func(_t,_z,_k):return pale})

static func cat(b)->Dictionary:
	var pale=Color("f4ecde")
	var fur=Color("d9c6a8")
	var stripe=Color("9c835f")
	# Bands across the back.
	var hide=func(u,z,k):return pale if u<.2 else (stripe if u>.4 and int(floorf(z*22.))%2==0 else fur)*(.97+.06*(k%2))
	hull(b,[[.24,.2,.02,.03],[.245,.17,.05,.058],[.235,.04,.056,.064],[.23,-.08,.052,.062],[.25,-.15,.038,.046]],hide,8)
	tail(b,[[Vector3(0,.26,.19),.018],[Vector3(0,.33,.27),.018],[Vector3(.01,.43,.29),.017],[Vector3(.03,.5,.26),.012]],func(t,_z,k):return stripe if k%2==1 or t>.7 else fur)
	b.tag=Vector2(1.,0.)
	var n=b.verts.size()
	hull(b,[[.25,-.12,.036,.044],[.285,-.17,.032,.036]],hide,7)
	var h=b.verts.size()
	hull(b,[[.305,-.15,.036,.034],[.31,-.195,.048,.044],[.3,-.235,.036,.032],[.295,-.252,.018,.018]],func(u,_z,_k):return pale if u<.4 else fur,8)
	eyes(b,.03,.318,-.225,.014)
	ear(b,.03,.34,-.185,Vector3(.008,.045,.0),.018,stripe,Color("d9a893"))
	bust(b,n,h,Vector2(.25,-.12),Vector2(.285,-.17),.9,1.22)
	legs(b,.036,-.1,.14,.2,.1,[.026,.015,.012],fur,pale,Color("cbb898"),.025)
	return out(b,Vector3(.2,.1,.25),Vector3(-.1,.14,-.13),.9,.3,.3)

static func bear(b)->Dictionary:
	# A hump over the shoulders, a broad low head and hardly any tail.
	var belly=Color("65452f")
	var flank=Color("8c6340")
	var hump=Color("b48b5c")
	var hide=func(u,z,k):return belly.lerp(flank,smoothstep(.15,.45,u)).lerp(hump,smoothstep(.62,.95,u)*(1.-.75*smoothstep(-.1,.6,z)))*(.94+.12*fposmod(k*.618,1.))
	hull(b,[[.84,.86,.1,.12],[.84,.74,.27,.28],[.84,.4,.35,.36],[.86,.04,.36,.37],[.97,-.3,.34,.42],[.95,-.54,.275,.34],[.88,-.7,.2,.26]],hide,10)
	b.tag=Vector2(8.,0.)
	b.rod(Vector3(0,.95,.84),Vector3(0,.84,.95),.06,belly,5,.03)
	b.tag=Vector2(1.,0.)
	hull(b,[[.92,-.54,.245,.3],[.92,-.74,.205,.24],[.92,-.86,.17,.19]],hide,9)
	hull(b,[[.96,-.8,.155,.16],[.95,-.94,.17,.165],[.905,-1.07,.115,.112],[.86,-1.21,.078,.076],[.85,-1.26,.06,.06]],func(u,z,_k):return Color("c09a6c") if z<-1.02 else flank.lerp(hump,.5*u),9)
	b.box(Vector3(0,.885,-1.27),Vector3(.08,.055,.03),Color("15110f"))
	eyes(b,.105,1.005,-1.05,.03)
	b.set_meta("ears",Vector2(1.07,-.88))
	b.tag=Vector2(9.,0.)
	for s in [-1.,1.]:b.rod(Vector3(s*.12,1.07,-.88),Vector3(s*.15,1.16,-.87),.055,flank.darkened(.2),6,.038)
	legs(b,.2,-.44,.54,.72,.34,[.138,.095,.082],Color("5d402b"),Color("3f2b1e"),Color("1a1412"),.08)
	return out(b,Vector3(.72,.34,.9),Vector3(-.44,.54,-.58),.72)

static func sheep(b,male:bool)->Dictionary:
	# A thick fleece on thin dark legs; the ram's horns curl round.
	var wool=Color("efe0c0")
	var face=Color("4a3b33")
	hull(b,[[.62,.5,.06,.08],[.63,.44,.19,.2],[.66,.3,.25,.25],[.64,.12,.265,.26],[.66,-.08,.265,.26],[.65,-.26,.24,.25],[.68,-.4,.17,.19],[.7,-.47,.08,.1]],coat(wool.darkened(.28),wool.darkened(.06),wool.lightened(.12)),9)
	for i in 34:
		# Locks that break up the outline.
		var z=-.36+.78*fposmod(i*.7549,1.)
		var a=-.35+3.85*fposmod(i*.5698,1.)
		var c=Vector3(cos(a)*.24,.65+sin(a)*.235,z)
		b.box(c,Vector3.ONE*(.09+.04*fposmod(i*.27,1.)),wool*(.86+.2*fposmod(i*.71,1.)),Basis(Vector3(.3,1,.2).normalized(),i*1.3))
	tail(b,[[Vector3(0,.7,.48),.055],[Vector3(0,.5,.55),.05],[Vector3(0,.4,.56),.02]],plain(wool.darkened(.1)))
	b.tag=Vector2(1.,0.)
	var n=b.verts.size()
	hull(b,[[.7,-.36,.15,.17],[.77,-.48,.115,.135],[.84,-.56,.09,.1]],coat(wool.darkened(.2),wool,wool),8)
	var h=b.verts.size()
	hull(b,[[.885,-.52,.074,.076],[.875,-.62,.08,.086],[.82,-.73,.055,.062],[.775,-.82,.038,.043],[.77,-.84,.022,.022]],plain(face),8)
	b.box(Vector3(0,.945,-.54),Vector3(.14,.075,.13),wool)
	eyes(b,.069,.89,-.655,.022)
	ear(b,.07,.9,-.56,Vector3(.14,-.03,.02),.036,face,Color("8d7466"))
	if male:
		var horn=Color("c9b184")
		for s in [-1.,1.]:
			var last=Vector3(s*.05,.96,-.57)
			for i in 6:
				var a=i*.95
				var next=Vector3(s*(.09+.018*i),.9+.12*cos(a),-.5+.12*sin(a))
				b.rod(last,next,.042-.005*i,horn*(1.-.05*(i%2)),5,.038-.005*i)
				last=next
	bust(b,n,h,Vector2(.7,-.36),Vector2(.84,-.56),.88,1.16)
	legs(b,.12,-.26,.34,.46,.23,[.055,.03,.023],face,face.darkened(.1),Color("1c1614"),.04)
	return out(b,Vector3(.46,.23,.72),Vector3(-.26,.34,-.38),1.15)

# Long hair to the hocks, a beard, hanging ears and horns swept back.
static func goat(b,male:bool)->Dictionary:
	var hair=Color("d8c2a2")
	var under=Color("efe3cc")
	var ridge=Color("8f7758")
	var hide=coat(hair.darkened(.12),hair,ridge)
	hull(b,[[.7,.46,.05,.07],[.69,.39,.14,.155],[.68,.14,.165,.18],[.67,-.12,.17,.2],[.71,-.32,.14,.19],[.75,-.42,.09,.13]],hide,9)
	# Strands that hang from the flanks.
	for s in [-1.,1.]:
		for i in 7:
			var z=-.3+.115*i
			b.tri(Vector3(s*.165,.68,z-.06),Vector3(s*.165,.68,z+.06),Vector3(s*.17,.43-.03*(i%2),z+.01),hair*(.84+.1*(i%2)))
			b.tri(Vector3(s*.165,.68,z+.06),Vector3(s*.165,.68,z-.06),Vector3(s*.17,.43-.03*(i%2),z+.01),hair*(.8+.1*(i%2)))
	tail(b,[[Vector3(0,.79,.44),.03],[Vector3(0,.88,.51),.026],[Vector3(0,.93,.5),.008]],plain(ridge))
	b.tag=Vector2(1.,0.)
	var n=b.verts.size()
	hull(b,[[.75,-.33,.1,.145],[.88,-.46,.075,.105],[.98,-.54,.058,.075]],hide,8)
	var h=b.verts.size()
	hull(b,[[1.02,-.5,.05,.055],[1.02,-.59,.062,.07],[.97,-.69,.046,.053],[.92,-.79,.034,.04],[.91,-.81,.02,.022]],func(u,z,_k):return under if z<-.72 or u<.3 else hair,8)
	b.tri(Vector3(-.022,.885,-.75),Vector3(.022,.885,-.75),Vector3(0,.76,-.735),ridge)
	b.tri(Vector3(.022,.885,-.74),Vector3(-.022,.885,-.74),Vector3(0,.76,-.735),ridge)
	eyes(b,.056,1.035,-.63,.02)
	ear(b,.055,1.03,-.53,Vector3(.08,-.13,.0),.032,hair.darkened(.25),Color("cfa690"))
	var horn=Color("7a6a56")
	var long=1.5 if male else 1.
	for s in [-1.,1.]:
		var last=Vector3(s*.028,1.07,-.55)
		for i in 3:
			var next=last+Vector3(s*.022*long,(.085-.035*i)*long,.045*(1.+i*.6)*long)
			b.rod(last,next,.02-.004*i,horn*(1.+.1*(i%2)),5,.016-.004*i)
			last=next
	bust(b,n,h,Vector2(.75,-.33),Vector2(.98,-.54),.82,1.24)
	if not male:
		b.tag=Vector2(0,0)
		b.rod(Vector3(0,.52,.3),Vector3(0,.42,.3),.07,Color("d9ab98"),6,.03)
	legs(b,.1,-.26,.32,.58,.29,[.058,.03,.023],hair.darkened(.2),hair.darkened(.34),Color("1d1715"),.05)
	return out(b,Vector3(.58,.29,.76),Vector3(-.26,.32,-.34),1.25)

static func cow(b,male:bool)->Dictionary:
	# White with dark patches; the tint makes a brown one or a black one of it.
	var white=Color("f3ebdc")
	var dark=Color("3b2f2b")
	var patch=func(u,z,k):
		# Along the body and round it, so that no two sides are alike.
		var n=sin(z*4.1+1.2+(k%11)*.9)+.8*sin(z*2.3+(k%11)*1.7)
		return dark if n>.15 and u>.16 else white*(.95+.06*(k%2))
	var stout=1.08 if male else 1.
	hull(b,finer([[1.08,.98,.1,.12],[1.08,.9,.24,.25],[1.06,.62,.3,.31],[1.,.2,.33*stout,.36*stout],[1.,-.2,.32*stout,.36*stout],[1.06,-.52,.28*stout,.33*stout],[1.12,-.7,.17*stout,.25*stout]],.2),patch,11)
	tail(b,[[Vector3(0,1.24,.97),.035],[Vector3(0,.95,1.04),.02],[Vector3(0,.62,1.05),.016],[Vector3(0,.42,1.05),.045],[Vector3(0,.33,1.05),.012]],func(t,_z,_k):return dark if t>.6 else white)
	b.tag=Vector2(1.,0.)
	var n=b.verts.size()
	hull(b,[[1.12,-.6,.17*stout,.27*stout],[1.18,-.82,.135*stout,.2*stout],[1.26,-1.,.105,.14]],patch,9)
	var h=b.verts.size()
	hull(b,[[1.33,-.94,.1,.105],[1.32,-1.07,.125,.13],[1.23,-1.24,.092,.1],[1.13,-1.41,.078,.078],[1.11,-1.45,.06,.05]],func(u,z,_k):return Color("d6a898") if z<-1.36 else (white if u>.8 and z<-1.0 else dark),9)
	eyes(b,.112,1.36,-1.14,.034)
	ear(b,.115,1.37,-1.,Vector3(.2,.0,.03),.055,dark,Color("cf9f90"))
	var horn=Color("e6dcc2")
	for s in [-1.,1.]:
		b.rod(Vector3(s*.09,1.43,-1.),Vector3(s*.21,1.49,-1.02),.036*stout,horn,5,.027)
		b.rod(Vector3(s*.21,1.49,-1.02),Vector3(s*.25,1.6,-1.06),.027,horn.darkened(.35),5,.008)
	bust(b,n,h,Vector2(1.12,-.6),Vector2(1.26,-1.),.8,1.16)
	b.tag=Vector2(0,0)
	if not male:
		b.rod(Vector3(0,.8,.52),Vector3(0,.6,.5),.17,Color("e2b3a2"),7,.12)
		for s in [-1.,1.]:
			for z in [.44,.56]:b.rod(Vector3(s*.06,.61,z),Vector3(s*.06,.54,z),.02,Color("cf9686"),4,.015)
	legs(b,.2,-.5,.7,1.,.5,[.12,.062,.044],white.darkened(.08),white,Color("28201d"),.1)
	return out(b,Vector3(1.,.5,1.16),Vector3(-.5,.7,-.62),1.12,.16,.03)

static func hen(b,male:bool)->Dictionary:
	var red=Color("c8372c")
	var feather=Color("e0c49a") if not male else Color("b0552a")
	var up=.05 if male else 0.
	var chest=Color("efdcb8") if not male else Color("2b2a28")
	hull(b,[[.29,.15,.03,.05],[.25,.1,.085,.08],[.225,0.,.112,.1],[.24,-.09,.09,.09],[.29,-.13,.05,.06]],coat(chest,feather,feather.darkened(.15)),8)
	b.tag=Vector2(8.,0.)
	for i in (7 if male else 4):
		var a=(i-(3. if male else 1.5))*(.16 if male else .2)
		var root=Vector3(a*.12,.29,.12)
		var col=Color("1f4636") if male else feather.darkened(.28)
		var mid=root+Vector3(a*.12,.16+up,.1)
		b.tri(root-Vector3(.028,0,0),root+Vector3(.028,0,0),mid,col*(1.+.12*(i%2)))
		b.tri(root+Vector3(.028,0,0),root-Vector3(.028,0,0),mid,col*.8)
		if male:
			var tip=mid+Vector3(a*.1,-.07-.015*absf(i-3),.13)
			b.tri(mid-Vector3(.026,.03,0),mid+Vector3(.026,.03,0),tip,col*1.3)
			b.tri(mid+Vector3(.026,.03,0),mid-Vector3(.026,.03,0),tip,col)
	b.tag=Vector2(1.,0.)
	var neck=Color("e2a13c") if male else feather.lightened(.12)
	hull(b,[[.27,-.1,.058,.068],[.34+up,-.14,.041,.045],[.4+up,-.155,.038,.038],[.4+up,-.2,.024,.024]],plain(neck),7)
	b.box(Vector3(0,.395+up,-.228),Vector3(.02,.02,.045),Color("e6b43c"))
	for i in 3:b.box(Vector3(0,.445+up+(.01 if i==1 else 0.),-.185+.028*i),Vector3(.018,.045+.025*float(male),.024),red)
	b.box(Vector3(0,.362+up,-.2),Vector3(.026,.038+.024*float(male),.016),red)
	eyes(b,.031,.41+up,-.175,.013)
	for s in 2:
		b.tag=Vector2(6.+s,0.)
		var d=-1. if s==0 else 1.
		b.quad(Vector3(d*.06,.29,-.09),Vector3(d*.2,.29,-.09),Vector3(d*.2,.28,.07),Vector3(d*.06,.29,.09),feather.darkened(.18))
		b.tri(Vector3(d*.2,.29,-.09),Vector3(d*.29,.28,.03),Vector3(d*.2,.28,.07),feather.darkened(.42))
	talons(b,.05,.17,.09,[.032,.012,.01],feather,Color("e0ab3a"),.045)
	return out(b,Vector3(.17,.09,.29),Vector3(0.,.1,-.1),1.5)

static func talons(b,x:float,hip:float,knee:float,r:Array,thigh:Color,skin:Color,foot:float):
	for k in 2:
		var at=-x if k==0 else x
		b.tag=Vector2(2.+k,0.)
		b.rod(Vector3(at,hip,0),Vector3(at,knee,.01),r[0],thigh,5,r[1])
		b.tag=Vector2(2.+k,1.)
		b.rod(Vector3(at,knee,.01),Vector3(at,.0,-.005),r[2],skin,4,r[2]*.9)
		b.box(Vector3(at,.006,-.03),Vector3(foot,.01,foot*1.3),skin)

# Partridge and wild duck.
static func waterfowl(b,duck:bool,male:bool)->Dictionary:
	var y=.17
	var drake=duck and male
	var pale=Color("d9cbb0") if not duck else Color("c9bb9f")
	var side=Color("a08a72") if not duck else (Color("b9b3a6") if drake else Color("93795a"))
	var dark=Color("6d5c4c") if not duck else (Color("6b5a49") if drake else Color("5e4b38"))
	var hide=coat(pale,side,dark)
	hull(b,[[y+.02,.2 if duck else .17,.022,.014],[y+.01,.1,.078,.063],[y,-.01,.096,.084],[y+.01,-.1,.064,.064],[y+.03,-.14,.037,.042]],func(u,z,k):
		# Bars on the flank of a partridge, a dark breast on a drake.
		if not duck and u>.25 and u<.62 and k%2==0:return Color("4a3329")
		if drake and z<-.08:return Color("6b3b2a")
		if duck and z>.12:return Color("f0eadc")
		return hide.call(u,z,k),8)
	b.tag=Vector2(1.,0.)
	var head=Color("1f6a48") if drake else (Color("8d7455") if duck else Color("b3a695"))
	hull(b,[[y+.02,-.11,.034,.042],[y+.1,-.15,.026,.03],[y+.15,-.17,.039,.039],[y+.145,-.21,.028,.028]],plain(head),7)
	if drake:b.box(Vector3(0,y+.075,-.14),Vector3(.062,.014,.06),Color("f2efe6"))
	if duck:b.box(Vector3(0,y+.135,-.25),Vector3(.04,.016,.07),Color("d9b238") if male else Color("b8803a"))
	else:
		b.box(Vector3(0,y+.135,-.23),Vector3(.022,.022,.04),Color("cc4030"))
		b.box(Vector3(0,y+.12,-.2),Vector3(.05,.05,.02),Color("efe7d6"))
	eyes(b,.035,y+.16,-.19,.013)
	for s in 2:
		b.tag=Vector2(6.+s,0.)
		var d=-1. if s==0 else 1.
		var w=.38 if duck else .28
		b.quad(Vector3(d*.05,y+.05,-.1),Vector3(d*w*.6,y+.06,-.12),Vector3(d*w*.6,y+.06,.05),Vector3(d*.05,y+.05,.1),side.darkened(.1))
		b.tri(Vector3(d*w*.6,y+.06,-.12),Vector3(d*w,y+.05,.02),Vector3(d*w*.6,y+.06,.05),side.darkened(.45))
		if duck:b.quad(Vector3(d*w*.3,y+.064,.0),Vector3(d*w*.55,y+.07,-.01),Vector3(d*w*.55,y+.068,.045),Vector3(d*w*.3,y+.062,.06),Color("3a62a8"))
	talons(b,.035,.12,.06,[.015,.009,.008],Color("d2703a"),Color("d2703a"),.036)
	return out(b,Vector3(.12,.06,y+.06),Vector3(0.,.1,-.12),1.5)
