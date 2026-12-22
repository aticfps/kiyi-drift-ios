extends RefCounted
# The way to somewhere from every square of a small map, around walls and through the
# weakest of them. Filled in on the main thread, solved on another.
const FAR:=1<<20
const RING:=256
var wide:=0
var deep:=0
var size:=1.
# World or house coordinates of the low corner.
var from:=Vector2.ZERO
# 1 where nobody can stand.
var solid:PackedByteArray
# What it costs to get from a square to the next one in x, and in y: 0 when it is open.
var right:PackedByteArray
var down:PackedByteArray
var dist:PackedInt32Array
# Squares to reach, with what is added there: [[index, cost], ..]
var goals=[]
var ready:=false

func _init(corner:Vector2,w:int,h:int,step:float):
	from=corner
	wide=w
	deep=h
	size=step
	solid.resize(w*h)
	right.resize(w*h)
	down.resize(w*h)

func index(p:Vector2)->int:
	var c=((p-from)/size).floor()
	return -1 if c.x<0. or c.y<0. or c.x>=wide or c.y>=deep else int(c.y)*wide+int(c.x)

func middle(i:int)->Vector2:
	return from+Vector2(i%wide+.5,i/wide+.5)*size

func disc(p:Vector2,r:float):
	var a=((p-Vector2(r,r)-from)/size-Vector2(.5,.5)).ceil()
	var b=((p+Vector2(r,r)-from)/size-Vector2(.5,.5)).floor()
	for y in range(maxi(0,int(a.y)),mini(deep-1,int(b.y))+1):
		for x in range(maxi(0,int(a.x)),mini(wide-1,int(b.x))+1):
			if (from+Vector2(x+.5,y+.5)*size).distance_squared_to(p)<r*r:solid[y*wide+x]=1

func rect(o:Rect2):
	var a=((o.position-from)/size-Vector2(.5,.5)).ceil()
	var b=((o.end-from)/size-Vector2(.5,.5)).floor()
	for y in range(maxi(0,int(a.y)),mini(deep-1,int(b.y))+1):
		for x in range(maxi(0,int(a.x)),mini(wide-1,int(b.x))+1):solid[y*wide+x]=1

func aim(p:Vector2,cost:=0):
	var i=index(p)
	if i<0:return
	# Whatever is there: the goal itself can always be reached.
	solid[i]=0
	goals.append([i,cost])

# Rings of equal distance around the goals, in the order of their distance.
func solve():
	dist.resize(wide*deep)
	dist.fill(FAR)
	var rings=[]
	rings.resize(RING)
	for i in RING:rings[i]=[]
	var waiting=0
	for g in goals:
		if g[1]<dist[g[0]]:
			dist[g[0]]=g[1]
			rings[g[1]%RING].append(g[0])
			waiting+=1
	var d=0
	while waiting>0:
		var ring=rings[d%RING]
		var k=0
		while k<ring.size():
			var i=ring[k]
			k+=1
			waiting-=1
			if dist[i]!=d:continue
			var x=i%wide
			var y=i/wide
			for side in 4:
				var j=i
				var cost=2
				match side:
					0:
						if x==wide-1:continue
						j=i+1
						cost+=right[i]
					1:
						if x==0:continue
						j=i-1
						cost+=right[j]
					2:
						if y==deep-1:continue
						j=i+wide
						cost+=down[i]
					3:
						if y==0:continue
						j=i-wide
						cost+=down[j]
				if solid[j]==1 or dist[j]<=d+cost:continue
				dist[j]=d+cost
				rings[(d+cost)%RING].append(j)
				waiting+=1
		rings[d%RING]=[]
		d+=1
	ready=true

# From this square on: [index of the next one, what stands between]. Empty without a way.
func next(p:Vector2)->Array:
	var i=index(p)
	if i<0 or not ready:return []
	var here=dist[i]
	if here==0:return []
	var x=i%wide
	var y=i/wide
	var best=-1
	var cost=0
	var least=here
	var open=[false,false,false,false]
	for side in 4:
		var j=i
		var c=0
		match side:
			0:
				if x==wide-1:continue
				j=i+1
				c=right[i]
			1:
				if x==0:continue
				j=i-1
				c=right[j]
			2:
				if y==deep-1:continue
				j=i+wide
				c=down[i]
			3:
				if y==0:continue
				j=i-wide
				c=down[j]
		if solid[j]==1:continue
		open[side]=c==0
		# Whoever stands in a wall square goes to the nearest free one.
		if dist[j]+c<least or best<0 and here>=FAR and dist[j]<FAR:
			least=dist[j]+c
			best=j
			cost=c
	for q in [[0,2],[0,3],[1,2],[1,3]]:
		if not open[q[0]] or not open[q[1]]:continue
		var j=i+(1 if q[0]==0 else -1)+(wide if q[1]==2 else -wide)
		if solid[j]==1 or dist[j]>=least:continue
		# No squeezing between two walls that meet at the corner.
		var side_x=i+(1 if q[0]==0 else -1)
		var c=down[mini(side_x,j)]
		if c>0:continue
		least=dist[j]
		best=j
		cost=0
	return [] if best<0 else [best,cost]
