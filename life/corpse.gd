extends "res://life/figure.gd"
# The body of the dead, as life/husk.gd draws it many times over. It starts from the figure of
# the living and is then spoiled: starved or swollen, neck pushed forward, back humped, hems in
# rags, long nails. What each of them is comes from Husk.LOOKS and Husk.RUNS.
const RAW:=Color("5a1614")
const BONE:=Color("b9ad8d")
# broad, brawn, girth, stoop as in BUILDS; hump, neck, arm: how much longer from the elbow down.
const WRECKS:={"gaunt":[-.016,-.24,-.026,.0,.03,.06,1.1],"bent":[0.,-.1,-.006,.0,.05,.075,1.08],"swollen":[.0,.0,.095,.0,.01,.04,1.02],"big":[.024,.1,-.004,.0,.02,.075,1.1],"runner":[.012,-.24,-.032,.0,.07,.085,1.2]}
var hump:=0.
var neck_:=0.
var arm_:=1.
var runs:=false
var bulky:=0.

# Crowds are drawn twice, body and line: a side or two fewer round every limb shows to nobody.
const SIDES:={8:6,9:7,10:8,12:9,14:10}
func tube(rings:Array,col:Color,kind:float,n:=8,u:=Vector3.RIGHT,v:=Vector3.FORWARD,ends:=3,bow:=0.):
	super(rings,col,kind,SIDES.get(n,n),u,v,ends,bow)

func spoil(what:String):
	var b=WRECKS[what]
	broad=b[0]-(.016 if woman else 0.)
	brawn=b[1]
	girth=b[2]
	stoop=0.
	hump=b[4]
	neck_=b[5]
	arm_=b[6]
	runs=what=="runner"
	bulky=0.

func whole(look:Dictionary,outfit:Dictionary)->ArrayMesh:
	woman=look.has("woman")
	style=look.get("style",0)
	lacks=look.get("lacks",[])
	spoil(look.get("wreck","gaunt"))
	span=.011+broad+maxf(0.,girth)*.3
	# Under a thick coat a bent back shows less.
	if outfit.get("coat")!=null:bulky=.6
	var has=look.get("mark",[])
	begin()
	head(outfit.get("hat"),outfit.get("coat"))
	crown(outfit.get("hat"))
	if outfit.get("face")!=null:face_gear(outfit.face)
	if has.has("jaw"):
		# The jaw hangs by one side.
		box(Vector3(.012,1.565,-.075),Vector3(.075,.035,.07),RAW,GEAR,HEAD,Basis(Vector3.BACK,.3)*Basis(Vector3.RIGHT,-.5))
		box(Vector3(.006,1.6,-.085),Vector3(.07,.04,.03),RAW.darkened(.5),GEAR,HEAD)
	for i in verts.size():if joints[i].x==HEAD:verts[i]=(verts[i]-NAPE)*HEADS+NAPE
	if outfit.get("top")!=null and outfit.top.cut=="gown":gown(outfit.top.col)
	else:
		torso(outfit)
	arms(outfit if outfit.get("top")==null or outfit.top.cut!="gown" else {"top":{"cut":"tee","col":outfit.top.col}})
	legs(outfit)
	if outfit.get("back")!=null:pack(outfit.back)
	rags(look,outfit)
	nails(outfit)
	for m in has:mark(m)
	if runs:spine()
	warp()
	return finish()

# What is left of a hospital gown: open behind, to the knee.
func gown(c:Color):
	shell(.86,1.47,.014,c,CLOTH)
	var rings=[]
	for y in [.52,.68,.87]:
		var s=trunk(.9)
		var f=(.87-y)/.35
		rings.append([Vector3(0,y,s[2]),s[0]+.02+.03*f,s[1]+.02+.04*f,HIP,THIGH_L,lerpf(1.,.4,f)])
	var from=verts.size()
	tube(rings,c,CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,0,.04)
	for i in range(from,verts.size()):if verts[i].x>0.:joints[i].y=THIGH_R

static func dice(a:float,b:float)->float:
	return fposmod(sin(a*127.1+b*311.7)*43758.5453,1.)

# Where cloth ends it is torn: every other point of the hem climbs or hangs.
func fray(y0:float,amount:float,seed_:float,sleeve:=false):
	for i in verts.size():
		if colors[i].a<.95 or absf(verts[i].y-y0)>.014:continue
		var arm=joints[i].x>=ARM_L and joints[i].x<=FORE_R
		if arm!=sleeve:continue
		var a=roundf(atan2(verts[i].z,verts[i].x-(signf(verts[i].x)*.23 if arm else 0.))*6.)
		verts[i].y+=amount*(dice(a,seed_)*1.5-.45)

func strip(p:Vector3,long_:float,wide:float,c:Color,b:int,lean:=Vector3.ZERO):
	var q=p+Vector3(0,-long_,0)+lean
	tube([[q,wide*.18,.004,b,b,1.],[p.lerp(q,.5),wide*.42,.005,b,b,1.],[p,wide*.5,.006,b,b,1.]],c,CLOTH,4)

func rags(look:Dictionary,outfit:Dictionary):
	var s=look.get("seed",1.)
	var coat=outfit.get("coat")
	var top=outfit.get("top")
	var legs_=outfit.get("legs")
	if coat!=null and not coat.cut in ["plate","apron"]:
		var low={"coat":.5,"lab":.56,"parka":.66,"rain":.66}.get(coat.cut,.86)
		fray(low,.17 if low<.8 else .07,s)
		if not coat.cut in SLEEVELESS:fray(.87,.09,s+2.,true)
		for k in 4:
			var a=TAU*(k+.3+dice(k,s)*.5)/4.
			strip(Vector3(cos(a)*.19,low+.05,sin(a)*.14),.11+.13*dice(k,s+4.),.075,coat.col.darkened(.12+.2*dice(k,s+1.)),HIP if low>.8 else (THIGH_L if cos(a)<0. else THIGH_R))
	elif top!=null:
		fray(.9 if top.cut!="gown" else .52,.09 if top.cut!="gown" else .2,s)
		for k in 3:
			var a=TAU*(k+dice(k,s))/3.
			strip(Vector3(cos(a)*.175,.95,sin(a)*.12),.12+.12*dice(k,s+4.),.07,top.col.darkened(.15+.2*dice(k,s+1.)),HIP)
	if top!=null and (coat==null or coat.cut in SLEEVELESS) and top.cut!="tee" and top.cut!="gown":
		fray(.87,.13,s+3.,true)
		for side in 2:
			if side==0 and lacks.has("arm"):continue
			strip(Vector3((.225+span)*(-1. if side==0 else 1.),.95,.045),.13+.1*dice(side,s),.05,top.col.darkened(.25),FORE_L+side)
	if top!=null and top.cut in ["tee","gown"]:fray(1.235,.06,s,true)
	if legs_!=null and legs_.cut in ["jeans","cargo","track","thermal"]:fray(.085 if outfit.get("feet")==null or outfit.feet.cut=="sneakers" else .19,.16 if runs else .07,s+5.)
	if legs_!=null and legs_.cut=="skirt":fray(.4,.16,s+6.)
	if legs_!=null and legs_.cut=="shorts":fray(.54,.15,s+6.)

func nails(outfit):
	if outfit.get("hands")!=null:return
	var long_=.1 if runs else .055
	for side in 2:
		if side==0 and lacks.has("arm"):continue
		var s=-1. if side==0 else 1.
		for k in 4:
			var at_=Vector3((.224+span)*s,.71,-.05+.022*k)
			var tip=at_+Vector3(-.016*s,-long_*(1. if k!=3 else .7),-.034+.014*k)
			tube([[tip,.0035,.0035,FORE_L+side,FORE_L+side,1.],[at_,.0095,.0095,FORE_L+side,FORE_L+side,1.]],tone,SKIN,4)

func mark(what:String):
	match what:
		"ribs":
			# The side is open: ribs over the dark.
			for k in 4:box(Vector3(.1,1.15+.05*k,trunk(1.2)[2]-trunk(1.2)[1]*.86-.012),Vector3(.13,.016,.03),BONE,GEAR,CHEST,Basis(Vector3.BACK,-.22)*Basis(Vector3.UP,-.45))
			box(Vector3(.095,1.23,trunk(1.2)[2]-trunk(1.2)[1]*.84),Vector3(.15,.23,.02),RAW.darkened(.55),GEAR,CHEST,Basis(Vector3.UP,-.45))
		"belly":
			box(Vector3(.02,1.04,trunk(1.04)[2]-trunk(1.04)[1]-.018),Vector3(.13,.15,.03),RAW.darkened(.45),GEAR,HIP)
			for k in 3:strip(Vector3(-.03+.035*k,1.02,trunk(1.)[2]-trunk(1.)[1]-.035),.13+.05*dice(k,3.),.045,RAW,HIP,Vector3(.01*k,0,-.02))
		"stake":
			# Something went through him and stayed.
			box(Vector3(-.09,1.26,.02),Vector3(.028,.028,.62),Color("5a4632"),GEAR,CHEST,Basis(Vector3.RIGHT,.35)*Basis(Vector3.UP,.2))
		"band":
			# The band of those who were to be taken away (Büyük Tahliye).
			var x=.216+span
			tube([[Vector3(x,1.235,.013),.062,.068,ARM_R,ARM_R,1.],[Vector3(x-.004,1.305,.013),.064,.07,ARM_R,ARM_R,1.]],Color("c9a23c"),GEAR,8)
		"wrist":
			tube([[Vector3(-.226-span,.862,-.01),.034,.037,FORE_L,FORE_L,1.],[Vector3(-.226-span,.888,-.01),.034,.037,FORE_L,FORE_L,1.]],Color("cfd3cb"),GEAR,8)
		"ivy":
			for k in 13:
				var y=1.46-.05*k*dice(k,2.)-.012*k
				var a=-.6+2.3*dice(k,7.)
				var t=trunk(y)
				box(Vector3(cos(a)*(t[0]+.035),y,sin(a)*(t[1]+.04)+t[2]),Vector3(.055+.03*dice(k,1.),.03,.055),Color("4c5f33").lerp(Color("6d7440"),dice(k,5.)),GEAR,CHEST if y>1.08 else HIP,Basis(Vector3.UP,a*2.+k))
			for k in 3:strip(Vector3(-.16+.13*k,1.05,.17),.36+.14*dice(k,8.),.05,Color("46562f"),HIP)

# The bones of the back stand out.
func spine():
	for k in 7:
		var y=1.02+.062*k
		var t=trunk(y)
		box(Vector3(0,y,t[2]+t[1]+.004),Vector3(.026,.03,.034),tone,SKIN,CHEST if y>1.08 else HIP)
	for s in [-1.,1.]:box(Vector3(.075*s,1.33,trunk(1.33)[2]+trunk(1.33)[1]-.004),Vector3(.085,.13,.03),tone,SKIN,CHEST,Basis(Vector3.BACK,.3*s))

func warp():
	for i in verts.size():
		var v=verts[i]
		var j=int(joints[i].x)
		if j==CHEST or int(joints[i].y)==CHEST:
			var k=maxf(0.,1.-pow((v.y-1.38)/.24,2.))
			v.z+=hump*(1.-bulky)*k*(1. if v.z>0. else .35)
			v.y+=hump*(1.-bulky)*.35*k*smoothstep(0.,.1,v.z)
		if j==HEAD:
			v.z-=neck_
			v.y-=neck_*.45
		elif int(joints[i].y)==HEAD:v.z-=neck_*(1.-share[i].x)
		if (j==FORE_L or j==FORE_R) and v.y<1.1:v.y=1.1-(1.1-v.y)*arm_
		if runs and colors[i].a<.7:share[i].y+=20.
		verts[i]=v
