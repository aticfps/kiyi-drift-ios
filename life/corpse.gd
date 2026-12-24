extends "res://life/figure.gd"
# The body of the dead, as life/husk.gd draws it many times over: the plain figure from before
# the living were given builds, hair and clothes of their own. Goes when the dead are redrawn.
const THIN:=[[.84,.15,.1,.006],[.9,.168,.114,.012],[.98,.163,.108,.008],[1.08,.142,.096,.004],[1.17,.15,.103,.0],[1.28,.171,.116,-.002],[1.37,.177,.112,.003],[1.43,.15,.092,.008],[1.475,.088,.074,.01]]

static func thin_trunk(y:float)->Array:
	for i in range(1,THIN.size()):
		if y<=THIN[i][0]:
			var a=THIN[i-1]
			var b=THIN[i]
			var t=clampf((y-a[0])/(b[0]-a[0]),0.,1.)
			return [lerpf(a[1],b[1],t),lerpf(a[2],b[2],t),lerpf(a[3],b[3],t)]
	return [THIN.back()[1],THIN.back()[2],THIN.back()[3]]

func bend(q:PackedFloat32Array):
	turn[HIP]=Basis.from_euler(Vector3(q[PITCH],q[YAW],q[ROLL]))
	turn[CHEST]=turn[HIP]*Basis.from_euler(Vector3(q[BEND],q[TWIST],q[LEAN]))
	turn[HEAD]=turn[CHEST]*Basis.from_euler(Vector3(q[NOD],q[LOOK],q[TILT]))
	turn[ARM_L]=turn[CHEST]*Basis(Vector3.BACK,-q[OUT_L])*Basis(Vector3.RIGHT,q[SWING_L])*Basis(Vector3.UP,-q[IN_L])
	# With both hands on it the tool comes before the middle of the body.
	turn[ARM_R]=turn[CHEST]*Basis(Vector3.UP,.42*both if GRIP.has(held) else 0.)*Basis(Vector3.BACK,q[OUT_R])*Basis(Vector3.RIGHT,q[SWING_R])*Basis(Vector3.UP,q[IN_R])
	turn[FORE_L]=turn[ARM_L]*Basis(Vector3.RIGHT,q[ELBOW_L])
	turn[FORE_R]=turn[ARM_R]*Basis(Vector3.RIGHT,q[ELBOW_R])
	turn[THIGH_L]=turn[HIP]*Basis(Vector3.BACK,-q[WIDE_L])*Basis(Vector3.RIGHT,q[STEP_L])
	turn[THIGH_R]=turn[HIP]*Basis(Vector3.BACK,q[WIDE_R])*Basis(Vector3.RIGHT,q[STEP_R])
	turn[SHIN_L]=turn[THIGH_L]*Basis(Vector3.RIGHT,-q[KNEE_L])
	turn[SHIN_R]=turn[THIGH_R]*Basis(Vector3.RIGHT,-q[KNEE_R])
	turn[FOOT_L]=turn[SHIN_L]*Basis(Vector3.RIGHT,q[ANKLE_L])
	turn[FOOT_R]=turn[SHIN_R]*Basis(Vector3.RIGHT,q[ANKLE_R])
	at[HIP]=JOINT[HIP]
	for b in range(1,BONES):
		var up=PARENT[b]
		var offset=JOINT[b]-JOINT[up]
		if b==ARM_L or b==ARM_R:offset.y+=q[SHRUG]
		at[b]=at[up]+turn[up]*offset
	if both>.002 and GRIP.has(held):reach(GRIP[held],both)

func crown(hat):
	var c=Color(1,1,1)
	if hat!=null and hat.cut=="kerchief":return
	match HAIR[style] if style>0 else ("long" if long else "short"):
		"long":locks()
		"tail":
			tube([[Vector3(0,1.74,.1),.034,.03,HEAD,HEAD,1.],[Vector3(0,1.715,.145),.03,.03,HEAD,HEAD,1.],[Vector3(0,1.6,.15),.036,.03,HEAD,HEAD,1.],[Vector3(0,1.47,.13),.028,.022,HEAD,CHEST,.6],[Vector3(0,1.4,.13),.008,.008,HEAD,CHEST,.4]],c,.2,7)
		"knot":tube([[Vector3(0,1.71,.115),.02,.02,HEAD,HEAD,1.],[Vector3(0,1.735,.125),.046,.044,HEAD,HEAD,1.],[Vector3(0,1.775,.12),.044,.042,HEAD,HEAD,1.],[Vector3(0,1.8,.112),.018,.018,HEAD,HEAD,1.]],c,.2,8)
		"curls":
			if hat!=null:return
			tube([[Vector3(0,1.63,.055),.075,.06,HEAD,HEAD,1.],[Vector3(0,1.68,.04),.106,.092,HEAD,HEAD,1.],[Vector3(0,1.75,.022),.115,.118,HEAD,HEAD,1.],[Vector3(0,1.81,.016),.092,.102,HEAD,HEAD,1.],[Vector3(0,1.845,.016),.04,.045,HEAD,HEAD,1.]],c,.2,10)

func trunk(y:float)->Array:
	var bare=thin_trunk(y)
	if woman:
		# Narrower in shoulder and waist, broader in the hip.
		var chest=maxf(0.,1.-pow((y-1.29)/.12,2.))
		bare=[bare[0]*(1.-.1*smoothstep(1.2,1.36,y)*(1.-smoothstep(1.43,1.475,y))-.1*maxf(0.,1.-pow((y-1.1)/.14,2.))+.045*maxf(0.,1.-pow((y-.92)/.13,2.))),bare[1]*(1.-.05*smoothstep(1.,1.1,y))+.02*chest,bare[2]-.022*chest]
	if girth==0.:return bare
	var belly=girth*smoothstep(.82,1.02,y)*(1.-smoothstep(1.16,1.42,y))
	return [bare[0]+belly,bare[1]+belly*1.15,bare[2]-belly*.35]

func shell(from:float,to:float,loose:float,col:Color,kind:float,flare:=0.):
	var rings=[]
	var ys=[from]
	for t in TRUNK:
		if t[0]>from+.02 and t[0]<to-.015:ys.append(t[0])
	ys.append(to)
	for y in ys:
		var s=trunk(maxf(y,.9) if flare>0. else y)
		var hip=1.-smoothstep(.98,1.17,y)
		# Shoulders carry the cloth: less room there.
		var room=(loose+(maxf(0.,girth)*.35 if loose>0. else 0.))*(1.-.45*smoothstep(1.35,1.47,y))+flare*(1.-smoothstep(from,1.05,y))
		rings.append([Vector3(0,y,s[2]),s[0]+room,s[1]+room,HIP,CHEST,hip])
	tube(rings,col,kind,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)

func torso(outfit):
	var top=outfit.get("top")
	var coat=outfit.get("coat")
	if top!=null:
		var loose={"tee":.01,"shirt":.014,"sweater":.022,"hoodie":.026}.get(top.cut,.014)
		weave=top.get("weave",0)
		shell(.9,1.475,loose,top.col,CLOTH)
		weave=0.
		if top.cut=="hoodie":
			# The hood lies on the shoulders, the pocket on the belly.
			tube([[Vector3(0,1.4,.09),.1,.06,CHEST,CHEST,1.],[Vector3(0,1.465,.085),.115,.075,CHEST,CHEST,1.],[Vector3(0,1.53,.075),.09,.055,CHEST,CHEST,1.]],top.col.darkened(.12),CLOTH,10)
			box(Vector3(0,1.03,-trunk(1.03)[1]-.03),Vector3(.2,.11,.02),top.col.darkened(.16),CLOTH,HIP)
			for s in [-1.,1.]:box(Vector3(.03*s,1.36,-trunk(1.36)[1]-.026),Vector3(.01,.13,.008),top.col.lightened(.5),GEAR,CHEST)
		elif top.cut=="shirt":box(Vector3(0,1.2,-trunk(1.2)[1]-.0155),Vector3(.016,.48,.006),top.col.darkened(.22),CLOTH,CHEST)
		if top.cut=="sweater":tube([[Vector3(0,1.455,.01),.08,.075,CHEST,CHEST,1.],[Vector3(0,1.5,.008),.074,.072,CHEST,CHEST,1.]],top.col.darkened(.12),CLOTH,9)
	else:shell(.9,1.475,0.,tone,SKIN)
	if coat==null:return
	var c=coat.col
	if coat.cut=="plate":
		plates(c)
		return
	if coat.cut=="apron":
		apron(c)
		return
	var thick={"jacket":.034,"parka":.052,"rain":.036,"vest":.034,"hivis":.028,"blazer":.026,"coat":.042,"lab":.024}.get(coat.cut,.034)
	weave=WEAVE.bands if coat.cut=="hivis" else coat.get("weave",0)
	shell(.86,1.478,thick,c,CLOTH)
	weave=0.
	if coat.cut in ["parka","rain","coat","lab"]:
		# The skirt follows the thigh on its own side.
		var rings=[]
		var hem={"coat":.5,"lab":.56}.get(coat.cut,.66)
		for y in [hem,lerpf(hem,.87,.48),.87]:
			var s=trunk(.9)
			rings.append([Vector3(0,y,s[2]),s[0]+thick+.028*(.87-y)/.21,s[1]+thick+.03*(.87-y)/.21,HIP,THIGH_L,lerpf(.42,1.,(y-hem)/(.87-hem))])
		var from=verts.size()
		tube(rings,c,CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,1,.06)
		for i in range(from,verts.size()):
			if verts[i].x>0.:joints[i].y=THIGH_R
	if coat.cut in ["blazer","coat","lab"]:
		lapels(coat.cut,c,thick,top)
		return
	if coat.cut=="hivis":return
	# Collar or hood, zip, pockets, hem.
	if coat.cut=="jacket" or coat.cut=="vest":
		tube([[Vector3(0,1.45,.012),.093,.088,CHEST,CHEST,1.],[Vector3(0,1.52,.014),.086,.086,CHEST,CHEST,1.]],c.darkened(.18),CLOTH,10)
		tube([[Vector3(0,.85,.012),.168+thick+.006,.114+thick+.006,HIP,HIP,1.],[Vector3(0,.885,.012),.168+thick+.004,.114+thick+.004,HIP,HIP,1.]],c.darkened(.25),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
	else:
		var fur=c.lightened(.35) if coat.cut=="parka" else c.darkened(.12)
		tube([[Vector3(0,1.44,.05),.105,.1,CHEST,CHEST,1.],[Vector3(0,1.49,.075),.118,.09,CHEST,CHEST,1.],[Vector3(0,1.55,.085),.1,.066,CHEST,CHEST,1.]],fur,CLOTH,10)
	var front=-trunk(1.2)[1]-thick
	box(Vector3(0,1.16,front-.002),Vector3(.014,.5,.012),c.darkened(.42),GEAR,CHEST)
	for s in [-1.,1.]:
		box(Vector3(.092*s,1.02,-trunk(1.02)[1]-thick+.002),Vector3(.085,.095,.022),c.darkened(.14),CLOTH,HIP)
		if coat.cut!="rain":box(Vector3(.088*s,1.3,front+.004),Vector3(.075,.07,.018),c.darkened(.12),CLOTH,CHEST)

func lapels(cut:String,c:Color,thick:float,top):
	var under=top.col if top!=null else tone
	var front=func(y:float,out:float)->float:return trunk(y)[2]-trunk(y)[1]-thick-out
	var low=1.14 if cut=="blazer" else (1.2 if cut=="coat" else .8)
	for k in 4:
		# A wedge that narrows downwards.
		var y=lerpf(1.42,low,(k+.5)/4.)
		box(Vector3(0,y,front.call(y,-.002)),Vector3(lerpf(.12,.03 if cut!="lab" else .1,(k+.5)/4.),(1.42-low)/4.+.004,.012),under,CLOTH,CHEST if y>1.05 else HIP)
	if cut!="lab" and top!=null and top.cut=="shirt":box(Vector3(0,1.31,front.call(1.31,.006)),Vector3(.026,.2,.008),Color("7a2f2c"),CLOTH,CHEST)
	for s in [-1.,1.]:
		box(Vector3(.062*s,1.35,front.call(1.35,.001)),Vector3(.05,.17,.014),c.darkened(.2),CLOTH,CHEST,Basis(Vector3.BACK,.28*s))
		box(Vector3(.095*s,1.,front.call(1.,-.002)),Vector3(.085,.03 if cut!="lab" else .1,.02),c.darkened(.2 if cut!="lab" else .1),CLOTH,HIP)
	tube([[Vector3(0,1.45,.02),.09,.082,CHEST,CHEST,1.],[Vector3(0,1.505,.026),.084,.076,CHEST,CHEST,1.]],c.darkened(.16),CLOTH,10)
	if cut=="coat":
		for y in [1.14,1.04,.94]:
			for s in [-1.,1.]:box(Vector3(.045*s,y,front.call(y,.003)),Vector3(.02,.02,.012),c.darkened(.5),GEAR,CHEST if y>1.05 else HIP)

func arms(outfit):
	var top=outfit.get("top")
	var coat=outfit.get("coat")
	var loose=0.
	var col=tone
	var short=false
	if top!=null:
		loose={"tee":.012,"shirt":.012,"sweater":.02,"hoodie":.022}.get(top.cut,.012)
		col=top.col
		short=top.cut=="tee"
	var print_=top.get("weave",0) if top!=null else 0
	if coat!=null and not coat.cut in SLEEVELESS:
		loose={"jacket":.026,"parka":.042,"rain":.028,"blazer":.02,"coat":.032,"lab":.02}.get(coat.cut,.026)
		print_=coat.get("weave",0)
		col=coat.col
		short=false
	var gloves=outfit.get("hands")
	for side in 2:
		var s=-1. if side==0 else 1.
		var upper=ARM_L+side
		var fore=FORE_L+side
		var ring=func(y:float,r:float,extra:float)->Array:
			# Hanging arms lean out a little toward the wrist.
			var x=lerpf(.225,.186,clampf((y-.86)/.6,0.,1.))*s
			var w=smoothstep(1.105,1.195,y)
			var z=lerpf(-.012,.014,clampf((y-.86)/.35,0.,1.))
			r*=(.88 if woman else 1.)+girth*2.5
			return [Vector3(x,y,z),(r+extra),(r+extra)*1.06,upper,fore,w]
		var gone=side==0 and lacks.has("arm")
		var cap=func(extra:float)->Array:
			return [ring.call(1.27,.045,extra),ring.call(1.36,.05,extra),ring.call(1.42,.052,extra),[Vector3(.168*s,1.462,.012),.042+extra*.6,.046+extra*.6,upper,CHEST,.75],[Vector3(.145*s,1.485,.012),.016,.02,CHEST,CHEST,1.]]
		var low=[ring.call(.87,.027,loose*.7),ring.call(.95,.033,loose),ring.call(1.05,.039,loose),ring.call(1.11,.04,loose),ring.call(1.15,.0405,loose*1.05),ring.call(1.19,.0415,loose)]
		if short or col==tone:
			tube([ring.call(.87,.027,0.),ring.call(.95,.033,0.),ring.call(1.05,.039,0.),ring.call(1.11,.04,0.),ring.call(1.15,.0405,0.),ring.call(1.19,.0415,0.),ring.call(1.3,.045,0.)]+([] if short else cap.call(0.).slice(1)),tone,SKIN,8)
			if short:
				weave=print_
				tube([ring.call(1.235,.05,loose)]+cap.call(loose).slice(1),col,CLOTH,8)
				weave=0.
		else:
			weave=print_
			tube((low.slice(3) if gone else low)+cap.call(loose),col,CLOTH,8)
			weave=0.
			if gone:
				# Torn off below the elbow.
				tube([ring.call(1.05,.02,0.),ring.call(1.1,.04,.004),ring.call(1.13,.041,.004)],Color("5e1512"),GEAR,8)
				continue
			tube([ring.call(.862,.029,loose*.7+.003),ring.call(.892,.03,loose*.7+.003)],col.darkened(.2),CLOTH,8)
		var hand=tone if gloves==null else gloves.col
		var kind=SKIN if gloves==null else CLOTH
		var plump=0. if gloves==null else .006
		var x=.226*s
		tube([[Vector3(x-.004*s,.69,-.02),.008+plump,.02+plump,fore,fore,1.],[Vector3(x,.735,-.018),.0135+plump,.036+plump,fore,fore,1.],[Vector3(x+.002*s,.79,-.012),.0165+plump,.043+plump,fore,fore,1.],[Vector3(x,.835,-.01),.0175+plump,.034+plump,fore,fore,1.],[Vector3(x,.88,-.01),.02+plump,.025+plump,fore,fore,1.]],hand,kind,8)
		box(Vector3(x-.012*s,.795,-.055),Vector3(.018,.06,.02),hand,kind,fore,Basis(Vector3.RIGHT,.45))

func legs(outfit):
	var wear=outfit.get("legs")
	var feet=outfit.get("feet")
	var loose=0.
	var col=tone
	if wear!=null:
		loose={"jeans":.012,"cargo":.02,"thermal":.024,"shorts":.022,"track":.024}.get(wear.cut,.014)
		col=wear.col
	for side in 2:
		var s=-1. if side==0 else 1.
		var thigh=THIGH_L+side
		var shin=SHIN_L+side
		var foot=FOOT_L+side
		var ring=func(y:float,r:float,extra:float,z:=0.)->Array:
			var x=lerpf(.1,.088,clampf((y-.1)/.75,0.,1.))*s
			var a=thigh
			var b=shin
			var w=smoothstep(.44,.56,y)
			if y>.78:
				b=HIP
				w=1.-smoothstep(.79,.95,y)*.85
			elif y<.2:
				a=shin
				b=foot
				w=smoothstep(.06,.12,y)
			r*=1.+girth*1.2
			return [Vector3(x,y,z),r+extra,(r+extra)*1.07,a,b,w]
		var bare=[ring.call(.075,.033,0.,.018),ring.call(.15,.034,0.,.014),ring.call(.25,.045,0.,.016),ring.call(.35,.055,0.,.014),ring.call(.42,.053,0.,.008),ring.call(.5,.052,0.,-.004),ring.call(.56,.056,0.),ring.call(.66,.067,0.),ring.call(.76,.077,0.),ring.call(.84,.084,0.),ring.call(.92,.084,0.)]
		if wear==null:
			tube(bare.slice(0,9),tone,SKIN,9)
			tube([ring.call(.74,.077,.008),ring.call(.84,.086,.008),ring.call(.92,.086,.008)],Color("4a5568"),CLOTH,9)
		elif wear.cut=="skirt":
			# Dark stockings below it.
			tube(bare.slice(0,9),Color("3a3336"),CLOTH,9)
		elif wear.cut=="shorts":
			tube(bare.slice(0,8),tone,SKIN,9)
			tube([ring.call(.54,.066,loose+.006),ring.call(.66,.069,loose),ring.call(.76,.077,loose),ring.call(.84,.084,loose*.6),ring.call(.93,.084,loose*.4)],col,CLOTH,9)
		else:
			# Trouser legs hang straighter than the calf and break over the shoe.
			# High boots take them inside.
			var ends=[ring.call(.085,.044,loose+.008,.012),ring.call(.13,.042,loose+.002,.012),ring.call(.25,.048,loose,.01)]
			if feet!=null and feet.cut in ["boots","rubber"]:ends=[ring.call(.19,.04,.004,.012),ring.call(.27,.049,loose,.01)]
			weave=wear.get("weave",0)
			var torn=side==1 and lacks.has("leg")
			if torn:
				tube(bare.slice(0,6),tone,SKIN,9)
			var all=ends+[ring.call(.35,.055,loose*(.9 if feet==null or feet.cut!="rubber" else .2),.008),ring.call(.42,.054,loose),ring.call(.5,.055,loose*.9,-.004),ring.call(.56,.058,loose*.9),ring.call(.66,.068,loose*.8),ring.call(.76,.078,loose*.6),ring.call(.84,.084,loose*.5),ring.call(.93,.084,loose*.4)]
			tube(all.slice(ends.size()+1) if torn else all,col,CLOTH,9)
			weave=0.
			if wear.cut=="cargo":box(Vector3(.187*s,.64,0),Vector3(.022,.13,.1),col.darkened(.14),CLOTH,thigh)
		shoe(feet,s,shin,foot)
	if wear!=null and wear.cut=="skirt":
		var rings=[]
		for y in [.4,.55,.7,.86,.97]:
			var t=trunk(maxf(.88,y))
			var fall=(.97-y)/.57
			rings.append([Vector3(0,y,t[2]),t[0]+.012+.045*fall,t[1]+.014+.05*fall,HIP,THIGH_L,lerpf(1.,.4,fall)])
		var from=verts.size()
		weave=wear.get("weave",0)
		tube(rings,col,CLOTH,14,Vector3.RIGHT,Vector3.FORWARD,3,.04)
		weave=0.
		for i in range(from,verts.size()):
			if verts[i].x>0.:joints[i].y=THIGH_R
	# Seat and belt.
	var low=trunk(.86)
	var hips=[]
	for y in [.845,.9,.965]:
		var t=trunk(y)
		hips.append([Vector3(0,y,t[2]),t[0]+loose*.35-(.03 if y<.86 else 0.),t[1]+loose*.35-(.02 if y<.86 else 0.),HIP,HIP,1.])
	tube(hips,col if wear!=null else Color("4a5568"),CLOTH,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
	if wear!=null and not wear.cut in ["shorts","skirt","track"]:
		var t=trunk(.98)
		tube([[Vector3(0,.965,t[2]),t[0]+.009,t[1]+.009,HIP,HIP,1.],[Vector3(0,.995,t[2]),t[0]+.007,t[1]+.007,HIP,HIP,1.]],Color("2a2220"),GEAR,12,Vector3.RIGHT,Vector3.FORWARD,3,.06)
