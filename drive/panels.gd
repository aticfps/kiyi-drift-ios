extends RefCounted
const Batch=preload("res://world/batch.gd")
var skin
var original
var rest=Batch.new()
var dents=[]
var toe=[0.,0.,0.,0.]

# Split long panel edges so the hood can fold between its four corners.
func split(a:Vector3,b:Vector3,c:Vector3,color:Color):
	var ab=a.distance_squared_to(b)
	var bc=b.distance_squared_to(c)
	var ca=c.distance_squared_to(a)
	if maxf(ab,maxf(bc,ca))<.24:
		rest.tri(a,b,c,color)
	elif ab>=bc and ab>=ca:
		split(a,(a+b)*.5,c,color)
		split((a+b)*.5,b,c,color)
	elif bc>=ca:split(b,c,a,color)
	else:split(c,a,b,color)

func setup(b,body,mat):
	skin=b.put(body,mat)
	original=skin.mesh
	for i in range(0,b.verts.size(),3):
		split(b.verts[i],b.verts[i+2],b.verts[i+1],b.colors[i])

func repair():
	dents.clear()
	toe.fill(0.)
	skin.mesh=original

func crush(point:Vector2,inward:Vector2,energy:float,axles):
	for i in 4:
		var proximity=1.-smoothstep(.25,1.42,point.distance_to(axles[i]))
		toe[i]=clampf(toe[i]+signf(axles[i].x)*energy*proximity*.36,-.29,.29)
	var center=Vector3(point.x,.78,point.y)
	var direction=Vector3(inward.x,0,inward.y)
	# Merge repeat hits on the same panel.
	var merged=false
	for d in dents:
		if d[0].distance_to(center)<.62:
			d[2]=minf(1.15,d[2]+energy)
			merged=true
			break
	if not merged and dents.size()<20:dents.append([center,direction,energy])
	var b=Batch.new()
	var v=rest.verts.duplicate()
	var stain=PackedFloat32Array()
	stain.resize(v.size())
	for i in v.size():
		var p=v[i]
		var shift=Vector3.ZERO
		for d in dents:
			var delta=p-d[0]
			delta.y*=1.34
			var radius=.75+.92*sqrt(d[2])
			if delta.length_squared()>radius*radius:continue
			var w=d[2]*(1.-smoothstep(.12,radius,delta.length()))
			var fold=sin(delta.dot(d[1])*10.+delta.x*3.)
			shift+=d[1]*w*(.56+.07*fold)
			shift.y+=w*(.11+.19*fold)*smoothstep(.46,1.,p.y)
			stain[i]+=w*(.7+.26*fold)
		v[i]+=shift.limit_length(.71)
	for i in range(0,v.size(),3):
		var burn=maxf(stain[i],maxf(stain[i+1],stain[i+2]))
		b.tri(v[i],v[i+2],v[i+1],rest.colors[i].lerp(Color("302c2b"),smoothstep(.08,.75,burn)*(.56+.43*absf(sin(float(i))))))
	skin.mesh=b.mesh()
