extends RefCounted
# The bodies of the animals. Every one is a skin drawn over the joints of life/limbs.gd: rings
# along the back from the rump to the crown, a ring for every joint of a leg, and the coat
# painted over it. Places are [height, ahead], metres, as it stands; ahead is towards the head.
const Limbs=preload("res://life/limbs.gd")
const FUR:=1.
const WOOL:=.8
const SKIN:=.6
const HORN:=.4
const FEATHER:=.2
const SPINE:=[Limbs.PELVIS,Limbs.LOIN,Limbs.CHEST,Limbs.NECK,Limbs.NAPE,Limbs.HEAD]
# Patterns that life/beast.gdshader draws finer than the corners of a body lie apart.
enum {PLAIN,PATCHES,TABBY,BRISTLE,GRIZZLE,FLEECE,BARS,HAIR,DAPPLE}

var points:=PackedVector3Array()
var normals:=PackedVector3Array()
var colors:=PackedColorArray()
var bones:=PackedVector2Array()
var more:=PackedVector2Array()
var index:=PackedInt32Array()
var form:={}

static func at(p:Array,x:=0.)->Vector3:return Vector3(x,p[0],-p[1])
static func toss(n:float)->float:return fposmod(sin(n*12.9898+4.1)*43758.5453,1.)

# Where its joints lie. fore, hind: [shoulder or hip, elbow or knee, wrist or hock, fetlock,
# toe]; wide: how far the fore and the hind feet stand from the middle.
func frame(s:Dictionary):
	var j=PackedVector3Array()
	j.resize(Limbs.JOINTS)
	for k in ["loin","pelvis","chest","neck","nape","head"]:j[[Limbs.LOIN,Limbs.PELVIS,Limbs.CHEST,Limbs.NECK,Limbs.NAPE,Limbs.HEAD][["loin","pelvis","chest","neck","nape","head"].find(k)]]=at(s[k])
	for e in 2:j[Limbs.EAR+e]=at(s.ear,(-1. if e==0 else 1.)*s.ear[2])
	for i in 3:j[Limbs.TAIL+i]=at(s.tail[i])
	var toes=[]
	for k in 4:
		var line=s.fore if k<2 else s.hind
		var x=(-1. if k%2==0 else 1.)*s.wide[k/2]
		for i in 4:
			if s.get("bird",false) and k<2:j[Limbs.LEG[k]+i]=Vector3(line[i][2]*(-1. if k==0 else 1.),line[i][0],-line[i][1])
			else:j[Limbs.LEG[k]+i]=at(line[i],x)
		toes.append(at(line[4],x))
	form=s
	form.joints=j
	form.toes=toes
	form.mouth=at(s.mouth)
	form.bird=s.get("bird",false)
	form.touch=[]

func dot(p:Vector3,col:Color,kind:float,chain:Array,c:float)->int:
	var a=clampi(floori(c),0,chain.size()-1)
	var b=mini(a+1,chain.size()-1)
	points.append(p)
	normals.append(Vector3.ZERO)
	colors.append(col)
	bones.append(Vector2(chain[a],chain[b]))
	more.append(Vector2(1.-(c-a) if b>a else 1.,kind))
	return points.size()-1

func face(a:int,b:int,c:int):
	var n=(points[c]-points[a]).cross(points[b]-points[a])
	normals[a]+=n
	normals[b]+=n
	normals[c]+=n
	index.append_array([a,b,c])

# A skin over rings: [joint along the chain, height, ahead, half width, above, below, x].
# paint(u, ring, p) gives the colour: u is 1 on the back and -1 on the belly. shag: how
# uneven the outline is.
func loft(rings:Array,chain:Array,paint:Callable,kind:=FUR,n:=10,shag:=0.):
	var last=[]
	for i in rings.size():
		var r=rings[i]
		var p=rings[maxi(i-1,0)]
		var q=rings[mini(i+1,rings.size()-1)]
		var x=r[6] if r.size()>6 else 0.
		var c=Vector3(x,r[1],-r[2])
		var way=(Vector3(q[6] if q.size()>6 else 0.,q[1],-q[2])-Vector3(p[6] if p.size()>6 else 0.,p[1],-p[2])).normalized()
		var side=Vector3.RIGHT
		var up=side.cross(way).normalized()
		side=way.cross(up).normalized()
		var row=[]
		for k in n:
			var a=TAU*(k+.5)/n
			var s=sin(a)
			var wild=1.+shag*(toss(i*17.+k*5.3)*2.-1.)*(1. if i>0 and i<rings.size()-1 else 0.)
			var o=c+side*cos(a)*r[3]*wild+up*s*(r[4] if s>0. else r[5])*wild
			row.append(dot(o,paint.call(s,i,o),kind,chain,r[0]))
		if i>0:
			for k in n:
				var m=(k+1)%n
				face(last[k],last[m],row[m])
				face(last[k],row[m],row[k])
		for e in ([0] if i==0 else [])+([1] if i==rings.size()-1 else []):
			var mid=dot(c-way*(.01 if e==0 else -.01)*0.,paint.call(0.,i,c),kind,chain,r[0])
			for k in n:
				if e==0:face(mid,row[(k+1)%n],row[k])
				else:face(mid,row[k],row[(k+1)%n])
		last=row

# A leg from where it leaves the trunk down to the ground. fat: [side, front, back] for each
# ring: top, upper joint, middle joint, below it, wrist, below it, fetlock, foot.
func limb(leg:int,top:Array,fat:Array,paint:Callable,hoof:Color,n:=7):
	var s=form.fore if leg<2 else form.hind
	var x=(-1. if leg%2==0 else 1.)*form.wide[leg/2]
	var base=Limbs.LEG[leg]
	var chain=[Limbs.FROM[base],base,base+1,base+2,base+3]
	var mid=func(a,b,w):return [lerpf(a[0],b[0],w),lerpf(a[1],b[1],w)]
	var line=[[.25,top],[.85,s[0]],[1.5,s[1]],[2.,mid.call(s[1],s[2],.45)],[2.5,s[2]],[3.,mid.call(s[2],s[3],.35)],[3.5,s[3]]]
	var rings=[]
	for i in line.size():
		var p=line[i][1]
		rings.append([line[i][0],p[0],p[1],fat[i][0],fat[i][1],fat[i][2],x*(form.get("tuck",.82) if i==0 else 1.)])
	loft(rings,chain,paint,FUR,n)
	var f=s[3]
	var t=s[4]
	var w=fat[7]
	loft([[3.6,f[0]+.0,f[1],fat[6][0]*.95,fat[6][1],fat[6][2],x],[4.,lerpf(f[0],0.,.62),lerpf(f[1],t[1],.6),w[0],w[1],w[2],x],[4.,.004,t[1]-w[2]*.1,w[0]*1.12,w[1]*1.25,w[2]*1.1,x]],chain,func(_u,_i,_p):return hoof,HORN if form.get("hoofed",true) else FUR,6)
	for q in [[base+3,at(t,x),0.],[base+2,at(s[3],x),fat[6][0]],[base+1,at(s[2],x),fat[4][0]],[base,at(s[1],x),fat[2][0]]]:form.touch.append(q)

# A bone's worth of horn, tusk, whisker: rods from point to point, thinner and thinner.
func horn(line:Array,r0:float,r1:float,col:Color,bone:int,kind:=HORN,n:=5):
	for i in line.size()-1:
		var a=line[i]
		var b=line[i+1]
		var way=(b-a).normalized()
		var u=way.cross(Vector3.RIGHT if absf(way.x)<.8 else Vector3.UP).normalized()
		var v=way.cross(u)
		var rows=[]
		for e in 2:
			var c=a if e==0 else b
			var r=lerpf(r0,r1,(i+e)/float(line.size()-1))
			var row=[]
			for k in n:row.append(dot(c+(u*cos(TAU*k/n)+v*sin(TAU*k/n))*r,col,kind,[bone],0.))
			rows.append(row)
		for k in n:
			var m=(k+1)%n
			face(rows[0][k],rows[1][m],rows[0][m])
			face(rows[0][k],rows[1][k],rows[1][m])
		if i==line.size()-2:
			var tip=dot(b,col,kind,[bone],0.)
			for k in n:face(tip,rows[1][(k+1)%n],rows[1][k])

# A leaf with two sides: an ear, a feather, a lock of hair. Points run round its edge.
func leaf(edge:Array,front:Color,back:Color,kind:float,bone:int):
	for s in 2:
		var ids=edge.map(func(p):return dot(p,front if s==0 else back,kind,[bone],0.))
		for i in range(1,ids.size()-1):
			if s==0:face(ids[0],ids[i],ids[i+1])
			else:face(ids[0],ids[i+1],ids[i])

# Ears: base at the joint, out: where the tip lies from there, for the right one.
func ears(out:Vector3,wide:float,col:Color,inside:Color,round_:=.55):
	for e in 2:
		var s=-1. if e==0 else 1.
		var c=form.joints[Limbs.EAR+e]
		var to=Vector3(out.x*s,out.y,out.z)
		var side=to.cross(Vector3(0,0,-1)).normalized()*wide
		if side.length()<.001:side=Vector3(wide,0,0)
		# Turned outwards, so that they are seen from the side as well.
		side=Basis(Vector3.UP,-.75*s)*side
		var bow=Vector3(0,0,wide*.35)
		leaf([c-side*.5,c+to*round_-side,c+to,c+to*round_+side,c+side*.5],inside,col,FUR,Limbs.EAR+e)
		leaf([c-side*.5+bow,c+to*round_-side+bow*.4,c+to,c+to*round_+side+bow*.4,c+side*.5+bow],col,col,FUR,Limbs.EAR+e)

func tail(rings:Array,paint:Callable,n:=6,kind:=FUR,shag:=0.):
	loft(rings,[Limbs.PELVIS,Limbs.TAIL,Limbs.TAIL+1,Limbs.TAIL+2],paint,kind,n,shag)

# Locks standing off the back: from, to along the rings of the spine; what breaks the outline.
func crest(line:Array,long:float,back:float,col:Color,bone_at:Callable):
	for i in line.size()-1:
		var a=line[i]
		var b=line[i+1]
		var k=long*(.7+.6*toss(i*3.7))
		var tip=(a+b)*.5+Vector3(0,k,back*k)
		var bone=bone_at.call(a)
		leaf([a-Vector3(.012,.02,0),b-Vector3(.012,.02,0),tip],col*(.9+.25*toss(i*1.3)),col*.85,FUR,bone)

# From the belly over the flank to the back.
static func coat(belly:Color,flank:Color,back:Color,low:=-.55,high:=.72)->Callable:
	return func(u,_i,_p):return belly.lerp(flank,smoothstep(low-.25,low+.2,u)).lerp(back,smoothstep(high-.25,high+.25,u))
static func plain(c:Color)->Callable:
	return func(_u,_i,_p):return c
# From the top of a leg to its foot: colours at the upper joint, the wrist and the fetlock.
static func sock(a:Color,b:Color,c:Color)->Callable:
	return func(_u,i,_p):return a if i<2 else (a.lerp(b,(i-1)/3.) if i<4 else b.lerp(c,(i-4)/2.))

# The head a little larger than life, or it could not be read from so far above.
func larger(from:int,k:float):
	var c=form.joints[Limbs.HEAD]
	for i in range(from,points.size()):points[i]=c+(points[i]-c)*k
	for e in 2:form.joints[Limbs.EAR+e]=c+(form.joints[Limbs.EAR+e]-c)*k
	form.mouth=c+(form.mouth-c)*k
	form.eye[0]=c.y+(form.eye[0]-c.y)*k
	form.eye[1]=-(c.z+(-form.eye[1]-c.z)*k)
	form.eye[2]*=k
	form.eye[3]*=k

func belly(rings:Array):
	for r in rings:
		var a=clampi(roundi(r[0]),0,5)
		for s in [-1.,1.]:
			form.touch.append([SPINE[a],Vector3(s*r[3]*.95,r[1],-r[2]),.0])
			form.touch.append([SPINE[a],Vector3(s*r[3]*.6,r[1]+r[4]*.75,-r[2]),.0])
		form.touch.append([SPINE[a],Vector3(0,r[1]-r[5],-r[2]),0.])

func mesh()->ArrayMesh:
	for i in normals.size():normals[i]=normals[i].normalized() if normals[i].length()>1e-9 else Vector3.UP
	var a=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=points
	a[Mesh.ARRAY_NORMAL]=normals
	a[Mesh.ARRAY_COLOR]=colors
	a[Mesh.ARRAY_TEX_UV]=bones
	a[Mesh.ARRAY_TEX_UV2]=more
	a[Mesh.ARRAY_INDEX]=index
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m

# {"mesh","form"}: the skin, and what life/limbs.gd needs to move it.
static func body(what:String,male:bool)->Dictionary:
	var b=new()
	b.call(what if what!="partridge" else "duck",male) if what!="partridge" else b.partridge(male)
	b.form.name=what+("1" if male else "0")
	return {"mesh":b.mesh(),"form":b.form}

# --- Hoofed ------------------------------------------------------------------------------

const KNEEL:=[[-1.05,1.42,-1.62,-1.5],[1.25,-1.25,1.5,1.45]]
const LIMP:=[[-.35,.45,.1,-.35],[.1,-.35,.05,-.3]]

func deer(male:bool):
	frame({"hip":.98,"pelvis":[1.05,-.34],"loin":[1.05,-.04],"chest":[1.04,.22],"neck":[1.1,.46],"nape":[1.33,.62],"head":[1.53,.72],"mouth":[1.40,1.1],"ear":[1.62,.72,.045],
		"tail":[[1.16,-.63],[1.1,-.68],[1.03,-.71]],"fore":[[.88,.49],[.72,.31],[.41,.34],[.11,.32],[0.,.39]],"hind":[[1.0,-.44],[.75,-.23],[.48,-.55],[.12,-.52],[0.,-.45]],"wide":[.105,.115],
		"eye":[1.585,.86,.056,.017],"coat":DAPPLE,"dip":[.75,.45,.1],"bow":.1,"lying":KNEEL,"dead":LIMP,"doze":.05,"hold":-.2,"swish":.7,
		"gaits":{"walk":{"neck":-.1},"trot":{"neck":.05,"lift":[.26,.2],"bob":.035},"run":{"neck":-.12,"arch":.12,"bob":.075,"pitch":.13,"lift":[.42,.34],"down":.2,"tail":-.9,"ear":-.3}}})
	var under=Color("e2c79a")
	var side=Color("c98a50")
	var back=Color("9c6236")
	var pale=Color("f3e6c8")
	var n1=1.22 if male else 1.
	var hide=coat(under,side,back)
	var rump=func(u,i,p):return pale if i<2 and u<.75 else hide.call(u,i,p)
	var trunk=[[0,1.08,-.69,.05,.05,.07],[0,1.06,-.64,.125,.13,.16],[0,1.04,-.5,.168,.18,.2],[.4,1.03,-.28,.172,.175,.2],[1,1.02,-.04,.188,.185,.225],[1.7,1.01,.2,.186,.2,.25],[2,1.02,.37,.162,.225,.25],[2.25,1.06,.49,.12,.18,.2]]
	loft(trunk,SPINE,rump,FUR,11)
	belly(trunk)
	var mane=Color("6b4128")
	var throat=coat(mane if male else under,side if not male else Color("a86d3f"),back)
	loft([[2.2,1.06,.45,.115,.15,.18],[2.6,1.16,.56,.09*n1,.13,.15*n1],[3.1,1.28,.64,.07*n1,.1,.115*n1],[3.6,1.4,.7,.058*n1,.08,.09*n1],[4.3,1.52,.745,.052,.07,.075],[5,1.6,.77,.045,.05,.05]],SPINE,throat,FUR,9)
	var n=points.size()
	var muzzle=Color("4a3022")
	loft([[5,1.60,.70,.036,.035,.04],[5,1.615,.77,.056,.045,.062],[5,1.595,.86,.058,.045,.066],[5,1.545,.96,.042,.034,.05],[5,1.495,1.05,.034,.028,.036],[5,1.468,1.10,.027,.022,.024]],SPINE,func(u,i,p):return muzzle if i==5 else (pale if u<-.4 and i>1 else (side.lerp(back,.5) if u>.3 else side)),FUR,8)
	form.eye=[1.605,.875,.058,.018]
	horn([at([1.475,1.095]),at([1.47,1.118])],.024,.02,Color("1d1614"),Limbs.HEAD,SKIN,6)
	ears(Vector3(.12,.15,.05),.05,back.darkened(.15),Color("f0dcb8"))
	if male:
		var bone=Color("7d5f42")
		for s in [-1.,1.]:
			var f=func(x,h,a):return Vector3(x*s,h,-a)
			horn([f.call(.03,1.65,.76),f.call(.1,1.76,.68),f.call(.2,1.92,.62),f.call(.27,2.1,.66),f.call(.25,2.27,.78)],.034,.018,bone,Limbs.HEAD)
			horn([f.call(.05,1.69,.74),f.call(.085,1.73,.86),f.call(.09,1.82,.95)],.026,.013,bone,Limbs.HEAD,HORN,4)
			horn([f.call(.15,1.85,.65),f.call(.2,1.88,.77),f.call(.2,1.97,.85)],.026,.013,bone,Limbs.HEAD,HORN,4)
			horn([f.call(.265,2.09,.66),f.call(.33,2.2,.6),f.call(.34,2.29,.6)],.024,.013,bone,Limbs.HEAD,HORN,4)
	larger(n,1.14)
	tail([[.4,1.17,-.62,.035,.03,.03],[1.,1.12,-.69,.04,.025,.035],[2,1.04,-.73,.032,.02,.03],[3,.97,-.735,.01,.01,.01]],func(u,_i,_p):return pale if u<0. else Color("7a4a2a"))
	for k in 2:limb(k,[1.12,.36],[[.045,.13,.13],[.062,.1,.11],[.058,.07,.075],[.038,.044,.046],[.031,.034,.03],[.021,.023,.022],[.026,.026,.03],[.027,.036,.032]],sock(side,Color("a87245"),Color("8a5c3a")),Color("2a211d"))
	for k in [2,3]:limb(k,[1.1,-.46],[[.05,.17,.15],[.075,.17,.15],[.066,.1,.13],[.044,.06,.062],[.031,.033,.042],[.024,.026,.026],[.027,.027,.031],[.027,.036,.032]],sock(side,Color("a87245"),Color("8a5c3a")),Color("2a211d"))

func goat(male:bool):
	frame({"hip":.6,"pelvis":[.68,-.22],"loin":[.68,-.02],"chest":[.67,.16],"neck":[.72,.32],"nape":[.87,.43],"head":[1.0,.49],"mouth":[.895,.75],"ear":[1.045,.5,.045],
		"tail":[[.78,-.41],[.83,-.46],[.87,-.48]],"fore":[[.56,.33],[.45,.21],[.26,.23],[.075,.215],[0.,.255]],"hind":[[.62,-.29],[.47,-.15],[.3,-.35],[.08,-.33],[0.,-.285]],"wide":[.09,.095],
		"eye":[1.04,.6,.043,.014],"coat":HAIR,"dip":[.8,.45,.05],"bow":.1,"lying":KNEEL,"dead":LIMP,"swish":.9,"hold":-.1,
		"gaits":{"walk":{"nod":.07},"run":{"arch":.12,"lift":[.36,.28],"bob":.06}}})
	var hair=Color("efe6d4")
	var ridge=Color("c4ac88")
	var hide=coat(hair.darkened(.18),hair,ridge)
	var trunk=[[0,.72,-.44,.04,.04,.05],[0,.71,-.4,.1,.09,.11],[0,.69,-.3,.128,.115,.14],[.6,.67,-.12,.145,.12,.18],[1.4,.665,.06,.15,.125,.19],[2,.675,.2,.13,.14,.17],[2.25,.71,.31,.095,.115,.13]]
	loft(trunk,SPINE,hide,FUR,10,.05)
	belly(trunk)
	loft([[2.2,.71,.27,.09,.1,.13],[2.6,.78,.36,.07,.09,.105],[3.2,.86,.42,.056,.07,.085],[4,.96,.47,.047,.055,.062],[5,1.04,.49,.038,.04,.04]],SPINE,hide,FUR,8,.05)
	# Long hair hanging from the flanks.
	for s in [-1.,1.]:
		for i in 9:
			var a=-.32+.075*i
			var top=Vector3(s*.128,.66,-a)
			leaf([top+Vector3(0,0,.05),top+Vector3(0,0,-.05),Vector3(s*.135,.45-.05*toss(i*2.+s),-a+.01)],hair*(.8+.16*toss(i*5.1)),hair*.72,FUR,Limbs.LOIN if a<.05 else Limbs.CHEST)
	var n=points.size()
	loft([[5,1.03,.46,.03,.03,.035],[5,1.05,.51,.045,.036,.05],[5,1.035,.58,.046,.036,.052],[5,.985,.66,.034,.028,.04],[5,.935,.73,.027,.022,.028],[5,.918,.76,.02,.016,.018]],SPINE,func(u,i,_p):return Color("d8c2ae") if i>3 else (hair if u<.4 else ridge),FUR,8)
	form.eye=[1.045,.59,.046,.013]
	ears(Vector3(.12,-.05,.01),.04,ridge.darkened(.15),Color("e3b9a4"))
	leaf([at([.9,.68]),at([.905,.73]),at([.75,.7])],ridge,hair,FUR,Limbs.HEAD)
	var long=1.55 if male else 1.
	for s in [-1.,1.]:
		var p=Vector3(s*.022,1.08,-.53)
		var line=[p]
		for i in 4:
			p+=Vector3(s*.012*long*(1.+i*.5),(.075-.028*i)*long,(.02+.022*i)*long)
			line.append(p)
		horn(line,.026*(1.2 if male else 1.),.012,Color("6d5a47"),Limbs.HEAD)
	larger(n,1.16)
	tail([[.4,.77,-.41,.025,.02,.02],[1,.83,-.46,.028,.016,.02],[2,.88,-.47,.022,.014,.016],[3,.91,-.455,.006,.006,.006]],plain(hair))
	for k in 2:limb(k,[.76,.24],[[.03,.08,.08],[.045,.065,.075],[.04,.048,.055],[.029,.032,.034],[.024,.026,.023],[.017,.018,.017],[.021,.021,.023],[.022,.028,.026]],sock(hair,ridge,ridge.darkened(.2)),Color("2a221e"))
	for k in [2,3]:limb(k,[.74,-.3],[[.035,.1,.1],[.055,.1,.1],[.047,.065,.085],[.032,.04,.043],[.023,.024,.031],[.018,.019,.019],[.021,.021,.024],[.022,.028,.026]],sock(hair,ridge,ridge.darkened(.2)),Color("2a221e"))
	if not male:loft([[.5,.55,-.2,.05,.05,.05],[.5,.49,-.21,.055,.05,.05],[.5,.44,-.22,.03,.03,.03]],SPINE,plain(Color("e2b5a0")),SKIN,6)

func sheep(male:bool):
	frame({"hip":.52,"pelvis":[.62,-.22],"loin":[.63,-.02],"chest":[.62,.17],"neck":[.67,.34],"nape":[.76,.43],"head":[.86,.5],"mouth":[.745,.74],"ear":[.885,.53,.05],
		"tail":[[.68,-.44],[.6,-.48],[.52,-.49]],"fore":[[.5,.3],[.41,.2],[.23,.215],[.07,.2],[0.,.24]],"hind":[[.56,-.28],[.43,-.15],[.27,-.33],[.075,-.31],[0.,-.265]],"wide":[.095,.1],
		"eye":[.875,.62,.045,.014],"coat":FLEECE,"dip":[.85,.4,.0],"bow":.08,"lying":KNEEL,"dead":LIMP,"swish":.3,"gaits":{"walk":{"nod":.06},"run":{"arch":.06,"bob":.05}}})
	var wool=Color("f0e3c6")
	var face_=Color("4d3d35")
	var hide=coat(wool.darkened(.22),wool,wool.lightened(.2),-.6,.5)
	var trunk=[[0,.64,-.49,.07,.07,.08],[0,.64,-.44,.17,.16,.17],[0,.645,-.33,.225,.2,.215],[.5,.64,-.17,.245,.205,.235],[1,.635,0.,.25,.205,.24],[1.6,.635,.16,.235,.205,.23],[2,.65,.29,.19,.19,.2],[2.3,.68,.38,.13,.14,.15]]
	loft(trunk,SPINE,hide,WOOL,13,.075)
	belly(trunk)
	loft([[2.2,.68,.33,.13,.13,.15],[2.7,.73,.41,.105,.11,.125],[3.4,.79,.46,.08,.085,.1],[4.2,.85,.495,.06,.06,.07],[5,.9,.5,.04,.04,.04]],SPINE,hide,WOOL,9,.09)
	var n=points.size()
	loft([[5,.89,.47,.04,.04,.05],[5,.9,.53,.053,.042,.06],[5,.88,.6,.052,.04,.058],[5,.825,.68,.036,.03,.044],[5,.775,.745,.03,.025,.03],[5,.76,.77,.022,.018,.02]],SPINE,func(u,i,_p):return face_ if i<4 else face_.lightened(.16),FUR,8)
	loft([[5,.925,.47,.045,.03,.03],[5,.95,.52,.055,.035,.035],[5,.935,.57,.03,.02,.02]],SPINE,plain(wool),WOOL,7,.1)
	form.eye=[.885,.61,.052,.013]
	ears(Vector3(.14,-.01,.01),.045,face_,Color("9a7a6a"))
	if male:
		for s in [-1.,1.]:
			var line=[]
			for i in 8:
				var a=i*.82
				line.append(Vector3(s*(.045+.014*i),.905+.095*cos(a),-.5+.1*sin(a)))
			horn(line,.04,.016,Color("b89a68"),Limbs.HEAD,HORN,6)
	larger(n,1.14)
	tail([[.4,.69,-.46,.05,.04,.04],[1,.62,-.51,.05,.04,.04],[2,.53,-.52,.042,.03,.035],[3,.45,-.515,.015,.015,.015]],plain(wool.darkened(.08)),7,WOOL,.1)
	for k in 2:limb(k,[.66,.2],[[.03,.08,.08],[.05,.07,.075],[.045,.05,.055],[.03,.033,.034],[.025,.027,.024],[.018,.019,.018],[.022,.022,.024],[.023,.029,.027]],func(_u,i,_p):return wool.darkened(.12) if i<3 else face_,Color("241c19"))
	for k in [2,3]:limb(k,[.66,-.28],[[.04,.1,.1],[.065,.1,.1],[.06,.07,.085],[.036,.044,.046],[.025,.026,.032],[.019,.02,.02],[.022,.022,.025],[.023,.029,.027]],func(_u,i,_p):return wool.darkened(.12) if i<3 else face_,Color("241c19"))

func cow(male:bool):
	var stout=1.1 if male else 1.
	frame({"hip":1.08,"pelvis":[1.16,-.48],"loin":[1.13,-.08],"chest":[1.1,.3],"neck":[1.14,.62],"nape":[1.23,.85],"head":[1.33,1.03],"mouth":[1.09,1.46],"ear":[1.4,1.05,.1],
		"tail":[[1.31,-.86],[1.05,-.93],[.75,-.95]],"fore":[[.94,.62],[.75,.42],[.42,.44],[.13,.42],[0.,.5]],"hind":[[1.14,-.58],[.8,-.34],[.5,-.71],[.14,-.68],[0.,-.6]],"wide":[.17,.19],
		"eye":[1.35,1.19,.1,.02],"coat":PATCHES,"dip":[.85,.45,-.05],"bow":.05,"lying":KNEEL,"dead":LIMP,"swish":1.1,"loll":.1,"wave":.16,
		"gaits":{"walk":{"nod":.06,"neck":-.1,"down":.66},"trot":{"down":.46,"neck":-.05},"run":{"down":.28,"bob":.035,"pitch":.07,"arch":.04,"tail":-.8}}})
	var white=Color("f5ecdc")
	var hide=plain(white)
	var trunk=[[0,1.2,-.9,.07,.08,.1],[0,1.18,-.84,.2,.16,.24],[0,1.15,-.68,.27,.2,.28],[.35,1.11,-.42,.29,.2,.32],[.8,1.06,-.12,.32*stout,.25,.38],[1.4,1.05,.16,.32*stout,.27*stout,.37],[1.9,1.06,.4,.27*stout,.3*stout,.35],[2.15,1.1,.58,.2*stout,.25*stout,.31],[2.4,1.13,.68,.15*stout,.2*stout,.24]]
	loft(trunk,SPINE,hide,FUR,12)
	belly(trunk)
	loft([[2.25,1.12,.55,.18*stout,.22*stout,.32],[2.7,1.17,.74,.13*stout,.18*stout,.26],[3.4,1.23,.89,.11*stout,.145*stout,.2],[4.3,1.31,1.01,.095,.12,.14],[5,1.38,1.05,.08,.08,.08]],SPINE,hide,FUR,10)
	var n=points.size()
	loft([[5,1.37,.98,.075,.06,.08],[5,1.385,1.06,.105,.07,.1],[5,1.35,1.17,.105,.07,.11],[5,1.26,1.28,.08,.058,.09],[5,1.17,1.39,.074,.05,.066],[5,1.13,1.45,.066,.045,.05],[5,1.115,1.47,.04,.03,.03]],SPINE,func(_u,i,_p):return Color("dba996") if i>4 else white,FUR,10)
	form.eye=[1.375,1.185,.105,.02]
	ears(Vector3(.21,.03,.04),.075,Color("40332e"),Color("dba793"))
	var ivory=Color("efe4c9")
	for s in [-1.,1.]:horn([Vector3(s*.07,1.44,-1.05),Vector3(s*.17,1.47,-1.06),Vector3(s*.235,1.53,-1.1),Vector3(s*.235,1.61,-1.14)],.034*stout,.016,ivory,Limbs.HEAD,HORN,6)
	larger(n,1.1)
	tail([[.4,1.32,-.85,.045,.04,.04],[1,1.24,-.92,.028,.024,.024],[1.6,1.0,-.95,.018,.018,.018],[2.3,.72,-.965,.016,.016,.016],[2.6,.62,-.965,.042,.04,.04],[3,.46,-.96,.03,.03,.03],[3,.4,-.955,.006,.006,.006]],func(_u,i,_p):return Color("4a3a33") if i>3 else white)
	for k in 2:limb(k,[1.26,.42],[[.06,.17,.17],[.09,.14,.16],[.085,.1,.11],[.062,.067,.07],[.056,.058,.05],[.038,.04,.038],[.047,.047,.052],[.052,.07,.06]],sock(white,white,white.darkened(.12)),Color("342923"))
	for k in [2,3]:limb(k,[1.22,-.62],[[.07,.2,.19],[.105,.21,.19],[.095,.13,.17],[.066,.08,.085],[.05,.05,.068],[.04,.042,.044],[.048,.048,.054],[.052,.07,.06]],sock(white,white,white.darkened(.12)),Color("342923"))
	if not male:
		loft([[.2,.86,-.42,.12,.12,.12],[.2,.74,-.44,.14,.13,.12],[.2,.64,-.45,.1,.1,.1],[.2,.6,-.45,.04,.04,.04]],SPINE,plain(Color("e9b9a6")),SKIN,8)
		for s in [-1.,1.]:
			for a in [-.5,-.4]:horn([Vector3(s*.055,.63,-a),Vector3(s*.055,.56,-a)],.018,.013,Color("d99c89"),Limbs.PELVIS,SKIN,4)

func boar(male:bool):
	frame({"hip":.52,"pelvis":[.58,-.24],"loin":[.6,.0],"chest":[.6,.22],"neck":[.6,.44],"nape":[.58,.56],"head":[.56,.66],"mouth":[.38,1.07],"ear":[.7,.63,.085],
		"tail":[[.64,-.56],[.55,-.62],[.45,-.63]],"fore":[[.46,.42],[.38,.27],[.21,.29],[.065,.28],[0.,.33]],"hind":[[.54,-.34],[.4,-.2],[.24,-.42],[.07,-.39],[0.,-.34]],"wide":[.105,.105],
		"eye":[.6,.78,.075,.012],"coat":BRISTLE,"dip":[.75,.4,.3],"bow":.07,"lying":[[-.9,1.5,1.5,1.5],KNEEL[1]],"dead":LIMP,"swish":1.2,"act":"toss",
		"gaits":{"walk":{"nod":.04,"down":.6},"trot":{"bob":.03,"tail":-1.4},"run":{"arch":.1,"bob":.055,"pitch":.11,"tail":-1.6,"neck":-.05}}})
	var flank=Color("7a614d")
	var back=Color("4a3a31")
	var hide=coat(Color("6a5444"),flank,back,-.5,.55)
	var trunk=[[0,.6,-.6,.05,.05,.06],[0,.59,-.55,.12,.11,.13],[0,.58,-.42,.165,.16,.17],[.4,.59,-.22,.18,.19,.2],[1,.6,.02,.195,.23,.225],[1.6,.605,.22,.2,.26,.235],[2,.605,.38,.185,.255,.225],[2.4,.6,.5,.155,.2,.19]]
	loft(trunk,SPINE,hide,FUR,11,.03)
	belly(trunk)
	var n=points.size()
	# Neck and head are one wedge, down to the snout.
	loft([[2.5,.6,.46,.16,.21,.2],[3.5,.61,.56,.135,.16,.17],[5,.6,.66,.118,.12,.14],[5,.575,.77,.088,.085,.11],[5,.515,.88,.056,.055,.072],[5,.46,1.0,.046,.044,.05],[5,.43,1.09,.05,.048,.05]],SPINE,func(u,i,p):return hide.call(u,i,p).lerp(Color("c0a68c"),smoothstep(.8,.98,-p.z)*.9),FUR,10,.02)
	horn([at([.43,1.08]),at([.425,1.105])],.052,.048,Color("d39c88"),Limbs.HEAD,SKIN,8)
	form.eye=[.625,.77,.09,.013]
	ears(Vector3(.05,.2,.03),.075,back,Color("a58570"),.4)
	if male:
		for s in [-1.,1.]:horn([Vector3(s*.045,.42,-.96),Vector3(s*.085,.47,-1.01),Vector3(s*.095,.56,-.98)],.022,.012,Color("f3ebd6"),Limbs.HEAD,HORN,5)
	var line=[]
	for i in 15:
		var a=.6-.075*i
		line.append(Vector3(0,.6+lerpf(.25,.17,smoothstep(.3,-.4,a))-(.05 if a>.52 else 0.),-a))
	crest(line,.11,.6,back.darkened(.25),func(p):return Limbs.NECK if p.z<-.46 else (Limbs.CHEST if p.z<-.14 else (Limbs.LOIN if p.z<.18 else Limbs.PELVIS)))
	tail([[.4,.65,-.56,.018,.018,.018],[1,.57,-.625,.013,.013,.013],[2,.46,-.64,.011,.011,.011],[2.6,.42,-.64,.024,.022,.022],[3,.34,-.635,.005,.005,.005]],plain(back))
	var dark=Color("40322b")
	for k in 2:limb(k,[.72,.3],[[.05,.11,.11],[.07,.095,.1],[.06,.068,.075],[.042,.045,.046],[.032,.034,.03],[.024,.026,.024],[.028,.028,.031],[.027,.036,.032]],sock(flank,dark,dark),Color("1c1613"))
	for k in [2,3]:limb(k,[.64,-.36],[[.055,.13,.12],[.075,.13,.12],[.062,.08,.1],[.042,.05,.052],[.03,.031,.04],[.025,.027,.026],[.028,.028,.031],[.027,.036,.032]],sock(flank,dark,dark),Color("1c1613"))

# --- Paws --------------------------------------------------------------------------------

const SPHINX:=[[-.95,1.5,1.5,1.52],[1.3,-1.2,1.45,1.5]]

# Wolf, fox and dog are built alike; what sets them apart are the measures and the coat.
func canine(k:float,m:Dictionary):
	var s=func(l):return l.map(func(v):return v*k)
	var up=m.get("up",0.)
	frame({"hip":.6*k,"pelvis":s.call([.67,-.24]),"loin":s.call([.68,-.02]),"chest":s.call([.67,.18]),"neck":s.call([.72,.35]),"nape":s.call([.79+up*.5,.46]),"head":s.call([.85+up,.55]),"mouth":s.call([.755+up,.83+.1*m.snout]),"ear":s.call([.93+up,.56,.055]),
		"tail":m.tail,"fore":[s.call([.56,.38]),s.call([.47,.25]),s.call([.24,.27]),s.call([.055,.25]),s.call([0.,.32])],"hind":[s.call([.62,-.31]),s.call([.46,-.16]),s.call([.25,-.41]),s.call([.05,-.37]),s.call([0.,-.29])],"wide":s.call([.075,.08]),
		"eye":s.call([.885+up,.665,.05,.013]),"coat":m.coat,"hoofed":false,"dip":[.75,.45,.15],"bow":.12,"lying":SPHINX,"dead":[[-.3,.3,.15,-.1],[.15,-.4,.1,-.2]],"doze":-.25,"swish":m.get("swish",.35),"act":m.act,"wave":.16,
		"gaits":{"walk":{"neck":-.18,"nod":.03,"wind":.05,"down":.6,"curl":.9,"lift":[.13,.1]},"trot":{"neck":-.15,"wind":.05,"bob":.022,"curl":1.,"tail":.0},"run":{"neck":-.28,"arch":.34,"bob":.06,"pitch":.06,"slide":.28,"lift":[.3,.26],"down":.2,"curl":1.1,"tail":m.get("stream",-.9),"ear":-.7}}})
	var deep=m.get("deep",1.)
	var rug=m.get("rug",.05)
	var trunk=[[0,.67,-.44,.04,.05,.05],[0,.67,-.39,.085,.085,.095],[0,.67,-.28,.105,.1,.115],[.6,.675,-.12,.1*deep,.095*deep,.115*deep],[1.2,.67,.05,.112*deep,.1*deep,.155*deep],[1.8,.665,.2,.125*deep,.115*deep,.185*deep],[2.1,.685,.31,.112*deep,.115*deep,.165*deep],[2.4,.715,.39,.09,.095,.13]].map(func(r):return [r[0],r[1]*k,r[2]*k,r[3]*k,r[4]*k,r[5]*k])
	loft(trunk,SPINE,m.hide,FUR,10,rug)
	belly(trunk)
	var f=m.ruff
	loft([[2.2,.70,.33,.1*f,.11*f,.145*f],[2.8,.755+up*.3,.43,.092*f,.1*f,.125*f],[3.6,.81+up*.6,.5,.08*f,.085*f,.1*f],[4.4,.86+up,.56,.066,.066,.075],[5,.88+up,.59,.05,.05,.05]].map(func(r):return [r[0],r[1]*k,r[2]*k,r[3]*k,r[4]*k,r[5]*k]),SPINE,m.neck_,FUR,9,rug*1.4)
	var n=points.size()
	var q=m.snout
	loft([[5,.87+up,.51,.05,.05,.055],[5,.89+up,.57,.078*m.get("cheek",1.),.06,.075],[5,.875+up,.655,.07*m.get("cheek",1.),.055,.07],[5,.835+up,.72,.04,.036,.045],[5,.81+up,.72+.075*q,.032,.028,.034],[5,.795+up,.72+.15*q,.025,.022,.024]].map(func(r):return [r[0],r[1]*k,r[2]*k,r[3]*k,r[4]*k,r[5]*k]),SPINE,m.face_,FUR,8)
	form.eye=[(.888+up)*k,.672*k,.056*k,.0115*k]
	horn([at([(.808+up)*k,(.72+.14*q)*k]),at([(.803+up)*k,(.735+.15*q)*k])],.017*k,.014*k,Color("17120f"),Limbs.HEAD,SKIN,5)
	ears(m.ear_*k,m.get("lobe",.036)*k,m.tips,m.get("pink",Color("d3b49a")),.4)
	larger(n,m.get("skull",1.16))
	var t=m.tail
	tail(m.brush,m.tuft,8,FUR,m.get("fluff",.1))
	var g=m.get("leg",1.)
	var fat=func(l):return l.map(func(r):return r.map(func(v):return v*k*g))
	for i in 2:limb(i,s.call([.76,.27]),fat.call([[.035,.085,.09],[.052,.075,.085],[.045,.052,.058],[.032,.035,.037],[.026,.029,.028],[.023,.025,.025],[.027,.028,.03],[.032,.055,.03]]),m.legs_,m.paw)
	for i in [2,3]:limb(i,s.call([.7,-.3]),fat.call([[.04,.11,.1],[.058,.11,.1],[.05,.07,.085],[.034,.042,.046],[.024,.025,.036],[.022,.024,.026],[.026,.027,.03],[.031,.055,.03]]),m.legs_,m.paw)

func wolf(_male:bool):
	var pale=Color("ddd2ba")
	var grey=Color("a89f90")
	var dark=Color("5c5752")
	var k=1.1
	canine(k,{"hide":coat(pale,grey,dark,-.5,.45),"neck_":coat(pale,Color("b1a794"),dark,-.35,.55),"face_":func(u,i,_p):return pale if u<.05 or i>3 and u<.5 else Color("7d7368"),"coat":GRIZZLE,"ruff":1.14,"snout":.62,"cheek":1.12,"up":.05,"lobe":.05,"ear_":Vector3(.02,.125,.012),"tips":Color("4a433e"),"act":"howl","rug":.07,"skull":1.3,
		"tail":[[.72*k,-.42*k],[.6*k,-.53*k],[.45*k,-.6*k]],"brush":[[.4,.72*k,-.41*k,.035,.035,.035],[1,.65*k,-.5*k,.055,.05,.055],[1.7,.54*k,-.575*k,.065,.06,.065],[2.5,.42*k,-.615*k,.055,.05,.055],[3,.32*k,-.625*k,.012,.012,.012]],"tuft":func(u,i,_p):return dark if i>3 or u>.4 else grey,
		"legs_":sock(grey,pale.darkened(.1),pale),"paw":pale.darkened(.2),"leg":1.1})

func fox(_male:bool):
	var white=Color("f6ecda")
	var rust=Color("d98f4c")
	var dark=Color("bd7434")
	var black=Color("33261f")
	var k=.64
	canine(k,{"hide":coat(white,rust,dark,-.75,.6),"neck_":coat(white,rust,dark,-.3,.6),"face_":func(u,_i,_p):return white if u<-.05 else rust,"coat":GRIZZLE,"ruff":1.05,"snout":.8,"cheek":1.15,"up":.03,"ear_":Vector3(.035,.15,.012),"lobe":.06,"tips":black,"act":"bite","skull":1.4,"rug":.05,"leg":.95,"stream":-1.0,"swish":.25,
		"tail":[[.7*k,-.42*k],[.6*k,-.6*k],[.5*k,-.82*k]],"brush":[[.4,.7*k,-.41*k,.022,.022,.022],[1,.65*k,-.52*k,.04,.038,.04],[1.8,.56*k,-.72*k,.056,.05,.055],[2.4,.49*k,-.92*k,.05,.045,.05],[2.8,.455*k,-1.04*k,.034,.03,.034],[3,.44*k,-1.13*k,.006,.006,.006]],"tuft":func(_u,i,_p):return white if i>3 else rust,
		"legs_":func(_u,i,_p):return rust if i<3 else black,"paw":black})

# A shepherd's dog gone wild: pale coat, black mask, a tail curled over the back.
func dog(_male:bool):
	var pale=Color("f4e8ce")
	var sand=Color("e2c797")
	var k=1.0
	canine(k,{"hide":coat(pale,sand,Color("c9a873"),-.5,.6),"neck_":coat(pale,sand,Color("c9a873")),"face_":func(_u,i,_p):return Color("35291f") if i>3 else (Color("8a6f50") if i==3 else sand),"coat":PLAIN,"ruff":1.16,"snout":.62,"cheek":1.15,"up":-.015,"deep":1.04,"ear_":Vector3(.055,-.045,-.03),"lobe":.034,"tips":Color("4a3a2e"),"act":"sit","leg":1.15,"skull":1.3,"swish":.5,"stream":-.3,
		"tail":[[.74,-.42],[.88,-.49],[.99,-.45]],"brush":[[.4,.73,-.41,.034,.034,.034],[1,.82,-.48,.04,.036,.036],[2,.94,-.49,.044,.036,.04],[2.6,1.0,-.42,.038,.03,.036],[3,.98,-.33,.01,.01,.01]],"tuft":func(u,_i,_p):return pale if u<0. else sand,
		"legs_":sock(sand,pale,pale),"paw":pale.darkened(.15)})

func cat(_male:bool):
	var pale=Color("f7efe2")
	var fur=Color("dccaae")
	frame({"hip":.2,"pelvis":[.235,-.08],"loin":[.24,.0],"chest":[.235,.075],"neck":[.25,.135],"nape":[.275,.165],"head":[.305,.19],"mouth":[.28,.27],"ear":[.345,.195,.026],
		"tail":[[.25,-.155],[.29,-.21],[.36,-.24]],"fore":[[.195,.135],[.165,.09],[.085,.097],[.02,.09],[0.,.118]],"hind":[[.215,-.105],[.16,-.05],[.09,-.145],[.018,-.128],[0.,-.096]],"wide":[.032,.035],
		"eye":[.318,.235,.02,.006],"coat":TABBY,"hoofed":false,"dip":[.7,.4,.2],"bow":.1,"lying":SPHINX,"dead":[[-.3,.3,.15,-.1],[.15,-.4,.1,-.2]],"doze":-.1,"swish":.9,"wave":.25,"act":"sit",
		"gaits":{"walk":{"neck":-.15,"wind":.07,"nod":.02,"down":.62,"curl":1.,"lift":[.14,.12],"slide":.24,"tail":-.35},"trot":{"wind":.06,"curl":1.},"run":{"neck":-.3,"arch":.42,"bob":.09,"pitch":.07,"slide":.3,"lift":[.32,.28],"down":.18,"curl":1.1,"tail":-.6,"ear":-.7}}})
	var hide=coat(pale,fur,fur.darkened(.08),-.6,.6)
	var trunk=[[0,.235,-.165,.015,.018,.018],[0,.235,-.14,.036,.036,.04],[0,.233,-.095,.046,.042,.05],[.7,.236,-.03,.046,.04,.052],[1.4,.235,.035,.047,.04,.054],[2,.24,.09,.044,.042,.053],[2.4,.25,.13,.034,.034,.042]]
	loft(trunk,SPINE,hide,FUR,9)
	belly(trunk)
	loft([[2.3,.25,.115,.034,.036,.044],[3.2,.272,.155,.03,.032,.036],[5,.3,.185,.026,.026,.028]],SPINE,hide,FUR,8)
	var n=points.size()
	loft([[5,.312,.165,.022,.022,.022],[5,.318,.185,.038,.03,.032],[5,.315,.215,.04,.03,.033],[5,.305,.24,.026,.02,.024],[5,.298,.257,.014,.011,.012]],SPINE,func(u,i,_p):return pale if u<-.2 or i>2 else fur,FUR,8)
	form.eye=[.32,.233,.017,.0062]
	horn([at([.302,.254]),at([.301,.262])],.006,.005,Color("c98372"),Limbs.HEAD,SKIN,4)
	ears(Vector3(.008,.036,.002),.015,fur.darkened(.2),Color("e3b3a0"),.3)
	larger(n,1.26)
	tail([[.4,.245,-.155,.014,.014,.014],[1,.27,-.2,.014,.013,.013],[2,.335,-.235,.014,.013,.013],[2.6,.395,-.235,.014,.013,.013],[3,.43,-.215,.005,.005,.005]],plain(fur),6)
	for k in 2:limb(k,[.255,.1],[[.013,.03,.032],[.021,.028,.031],[.018,.02,.021],[.014,.015,.015],[.012,.013,.012],[.011,.012,.012],[.012,.013,.013],[.0145,.023,.013]],sock(fur,fur,pale),pale)
	for k in [2,3]:limb(k,[.245,-.1],[[.015,.042,.038],[.023,.042,.038],[.02,.028,.032],[.015,.018,.018],[.011,.012,.015],[.011,.012,.013],[.012,.013,.013],[.0145,.024,.013]],sock(fur,fur,pale),pale)

func bear(_male:bool):
	frame({"hip":.78,"pelvis":[.86,-.36],"loin":[.9,-.02],"chest":[.92,.28],"neck":[.92,.6],"nape":[.9,.74],"head":[.9,.86],"mouth":[.74,1.23],"ear":[1.05,.86,.125],
		"tail":[[.9,-.74],[.85,-.79],[.8,-.8]],"fore":[[.72,.55],[.56,.37],[.28,.39],[.075,.36],[0.,.47]],"hind":[[.78,-.44],[.52,-.26],[.22,-.52],[.07,-.5],[0.,-.32]],"wide":[.19,.2],
		"eye":[.95,1.03,.08,.016],"coat":GRIZZLE,"hoofed":false,"dip":[.7,.45,.2],"bow":.05,"lying":SPHINX,"dead":[[-.3,.3,.15,-.1],[.15,-.4,.1,-.2]],"swish":.1,"act":"rear","loll":.05,
		"gaits":{"walk":{"beat":[.16,.66,0.,.5],"neck":-.18,"nod":.07,"down":.66,"sway":.055,"wind":.08,"roll":.6,"curl":.8,"lift":[.14,.08],"slide":.24},"trot":{"sway":.04,"wind":.06,"bob":.03,"down":.46},"run":{"neck":-.1,"arch":.22,"bob":.07,"pitch":.12,"down":.24,"slide":.3,"curl":.9}}})
	var under=Color("7a563a")
	var flank=Color("99704a")
	var hump=Color("c39a68")
	var hide=func(u,_i,p):return under.lerp(flank,smoothstep(-.8,-.1,u)).lerp(hump,smoothstep(.2,.85,u)*smoothstep(-.35,.35,-p.z))
	var trunk=[[0,.84,-.8,.1,.1,.12],[0,.85,-.74,.23,.2,.25],[0,.86,-.56,.32,.26,.33],[.5,.87,-.28,.345,.27,.37],[1,.885,.02,.35,.29,.38],[1.6,.91,.26,.345,.34,.38],[2,.93,.44,.31,.36,.34],[2.4,.92,.6,.24,.28,.28]]
	loft(trunk,SPINE,hide,FUR,12,.045)
	belly(trunk)
	loft([[2.3,.92,.54,.25,.28,.28],[3.,.915,.7,.205,.21,.23],[4,.91,.82,.17,.165,.185],[5,.93,.92,.13,.12,.13]],SPINE,hide,FUR,10,.06)
	var n=points.size()
	loft([[5,.94,.78,.11,.11,.11],[5,.95,.87,.158,.12,.14],[5,.94,.97,.15,.105,.13],[5,.885,1.07,.092,.07,.085],[5,.835,1.17,.072,.05,.062],[5,.81,1.235,.054,.04,.044]],SPINE,func(_u,i,_p):return Color("cfae80") if i>2 else flank.lerp(hump,.35),FUR,10,.02)
	form.eye=[.965,1.035,.088,.0145]
	horn([at([.838,1.225]),at([.83,1.255])],.036,.03,Color("1a1411"),Limbs.HEAD,SKIN,6)
	for e in 2:
		var s=-1. if e==0 else 1.
		horn([form.joints[Limbs.EAR+e],form.joints[Limbs.EAR+e]+Vector3(s*.022,.075,.0)],.052,.034,under.darkened(.1),Limbs.EAR+e,FUR,7)
	larger(n,1.08)
	tail([[.4,.93,-.74,.05,.04,.04],[1,.88,-.81,.045,.04,.04],[2,.82,-.82,.02,.02,.02]],plain(under))
	var dark=Color("7a583c")
	for k in 2:
		limb(k,[1.06,.4],[[.1,.18,.18],[.13,.16,.17],[.112,.12,.13],[.088,.092,.1],[.078,.082,.084],[.074,.078,.08],[.078,.082,.082],[.085,.13,.075]],sock(flank,dark,dark.darkened(.15)),dark.darkened(.25))
	for k in [2,3]:limb(k,[.96,-.46],[[.11,.22,.2],[.14,.22,.2],[.12,.15,.17],[.09,.1,.105],[.074,.076,.086],[.074,.078,.084],[.074,.08,.09],[.078,.13,.08]],sock(flank,dark,dark.darkened(.1)),dark.darkened(.2))

func rabbit(_male:bool):
	frame({"hip":.13,"pelvis":[.165,-.07],"loin":[.175,.0],"chest":[.16,.065],"neck":[.175,.115],"nape":[.195,.135],"head":[.215,.15],"mouth":[.18,.225],"ear":[.25,.145,.018],
		"tail":[[.17,-.165],[.18,-.185],[.19,-.2]],"fore":[[.12,.1],[.095,.07],[.05,.078],[.014,.074],[0.,.095]],"hind":[[.13,-.09],[.105,-.01],[.035,-.13],[.016,-.1],[0.,-.015]],"wide":[.03,.045],
		"eye":[.22,.19,.026,.006],"coat":GRIZZLE,"hoofed":false,"dip":[.6,.4,.3],"bow":.1,"lying":[[-.9,1.4,1.4,1.5],[1.35,-1.35,1.45,1.5]],"dead":[[-.3,.3,.15,-.1],[.1,-.5,-.2,-.3]],"swish":0.,"doze":-.1,"loll":.03,"splay":[.05,.1],"act":"alert",
		"gaits":{"walk":{"beat":[.5,.56,.02,0.],"down":.4,"leap":true,"bob":.09,"high":.45,"arch":.22,"gather":.95,"pitch":.13,"lift":[.25,.3],"roll":.9,"curl":.5,"slide":.1,"sway":0.,"nod":0.},"trot":{"beat":[.5,.57,.03,0.],"down":.26,"leap":true,"bob":.22,"high":.38,"arch":.32,"pitch":.2,"lift":[.45,.5],"roll":1.2,"curl":.6},"run":{"beat":[.5,.6,.04,0.],"down":.17,"leap":true,"bob":.38,"high":.34,"arch":.5,"pitch":.24,"lift":[.6,.6],"roll":1.3,"curl":.6,"neck":-.2,"ear":-.9}}})
	var under=Color("f0e3ca")
	var fur=Color("b89a74")
	var back=Color("8d7253")
	var hide=coat(under,fur,back,-.7,.5)
	var trunk=[[0,.15,-.175,.03,.03,.035],[0,.158,-.145,.07,.062,.075],[.2,.165,-.08,.086,.075,.09],[.9,.17,-.01,.08,.07,.085],[1.6,.165,.05,.064,.055,.07],[2,.165,.1,.048,.045,.055],[2.5,.175,.13,.035,.035,.04]]
	loft(trunk,SPINE,hide,FUR,10,.03)
	belly(trunk)
	loft([[2.4,.175,.115,.036,.038,.042],[4,.2,.145,.034,.034,.036],[5,.215,.16,.03,.03,.03]],SPINE,hide,FUR,8)
	var n=points.size()
	loft([[5,.22,.128,.024,.024,.026],[5,.225,.155,.037,.032,.036],[5,.217,.185,.036,.029,.034],[5,.203,.212,.025,.02,.024],[5,.196,.228,.014,.012,.013]],SPINE,func(u,i,_p):return under if u<-.3 or i==4 else fur,FUR,8)
	form.eye=[.226,.186,.0335,.0068]
	ears(Vector3(.022,.135,.035),.02,back,Color("e6bfa6"),.5)
	larger(n,1.22)
	tail([[.4,.165,-.165,.02,.02,.02],[1.5,.175,-.195,.034,.034,.034],[3,.185,-.215,.012,.012,.012]],plain(Color("fbf6ea")),7)
	for k in 2:limb(k,[.175,.085],[[.012,.028,.03],[.019,.025,.028],[.016,.018,.019],[.012,.013,.013],[.011,.012,.011],[.01,.011,.011],[.011,.012,.012],[.012,.018,.011]],sock(fur,fur,under),under)
	for k in [2,3]:limb(k,[.18,-.06],[[.02,.06,.055],[.032,.06,.055],[.028,.036,.045],[.02,.026,.026],[.013,.014,.018],[.013,.013,.016],[.014,.014,.02],[.0155,.04,.03]],sock(fur,fur,under),under)

# --- Birds -------------------------------------------------------------------------------

# trunk of a bird, its folded and its spread wings. w: reach of a wing, c: how broad it is.
func wings(w:float,c:float,over:Color,under:Color,tip:Color,extra=null):
	var y=form.fore[0][0]
	var a=form.fore[0][1]
	for s in 2:
		var d=-1. if s==0 else 1.
		var base=Limbs.LEG[s]
		var x=[form.fore[0][2],form.fore[1][2],form.fore[2][2],w]
		# Spread: arm, forearm, hand, each a blade with its feathers behind.
		var front=[a,a+.12*c,a+.02*c,a-.3*c]
		var rear=[a-c*.95,a-c*.95,a-c*.85,a-c*.5]
		for i in 3:
			var cols=[over,over,tip][i]
			var e=[Vector3(d*x[i],y+.004,-front[i]),Vector3(d*x[i+1],y+.004,-front[i+1]),Vector3(d*x[i+1],y,-rear[i+1]),Vector3(d*x[i],y,-rear[i])]
			if s==1:e.reverse()
			var bone=base+i
			var ids=e.map(func(p):return dot(p,cols,FEATHER,[bone],0.))
			face(ids[0],ids[2],ids[1]);face(ids[0],ids[3],ids[2])
			var ids2=e.map(func(p):return dot(p-Vector3(0,.006,0),under if i<2 else tip.lerp(under,.4),FEATHER,[bone],0.))
			face(ids2[0],ids2[1],ids2[2]);face(ids2[0],ids2[2],ids2[3])
			if extra!=null and i==1:
				var m=[e[2].lerp(e[1],.05),e[3].lerp(e[0],.05),e[3].lerp(e[0],.4),e[2].lerp(e[1],.4)].map(func(p):return dot(p+Vector3(0,.005,0),extra,FEATHER,[bone],0.))
				face(m[0],m[1],m[2]);face(m[0],m[2],m[3]);face(m[0],m[2],m[1]);face(m[0],m[3],m[2])
		# Folded against the flank.
		var f=form.side
		var chain=[base+3]
		loft([[0,f[0]+.0,f[1]+f[2]*.5,.006,f[3]*.3,f[3]*.4,d*f[4]*.86],[0,f[0],f[1]+f[2]*.25,.016*f[5],f[3]*.55,f[3]*.5,d*f[4]],[0,f[0]-.002,f[1]-f[2]*.15,.016*f[5],f[3]*.55,f[3]*.4,d*f[4]*.98],[0,f[0]+.004,f[1]-f[2]*.45,.009*f[5],f[3]*.3,f[3]*.2,d*f[4]*.72],[0,f[0]+.01,f[1]-f[2]*.72,.004,f[3]*.1,f[3]*.08,d*f[4]*.4]],chain,func(u,i,_p):return tip if i>2 else (over if u>-.3 else over.lerp(under,.45)),FEATHER,6)

func shanks(thigh:Color,skin:Color,r:Array,foot:float,web:=false):
	for k in [2,3]:
		var s=form.hind
		var base=Limbs.LEG[k]
		var x=(-1. if k==2 else 1.)*form.wide[1]
		var chain=[Limbs.PELVIS,base,base+1,base+2,base+3]
		loft([[.3,s[0][0],s[0][1],r[0]*.7,r[0]*1.2,r[0]*1.2,x*.9],[1.5,s[1][0],s[1][1],r[0]*.8,r[0]*1.1,r[0]*1.1,x],[2.4,lerpf(s[1][0],s[2][0],.7),lerpf(s[1][1],s[2][1],.7),r[1]*1.3,r[1]*1.4,r[1]*1.4,x]],chain,plain(thigh),FEATHER,6)
		horn([at(s[2],x),at(s[3],x)],r[1],r[1]*.9,skin,base+2,SKIN,4)
		horn([at(s[1],x).lerp(at(s[2],x),.6),at(s[2],x)],r[1]*1.1,r[1],skin,base+1,SKIN,4)
		var o=Vector3(x,.006,-s[3][1])
		if web:leaf([o,o+Vector3(-foot*.7,0,-foot),o+Vector3(0,0,-foot*1.15),o+Vector3(foot*.7,0,-foot)],skin,skin,SKIN,base+3)
		else:
			for a in [-.6,0.,.6,PI]:
				var d=Vector3(sin(a),0,-cos(a))*foot*(1. if a<3. else .5)
				horn([o,o+d],r[1]*.8,r[1]*.4,skin,base+3,SKIN,3)
		form.touch.append([base+3,Vector3(x,0,-s[4][1]),0.])
		form.touch.append([base+2,at(s[2],x),r[1]])

func hen(male:bool):
	var up=.05 if male else 0.
	frame({"bird":true,"hip":.2,"pelvis":[.27,-.05],"loin":[.27,0.],"chest":[.27,.05],"neck":[.31,.1],"nape":[.37+up*.6,.125],"head":[.425+up,.135],"mouth":[.415+up,.215],"ear":[.43+up,.13,.02],
		"tail":[[.33,-.13],[.4,-.19],[.46,-.24]],"fore":[[.3,.04,.07],[.3,.05,.16],[.3,.03,.25],[.3,.0,.08],[0.,0.]],"hind":[[.21,-.02],[.17,.035],[.09,-.03],[.012,-.0],[0.,.03]],"wide":[.05,.048],
		"side":[.275,-.01,.2,.1,.095,1.],"eye":[.435+up,.16,.018,.005],"coat":BARS if not male else PLAIN,"hoofed":false,"dip":[.9,.55,.1],"lying":[[0,0,0,0],[.9,-1.4,1.3,1.45]],"dead":[[0,0,0,0],[.1,-.3,-.1,.4]],"swish":.12,"wave":.06,"loll":0.,"splay":[0.,0.],
		"gaits":{"walk":{"beat":[0,0,0.,.5],"down":.62,"lift":[0,.22],"nod":0.,"sway":.05,"bob":.012,"curl":1.1},"trot":{"beat":[0,0,0.,.5],"down":.45,"lift":[0,.3],"sway":.09,"neck":-.35,"bob":.04,"curl":1.2},"run":{"beat":[0,0,0,.5]}}})
	var red=Color("d8392c")
	var body_=Color("e6c79c") if not male else Color("d79a62")
	var chest=Color("f3deb5") if not male else Color("2c2b2a")
	var neck_=body_.lightened(.15) if not male else Color("eda93c")
	var hide=coat(chest,body_,body_.darkened(.12),-.45,.6)
	var trunk=[[0,.315,-.15,.025,.03,.035],[0,.295,-.115,.066,.055,.065],[.5,.268,-.05,.098,.07,.09],[1,.258,.015,.105,.075,.1],[2,.27,.075,.088,.07,.085],[2.5,.295,.115,.055,.05,.055]]
	loft(trunk,SPINE,hide,FEATHER,10)
	belly(trunk)
	loft([[2.4,.29,.09,.062,.06,.07],[3,.335,.115,.045,.045,.05],[4,.385+up*.6,.13,.032,.032,.034],[5,.425+up,.137,.028,.024,.026]],SPINE,func(u,_i,_p):return neck_ if u>-.7 else chest,FEATHER,8)
	var n=points.size()
	loft([[5,.43+up,.112,.016,.016,.016],[5,.435+up,.135,.027,.024,.026],[5,.428+up,.162,.022,.018,.02],[5,.422+up,.178,.01,.009,.01]],SPINE,plain(neck_ if not male else Color("e58a34")),FEATHER,7)
	form.eye=[.436+up,.158,.0225,.0052]
	horn([at([.424+up,.17]),at([.415+up,.215])],.011,.003,Color("e9b63f"),Limbs.HEAD,HORN,4)
	var h=1.7 if male else 1.
	leaf([at([.45+up,.105]),at([.452+up+.028*h,.1]),at([.45+up+.018*h,.12]),at([.456+up+.036*h,.128]),at([.45+up+.02*h,.142]),at([.45+up+.03*h,.158]),at([.445+up,.17])],red,red,SKIN,Limbs.HEAD)
	for s in [-1.,1.]:leaf([at([.42+up,.17],s*.01),at([.42+up-.03*h,.158],s*.012),at([.418+up,.145],s*.012)],red,red.darkened(.15),SKIN,Limbs.HEAD)
	larger(n,1.22)
	var tailcol=Color("1e5a45") if male else body_.darkened(.3)
	for i in (9 if male else 6):
		var a=(i/(8. if male else 5.)-.5)*(1.1 if male else .9)
		var root=at([.32,-.12],a*.03)
		if male:
			var mid=root+Vector3(a*.05,.16-.03*absf(a),.07)
			var tip=mid+Vector3(a*.06,-.02-.1*fposmod(i*.4,1.),.13)
			var c=tailcol*(.85+.5*toss(i*2.))
			leaf([root,mid+Vector3(.012,.012,-.02),tip,mid+Vector3(.012,-.03,.02)],c,c,FEATHER,Limbs.TAIL)
			leaf([root,mid+Vector3(-.012,.012,-.02),tip,mid+Vector3(-.012,-.03,.02)],c*.8,c*.8,FEATHER,Limbs.TAIL)
		else:
			var tip=root+Vector3(a*.09,.13,.1)
			leaf([root+Vector3(0,-.03,.0),root+Vector3(a*.02,.02,0),tip+Vector3(0,.012,-.015),tip+Vector3(0,-.02,.022)],tailcol*(.9+.3*toss(i)),tailcol*.8,FEATHER,Limbs.TAIL)
	wings(.34,.2,body_.darkened(.1),chest if not male else body_,body_.darkened(.35) if not male else Color("234f3e"))
	shanks(body_ if not male else Color("3a2f28"),Color("e8b445"),[.036,.0095],.05)

func fowl(duck:bool,male:bool):
	var y=0. if duck else .01
	var o=.02 if duck else 0.
	frame({"bird":true,"hip":.13,"pelvis":[.17+y,-.05],"loin":[.17+y,0.],"chest":[.17+y,.05],"neck":[.2+y,.095+o],"nape":[.24+y,.115+o],"head":[.285+y,.13+o],"mouth":[.275+y,.21+o*1.4],"ear":[.29+y,.13+o,.016],
		"tail":[[.19+y,-.14],[.195+y,-.17],[.2+y,-.2]],"fore":[[.2+y,.045,.05],[.2+y,.06,.15 if duck else .11],[.2+y,.03,.27 if duck else .18],[.2+y,0.,.07],[0.,0.]],"hind":[[.13,-.02],[.105,.02],[.055,-.02],[.01,-.002],[0.,.022]],"wide":[.05,.036],
		"side":[.18+y,-.02,.19 if duck else .16,.075,.078,.9],"eye":[.292+y,.158+o,.014,.0045],"coat":BARS if not (duck and male) else PLAIN,"hoofed":false,"dip":[.9,.6,.1],"lying":[[0,0,0,0],[.9,-1.4,1.3,1.45]],"dead":[[0,0,0,0],[.1,-.3,-.1,.4]],"swish":.2 if duck else .05,"wave":.12,"loll":0.,"splay":[0.,0.],"stretch":-.75 if duck else -.45,
		"gaits":{"walk":{"beat":[0,0,0.,.5],"down":.6,"lift":[0,.25],"nod":0.,"sway":.13 if duck else .04,"wind":.08,"bob":.02,"curl":1.1},"trot":{"beat":[0,0,0.,.5],"down":.45,"lift":[0,.3],"sway":.16 if duck else .07,"neck":-.3,"bob":.05,"curl":1.2},"run":{"beat":[0,0,0,.5]}}})

func duck(male:bool):
	fowl(true,male)
	var pale=Color("d8c6a2") if not male else Color("d9d4c8")
	var side=Color("a98a62") if not male else Color("c8c2b4")
	var back=Color("7a6043") if not male else Color("8a7a66")
	var hide=coat(pale,side,back)
	var rump=Color("2c2a2b") if male else back
	var breast=Color("80432c") if male else Color("b3905f")
	var trunk=[[0,.195,-.185,.018,.012,.014],[0,.185,-.14,.05,.035,.045],[.5,.172,-.06,.082,.052,.075],[1,.168,.015,.088,.056,.08],[2,.178,.085,.07,.052,.066],[2.5,.195,.12,.044,.038,.046]]
	loft(trunk,SPINE,func(u,i,p):return rump if i<2 else (breast if i>3 else hide.call(u,i,p)),FEATHER,10)
	belly(trunk)
	var head_=Color("1f7a50") if male else Color("a0835a")
	loft([[2.4,.192,.105,.044,.04,.046],[3,.225,.128,.03,.03,.032],[4,.255,.14,.024,.024,.025],[5,.285,.15,.024,.022,.022]],SPINE,func(_u,i,_p):return breast if i==0 else (Color("f4f0e4") if male and i==1 else head_),FEATHER,7)
	var n=points.size()
	loft([[5,.288,.125,.014,.014,.014],[5,.296,.15,.026,.025,.024],[5,.29,.178,.022,.019,.02],[5,.282,.196,.013,.01,.012]],SPINE,plain(head_),FEATHER,7)
	loft([[5,.281,.188,.013,.009,.009],[5,.274,.215,.015,.006,.007],[5,.27,.24,.013,.004,.005]],SPINE,plain(Color("e2c03e") if male else Color("c98d42")),HORN,6)
	form.eye=[.3,.172,.0205,.0048]
	larger(n,1.2)
	for a in [-.5,0.,.5]:leaf([at([.19,-.15],a*.03-.012),at([.19,-.15],a*.03+.012),at([.215,-.225],a*.06)],Color("f1ecdf") if male else back,back,FEATHER,Limbs.TAIL)
	wings(.42,.15,back.lightened(.1),pale,back.darkened(.35),Color("3c6fc4"))
	shanks(side,Color("e8833c"),[.024,.008],.042,true)

func partridge(male:bool):
	fowl(false,male)
	var pale=Color("cfc3ab")
	var side=Color("b59d7c")
	var back=Color("8f7655")
	var trunk=[[0,.2,-.15,.02,.016,.018],[0,.19,-.115,.052,.04,.05],[.5,.18,-.05,.08,.057,.078],[1,.178,.01,.086,.06,.084],[2,.19,.07,.07,.054,.068],[2.5,.205,.105,.042,.038,.044]]
	loft(trunk,SPINE,coat(pale,side,back),FEATHER,10)
	belly(trunk)
	loft([[2.4,.205,.09,.044,.042,.046],[3.4,.24,.115,.031,.03,.032],[5,.285,.135,.024,.024,.024]],SPINE,func(u,_i,_p):return Color("a9a297") if u<.3 else back,FEATHER,7)
	var n=points.size()
	loft([[5,.292,.112,.013,.013,.013],[5,.302,.135,.026,.024,.024],[5,.296,.16,.021,.018,.02],[5,.29,.175,.01,.009,.01]],SPINE,func(u,_i,_p):return Color("f1e8d8") if u<-.2 else Color("a07a55"),FEATHER,7)
	horn([at([.291,.168]),at([.282,.198])],.01,.003,Color("d8472f"),Limbs.HEAD,HORN,4)
	form.eye=[.303,.154,.0215,.0048]
	larger(n,1.2)
	for a in [-.6,-.2,.2,.6]:leaf([at([.2,-.12],a*.03-.012),at([.2,-.12],a*.03+.012),at([.175,-.2],a*.07)],Color("b0592c"),back,FEATHER,Limbs.TAIL)
	wings(.29,.15,back.lightened(.06),pale,back.darkened(.3))
	shanks(side,Color("d86a48"),[.024,.0075],.036)
