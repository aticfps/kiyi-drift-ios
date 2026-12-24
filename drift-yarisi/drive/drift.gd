extends RefCounted
# The cover of snow on a car: its upper faces seen from above on a grid, which
# car.gdshader lifts by as much as lies there. Made once for each kind of car.
const CELL:=.085
# A step higher than this ends the cover.
const STEP:=.17
# Along this much from an edge it comes down to the metal.
const SLOPE:=.2

# verts: the triangles of the body, wound as Batch keeps them.
static func over(verts:PackedVector3Array)->ArrayMesh:
	var low=Vector3.INF
	var high=-Vector3.INF
	for v in verts:
		low=low.min(v)
		high=high.max(v)
	var w=ceili((high.x-low.x)/CELL)+1
	var d=ceili((high.z-low.z)/CELL)+1
	var tops=PackedFloat32Array()
	tops.resize(w*d)
	tops.fill(-1.)
	for i in range(0,verts.size(),3):
		var a=verts[i]
		var b=verts[i+1]
		var c=verts[i+2]
		var n=(b-a).cross(c-a)
		if absf(n.y)<.3*n.length() or n.length()<.0015:continue
		var area=(b.x-a.x)*(c.z-a.z)-(c.x-a.x)*(b.z-a.z)
		if absf(area)<1e-6:continue
		for z in range(maxi(0,floori((minf(a.z,minf(b.z,c.z))-low.z)/CELL)),mini(d-1,ceili((maxf(a.z,maxf(b.z,c.z))-low.z)/CELL))+1):
			for x in range(maxi(0,floori((minf(a.x,minf(b.x,c.x))-low.x)/CELL)),mini(w-1,ceili((maxf(a.x,maxf(b.x,c.x))-low.x)/CELL))+1):
				var p=Vector2(low.x+x*CELL,low.z+z*CELL)
				var u=((p.x-a.x)*(c.z-a.z)-(c.x-a.x)*(p.y-a.z))/area
				var v=((b.x-a.x)*(p.y-a.z)-(p.x-a.x)*(b.z-a.z))/area
				if u<-.001 or v<-.001 or u+v>1.001:continue
				var k=z*w+x
				tops[k]=maxf(tops[k],a.y+u*(b.y-a.y)+v*(c.y-a.y))
	# Whether the cover goes on from one point to the next.
	var joined=func(x:int,z:int,x1:int,z1:int)->bool:
		if x1<0 or z1<0 or x1>=w or z1>=d:return false
		var p=tops[z*w+x]
		var q=tops[z1*w+x1]
		return p>.4 and q>.4 and absf(p-q)<STEP
	# How far each point is from where it ends.
	var rim=PackedFloat32Array()
	rim.resize(w*d)
	rim.fill(9.)
	for z in d:
		for x in w:
			var open=tops[z*w+x]<.4
			for s in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				if not open and not joined.call(x,z,x+s.x,z+s.y):open=true
			if open:rim[z*w+x]=0.
	for turn in 3:
		for z in d:
			for x in w:
				var k=z*w+x
				if x>0:rim[k]=minf(rim[k],rim[k-1]+CELL)
				if z>0:rim[k]=minf(rim[k],rim[k-w]+CELL)
		for z in range(d-1,-1,-1):
			for x in range(w-1,-1,-1):
				var k=z*w+x
				if x<w-1:rim[k]=minf(rim[k],rim[k+1]+CELL)
				if z<d-1:rim[k]=minf(rim[k],rim[k+w]+CELL)
	var share=func(x:int,z:int)->float:
		if x<0 or z<0 or x>=w or z>=d:return 0.
		return sqrt(smoothstep(0.,SLOPE,rim[z*w+x]))
	# Deep snow evens out what stands on the metal.
	var even=tops.duplicate()
	for turn in 3:
		var was=even.duplicate()
		for z in range(1,d-1):
			for x in range(1,w-1):
				if rim[z*w+x]<CELL*.5:continue
				var k=z*w+x
				even[k]=(was[k]*2.+was[k-1]+was[k+1]+was[k-w]+was[k+w])/6.
	var points=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	var slopes=PackedVector2Array()
	var index=PackedInt32Array()
	var ids={}
	for z in d:
		for x in w:
			if tops[z*w+x]<.4:continue
			var h=tops[z*w+x]
			var side=func(sx:int,sz:int)->float:return tops[(z+sz)*w+x+sx] if joined.call(x,z,x+sx,z+sz) else h
			ids[z*w+x]=points.size()
			points.append(Vector3(low.x+x*CELL,h,low.z+z*CELL))
			var n=Vector3(side.call(-1,0)-side.call(1,0),2.*CELL,side.call(0,-1)-side.call(0,1)).normalized()
			normals.append(n)
			# Red: how much of the depth lies here, green: how far it is to an even surface, .5 for
			# none. Alpha marks it as the cover.
			colors.append(Color(share.call(x,z)*smoothstep(.35,.8,n.y),clampf(.5+(even[z*w+x]-h)*4.,0.,1.),0.,0.))
			slopes.append(Vector2(share.call(x+1,z)-share.call(x-1,z),share.call(x,z+1)-share.call(x,z-1))/(2.*CELL))
	for z in d-1:
		for x in w-1:
			var k=z*w+x
			if not (ids.has(k) and ids.has(k+1) and ids.has(k+w) and ids.has(k+w+1)):continue
			if not (joined.call(x,z,x+1,z) and joined.call(x,z,x,z+1) and joined.call(x+1,z+1,x+1,z) and joined.call(x+1,z+1,x,z+1)):continue
			index.append_array([ids[k],ids[k+1],ids[k+w],ids[k+1],ids[k+w+1],ids[k+w]])
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	arrays[Mesh.ARRAY_TEX_UV]=slopes
	arrays[Mesh.ARRAY_INDEX]=index
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.custom_aabb=mesh.get_aabb().grow(.8)
	return mesh
