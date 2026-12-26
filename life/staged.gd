extends RefCounted
# A movement that has to fit something: a car seat, a door. Written down as where hip, feet and
# hands are at each moment, in metres of the thing itself, so that a hand lies on the handle and
# a foot stays where it was set down. life/motion.gd puts it on the figure.
#
# A track is [[second, value], ...]. "hip" Vector3, "yaw" radians, "tilt" how far he goes with
# the thing when it stands aslope, "turns" {joint angle of life/figure.gd: track}, "feet" and
# "hands" two each, left and right: feet [second, Vector3 of the sole], hands [second, place or
# the name of one in "spots", how firmly].
const F=preload("res://life/figure.gd")

# A curve through the keys, at rest at both ends.
static func at(track:Array,t:float):
	var n=track.size()
	if t<=track[0][0]:return track[0][1]
	if t>=track[n-1][0]:return track[n-1][1]
	var i=0
	while track[i+1][0]<t:i+=1
	var a=track[i]
	var b=track[i+1]
	var d=b[0]-a[0]
	var u=(t-a[0])/d
	var m=(b[1]-track[i-1][1])/(b[0]-track[i-1][0])*d if i>0 else (b[1]-a[1])*0.
	var k=(track[i+2][1]-a[1])/(track[i+2][0]-a[0])*d if i<n-2 else (b[1]-a[1])*0.
	return a[1]*(1.+2.*u)*(1.-u)*(1.-u)+m*u*(1.-u)*(1.-u)+b[1]*u*u*(3.-2.*u)-k*u*u*(1.-u)

# A foot rests on a key until the next one begins to differ, and goes there in an arch. How high
# it is lifted over the higher of the two is the third number of the key it goes to.
static func step(track:Array,t:float)->Vector3:
	var n=track.size()
	if t<=track[0][0]:return track[0][1]
	if t>=track[n-1][0]:return track[n-1][1]
	var i=0
	while track[i+1][0]<t:i+=1
	var a:Vector3=track[i][1]
	var b:Vector3=track[i+1][1]
	if a==b:return a
	var u:float=(t-track[i][0])/(track[i+1][0]-track[i][0])
	var out=a.lerp(b,smoothstep(0.,1.,u))
	# Up first and then across: there is a sill in the way.
	out.y=lerpf(a.y,b.y,smoothstep(0.,.55,u) if b.y>a.y else smoothstep(.45,1.,u))
	out.y+=sin(PI*u)*(track[i+1][2] if track[i+1].size()>2 else .07)
	return out

static func hand(track:Array,t:float,spots:Dictionary)->Array:
	var n=track.size()
	if n==0 or t<=track[0][0]:return [Vector3.ZERO,0.] if n==0 else [place(track[0][1],spots),track[0][2]]
	if t>=track[n-1][0]:return [place(track[n-1][1],spots),track[n-1][2]]
	var i=0
	while track[i+1][0]<t:i+=1
	var u=smoothstep(0.,1.,(t-track[i][0])/(track[i+1][0]-track[i][0]))
	return [place(track[i][1],spots).lerp(place(track[i+1][1],spots),u),lerpf(track[i][2],track[i+1][2],u)]

static func place(what,spots:Dictionary)->Vector3:
	return what if what is Vector3 else spots[what]

# The same from the other side.
const TURNED:=[F.YAW,F.ROLL,F.TWIST,F.LEAN,F.LOOK,F.TILT]
static func other(v):
	if v is Vector3:return Vector3(-v.x,v.y,v.z)
	return v
static func mirrored(p:Dictionary)->Dictionary:
	var out=p.duplicate(true)
	for k in out.hip:k[1]=other(k[1])
	for k in out.yaw:k[1]=-k[1]
	for a in TURNED:
		if out.turns.has(a):for k in out.turns[a]:k[1]=-k[1]
	for what in ["feet","hands"]:
		out[what]=[out[what][1],out[what][0]]
		for track in out[what]:
			for k in track:k[1]=other(k[1])
	return out

# Faster or slower as a whole.
static func paced(p:Dictionary,by:float)->Dictionary:
	var out=p.duplicate(true)
	var all=[out.door,out.hip,out.yaw,out.tilt]+out.turns.values()+out.feet+out.hands
	for track in all:for k in track:k[0]*=by
	for k in p:
		if p[k] is float:out[k]=p[k]*by
	return out
