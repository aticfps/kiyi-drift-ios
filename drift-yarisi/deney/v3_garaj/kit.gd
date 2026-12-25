extends RefCounted
# Deneme: bir arabanın ölçülerinden parça üreten yuvalar. Girdi cars/list.gd satırı, çıktı aynı biçimde
# yeni bir satırdır; gövdeyi yine cars/smith.gd kurar. Hiçbir parçada arabaya özel sayı yoktur.
const Smith=preload("res://cars/smith.gd")
static func apply(base:Dictionary,pick:Dictionary,id:String)->Dictionary:
	var s=base.duplicate(true)
	s.id=id
	# İş araçları: kasanın üstüne kanat, altına difüzör takılmaz.
	if s.get("class","")=="work":
		pick=pick.duplicate()
		for no in ["wing","diffuser","canards"]:pick.erase(no)
	var m=Smith.new()
	m.s=s
	m.z0=s.deck[0][0]
	m.z1=s.deck[-1][0]
	m.arch=s.wheel.r+.05
	m.axle=s.wheel.r+.02
	var drop=func(kinds:Array):s.parts=s.parts.filter(func(p):return not p[0] in kinds)
	var w=s.wheel
	var ink=pick.get("ink","second")
	# Jant ve lastik.
	if pick.has("rim"):
		w.rim=pick.rim[0]
		w.col=pick.rim[1]
		if pick.rim.size()>2:w.lip=pick.rim[2]
		w.size=pick.get("inch",.8)
	if pick.has("tyre"):w.w=[w.w[0]+pick.tyre[0],w.w[1]+pick.tyre[1]]
	# Çamurluk.
	var had=[0.,0.]
	for p in s.parts:if p[0]=="arches":had=[p[1],p[2]]
	match pick.get("arches",""):
		"sokak":
			drop.call(["arches"])
			s.parts.append(["arches",maxf(had[0],.035),maxf(had[1],.045),.06,ink])
		"genis":
			drop.call(["arches"])
			s.parts.append(["arches",maxf(had[0],.085),maxf(had[1],.105),.12,ink])
			w.w=[w.w[0]+.05,w.w[1]+.07]
		"kose":
			drop.call(["arches"])
			s.parts.append(["arches",maxf(had[0],.1),maxf(had[1],.11),.1,ink,true])
			w.w=[w.w[0]+.06,w.w[1]+.07]
	if pick.has("splitter"):
		drop.call(["splitter"])
		s.parts.append(["splitter",[.07,.13,.2][pick.splitter],m.sill(m.z0)+.005,.035,ink if pick.splitter<2 else "carbon",m.wide(m.z0+.22)*.97])
	if pick.get("canards",false):s.parts.append(["canards",ink])
	if pick.has("skirt"):s.parts.append(["skirt",[.035,.075][pick.skirt],.1,ink])
	if pick.has("wing"):
		drop.call(["wing"]+(["lip"] if pick.wing!="ordek" else ["lip"]))
		s.parts.append(["aero",pick.wing,ink,pick.get("wingcol","carbon")])
	if pick.get("diffuser",false):s.parts.append(["diffuser","carbon"])
	if pick.has("livery"):s.parts+=livery(pick.livery,m,s)
	if pick.has("hood"):s.parts.append(["hood",pick.hood])
	if pick.has("pipes"):
		drop.call(["pipes"])
		s.parts.append(["blast",pick.pipes])
	if pick.get("hook",false):s.parts.append(["hook"])
	if pick.has("roof"):s.parts.append(["roofkit",pick.roof])
	if pick.has("tint"):s.cab.tint=pick.tint
	if pick.has("number"):s.parts.append(["digits",pick.number])
	if pick.has("plate"):
		for where in ["rear","front"]:
			var y=m.sill(m.z1 if where=="rear" else m.z0)+.2
			var out=.02
			for p in s.parts.duplicate():
				if p[0]=="patch" and p[1]==where and p[3] is String and p[3]=="plate":
					y=(p[2][2]+p[2][3])*.5
					out=p[4] if p.size()>4 else .012
					s.parts.erase(p)
				elif p[0]=="bumper" and p[1]==where and where=="front":
					y=(p[2]+p[3])*.5-.02
					out=p[4]+.02
			s.parts.append(["tag",where,y,.25,.055,pick.plate[0],pick.plate[1],out])
	if pick.get("bars",false):s.parts.append(["bars"])
	return s

# Desenler ölçülerden: z0..z1 boyu, eşik ve bel yükseklikleri.
static func livery(which:String,m,s:Dictionary)->Array:
	var a=m.z0+.15
	var b=m.z1-.12
	var lo=m.sill(0.)+.03
	var hi=m.deck(0.)-.03
	var n=b-a
	var cowl=s.cab.cowl
	match which:
		"kama":
			var out=[["patch","side",[[a+n*.12,lo],[a+n*.62,lo],[a+n*.82,hi],[a+n*.46,hi]],"second",.02],["patch","side",[[a+n*.66,lo],[a+n*.71,lo],[a+n*.91,hi],[a+n*.86,hi]],"second",.02]]
			out.append(["patch","top",[[-.12,m.z0+.12],[.5,m.z0+.12],[.1,cowl-.05],[-.42,cowl-.05]],"second",.016])
			return out
		"serit":
			var out=[]
			for x in [[-.3,-.08],[.08,.3]]:
				out.append(["patch","top",[x[0],x[1],m.z0+.05,cowl-.02],"second",.016])
				out.append(["patch","roof",[x[0],x[1],s.cab.front-.3,s.cab.back+.3],"second",.016])
				out.append(["patch","top",[x[0],x[1],s.cab.tail,m.z1-.02],"second",.016])
			return out
		"alt":
			return [["patch","side",[[a,lo-.1],[b,lo-.1],[b,lerpf(lo,hi,.62)],[a,lerpf(lo,hi,.2)]],"second",.02]]
	return []
