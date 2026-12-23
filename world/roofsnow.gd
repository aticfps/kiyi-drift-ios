extends RefCounted
# What winter leaves on a house: snow in drifts by the pitch of the roof and the side of the
# sun, icicles under the eaves, drops when it thaws, and the bank that slid off before the
# wall. All of it lies flat in the mesh; world/house.gdshader raises it by what the weather
# has brought (world/climate.gd depth, shed and hang).
#
# Finish SNOW: the colour is no colour but r: how much of the depth lies here, in parts of
# MOST; g: how long it stays when it thaws; b: 1 for the bank at the foot of the wall.
# Finish ICE and DROP: r: how far this corner hangs down, in parts of 1.3 m; g: how much ice it takes to start.
const SNOW:=9.
const ICE:=14.
const DROP:=15.
const MOST:=2.5
# Metres of snow per centimetre of depth: what the drawing shows.
const RISE:=.0095

# How much lies on a slope: a steep roof sheds, a flat one keeps it all.
static func holds(pitch:float)->float:
	return lerpf(1.05,.62,smoothstep(.1,.62,pitch))

# From the eaves (0) to the ridge (1): it creeps down and piles up above the gutter, and
# the wind takes it from the ridge.
static func across(t:float,pitch:float)->float:
	var creep=smoothstep(.12,.5,pitch)
	return lerpf(1.,.82+.5*(1.-smoothstep(.0,.55,t)),creep)*(1.-.34*smoothstep(.72,1.,t))

# One slope. a, c: the ends of the eaves; d, e: the ends of the ridge above c and a (the same
# point twice for a hip). sun: 0..1 how much it faces the sun. lee: 0..1 out of the wind.
static func slope(b,rng:RandomNumberGenerator,a:Vector3,c:Vector3,d:Vector3,e:Vector3,sun:float,lee:float):
	var out=(((a+c)-(d+e))*Vector3(1,0,1)).normalized()
	var up=((d+e)-(a+c)).length()*.5
	var pitch=((d.y+e.y)-(a.y+c.y))*.5/maxf(.1,Vector2(((d+e)-(a+c)).x,((d+e)-(a+c)).z).length()*.5)
	var n=clampi(ceili(a.distance_to(c)/1.7),2,9)
	var m=clampi(ceili(up/1.3)+1,3,5)
	var seed_=rng.randf()*50.
	var keep=holds(pitch)*lerpf(1.08,.8,sun)*lerpf(.86,1.16,lee)
	# Two rows close to the edge: a rounded lip that hangs over it.
	var rows=[-.11/maxf(up,.5),.035]
	for j in range(1,m+1):rows.append(lerpf(.035,1.,float(j)/m))
	var at=[]
	var high=[]
	for j in rows.size():
		var t=rows[j]
		for i in n+1:
			var u=float(i)/n
			var p=a.lerp(c,u).lerp(e.lerp(d,u),maxf(0.,t))
			if t<0.:p+=out*.11
			var wave=1.+.17*sin(u*a.distance_to(c)*1.3+seed_)+.11*sin(t*up*2.1+u*3.+seed_*2.)
			at.append(p)
			high.append(clampf(keep*across(maxf(0.,t),pitch)*wave*(0. if j==0 else 1.),0.,MOST))
	sheet(b,at,high,n+1,rows.size(),func(k):
		var t=rows[k/(n+1)]
		return clampf(.62-.34*sun-.24*smoothstep(.6,1.,t)+.2*(1.-smoothstep(0.,.3,t)),0.,1.))
	# Along the gables one sees how deep it is.
	for i in [0,n]:
		for j in rows.size()-1:
			var k=j*(n+1)+i
			skirt(b,at[k] if i==0 else at[k+n+1],at[k+n+1] if i==0 else at[k],high[k] if i==0 else high[k+n+1],high[k+n+1] if i==0 else high[k],1. if out.cross(c-a).y>0. else -1.)

# A flat roof within its parapet: scoured in the middle, deep behind the wall the wind comes over.
static func terrace(b,rng:RandomNumberGenerator,hw:float,hd:float,y:float,wind:Vector2):
	var n=clampi(ceili(hw/1.4),3,8)
	var m=clampi(ceili(hd/1.4),3,7)
	var at=[]
	var high=[]
	var seed_=rng.randf()*50.
	for j in m+1:
		for i in n+1:
			var q=Vector2(lerpf(-1.,1.,float(i)/n),lerpf(1.,-1.,float(j)/m))
			at.append(Vector3(q.x*hw,y,q.y*hd))
			var edge=smoothstep(.45,1.,maxf(absf(q.x),absf(q.y)))
			high.append(clampf(.78+edge*(.35+.75*maxf(0.,-q.dot(wind)))+.16*sin(i*1.7+seed_)*sin(j*1.3+seed_),.3,MOST))
	sheet(b,at,high,n+1,m+1,func(k):return clampf(.35+.4*(high[k]-.7),0.,1.))

# A net of corners, `wide` to a row. The normals are those of deep snow.
static func sheet(b,at:Array,high:Array,wide:int,rows:int,stay:Callable):
	var top=[]
	for k in at.size():top.append(at[k]+Vector3.UP*high[k]*RISE*55.)
	var up=[]
	for k in at.size():
		var i=k%wide
		var j=k/wide
		var x=top[k+1 if i<wide-1 else k]-top[k-1 if i>0 else k]
		var z=top[k+wide if j<rows-1 else k]-top[k-wide if j>0 else k]
		var v=x.cross(z)
		up.append((v if v.y>0. else -v).normalized() if v.length()>.00001 else Vector3.UP)
	b.tag.x=SNOW
	for j in rows-1:
		for i in wide-1:
			var k=j*wide+i
			for f in [[k,k+1,k+wide+1],[k,k+wide+1,k+wide]]:
				var from=b.verts.size()
				if at[f[0]].distance_to(at[f[1]])<.02 or at[f[1]].distance_to(at[f[2]])<.02:continue
				# Up is up, whichever way round the slope was given.
				if (at[f[1]]-at[f[0]]).cross(at[f[2]]-at[f[0]]).y<0.:f=[f[0],f[2],f[1]]
				b.tri(at[f[0]],at[f[1]],at[f[2]],Color.WHITE)
				for o in 3:
					var w=f[[0,2,1][o]]
					b.normals[from+o]=up[w]
					b.colors[from+o]=Color(high[w]/MOST,stay.call(w),0.)
	b.tag.x=0.

static func skirt(b,a:Vector3,c:Vector3,ha:float,hc:float,turn:float):
	if a.distance_to(c)<.02:return
	b.tag.x=SNOW
	var from=b.verts.size()
	var side=(c-a).cross(Vector3.UP).normalized()*turn
	b.quad(a,c,c+Vector3.UP,a+Vector3.UP,Color.WHITE)
	for k in range(from,b.verts.size()):
		var on_a=b.verts[k].is_equal_approx(a) or b.verts[k].is_equal_approx(a+Vector3.UP)
		var foot=b.verts[k].is_equal_approx(a) or b.verts[k].is_equal_approx(c)
		b.verts[k]=a if on_a else c
		b.normals[k]=side
		b.colors[k]=Color(0. if foot else (ha if on_a else hc)/MOST,.5,0.)
	b.tag.x=0.

# Along an edge from a to c. sun: there it melts by day and freezes again at night.
static func icicles(b,rng:RandomNumberGenerator,a:Vector3,c:Vector3,sun:float,share:=.85,longest:=1.):
	var run=c-a
	var long=run.length()
	var along=run/maxf(long,.01)
	var side=Vector3(along.z,0.,-along.x)
	var x=rng.randf()*.3
	var seed_=rng.randf()*30.
	while x<long:
		# In groups, where the water gathers.
		var here=.5+.5*sin(x*1.9+seed_)
		if rng.randf()<share*(.35+.65*here):
			var p=a+along*x
			var r=rng.randf_range(.045,.085)
			var far=clampf(rng.randf_range(.2,.95)*(.4+.85*here)*lerpf(.8,1.15,sun)*longest,.05,1.)
			b.tag.x=ICE
			var ring=[p+along*r,p-along*r*.6+side*r,p-along*r*.6-side*r]
			var late=rng.randf()*.55
			for k in 3:
				var from=b.verts.size()
				b.tri(ring[k],p,ring[(k+1)%3],Color.WHITE)
				var n=((ring[k]+ring[(k+1)%3])*.5-p).normalized()
				for o in 3:
					b.normals[from+o]=n
					b.colors[from+o]=Color(far if b.verts[from+o].is_equal_approx(p) else 0.,late,0.)
			if rng.randf()<.3:
				b.tag.x=DROP
				var from=b.verts.size()
				b.tri(p-along*.022,p+along*.022,p+Vector3.UP*.09,Color.WHITE)
				for o in 3:b.colors[from+o]=Color(far,rng.randf(),0.)
				var phase=rng.randf()
				for o in 3:b.colors[from+o].b=phase
		x+=rng.randf_range(.14,.36)
	b.tag.x=0.

# What came down from a steep roof lies along the wall, but not before a door.
static func bank(b,rng:RandomNumberGenerator,a:Vector3,c:Vector3,out:Vector3,doors:Array):
	var long=a.distance_to(c)
	var n=clampi(ceili(long/1.1),2,14)
	var at=[]
	var high=[]
	for row in 3:
		for i in n+1:
			var u=float(i)/n
			var p=a.lerp(c,u)
			var free=1.
			for d in doors:free=minf(free,smoothstep(.9,1.8,Vector2(p.x-d.x,p.z-d.y).length()))
			var ends=smoothstep(0.,.12,u)*(1.-smoothstep(.88,1.,u))
			var wave=.75+.3*sin(i*2.1+a.x)+.2*rng.randf()
			at.append(p+out*[.02,.55,1.2][row]*lerpf(.7,1.,wave))
			high.append(clampf([1.15,1.5,0.][row]*wave*free*ends,0.,MOST))
	var from=b.verts.size()
	sheet(b,at,high,n+1,3,func(_k):return .9)
	for k in range(from,b.verts.size()):b.colors[k].b=1.
