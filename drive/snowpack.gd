extends RefCounted
# 32 m tiles, 12.5 cm samples. Physics and shading share the same tracks.
const N=256
const SCALE=8.
const LIMIT=64
var tiles={}
var atlas=Image.create(N*3,N*3,false,Image.FORMAT_R8)
var texture=ImageTexture.create_from_image(atlas)
var origin=Vector2i(999,999)
var dirty={}
var cooldown=0.
var last=[]

func clear():
	tiles.clear()
	owed.clear()
	dirty.clear()
	last.clear()
	origin=Vector2i(999,999)
	cooldown=0.

func packed_at(p:Vector2)->float:
	var q=Vector2i((p*SCALE).floor())
	var key=Vector2i(q.x>>8,q.y>>8)
	if not tiles.has(key):return 0.
	return tiles[key][(q.y&255)*N+(q.x&255)]/255.

func press(q:Vector2i,load_strength:int):
	var key=Vector2i(q.x>>8,q.y>>8)
	if not tiles.has(key):
		if tiles.size()>=LIMIT:
			var oldest=tiles.keys()[0]
			tiles.erase(oldest)
			dirty[oldest]=true
		var data=PackedByteArray()
		data.resize(N*N)
		tiles[key]=data
	var index=(q.y&255)*N+(q.x&255)
	var old:int=tiles[key][index]
	if old>=255:return
	tiles[key][index]=mini(255,old+load_strength)
	dirty[key]=true

# Feet and paws. state: [where it trod last, which foot]. gauge: how far each foot is from
# the middle, foot: half its width and length, every: metres from one step to the next.
# In deep snow the feet drag from hole to hole. brush: how much the legs lay over of high
# grass between the steps.
func tread(state:Array,p:Vector2,gauge:float,foot:Vector2,every:float,depth:float,weight:=235,brush:=0):
	if state.is_empty():
		state.append_array([p,1.])
		return
	var way=p-state[0]
	var far=way.length()
	if far<every:return
	if far>every*4.:
		state[0]=p
		return
	way/=far
	var side=way.orthogonal()*gauge*state[1]
	if brush>0:
		var n=ceili(far*SCALE)
		for i in n:
			var mid=state[0].lerp(p,(i+.5)/n)*SCALE
			for k in range(-2,3):press(Vector2i((mid+way.orthogonal()*k).floor()),brush/(1+absi(k)))
	var to=(p+side)*SCALE
	if depth>16.:
		var from=(state[0]+side)*SCALE
		var n=ceili(from.distance_to(to))
		var drag=int(lerpf(20.,110.,smoothstep(16.,45.,depth)))
		for i in n:press(Vector2i(from.lerp(to,float(i)/n).floor()),drag)
	var r=foot*SCALE
	var reach=ceili(maxf(r.x,r.y))+1
	var center=Vector2i(to.floor())
	for y in range(-reach,reach+1):
		for x in range(-reach,reach+1):
			var q=center+Vector2i(x,y)
			var d=Vector2(q)+Vector2(.5,.5)-to
			var e=Vector2(d.cross(way)/r.x,d.dot(way)/r.y).length()
			if e<1.35:press(q,int(weight*(1.-smoothstep(.75,1.35,e))))
	state[0]=p
	state[1]=-state[1]

# depth: how deep the snow lies, cm. From some 20 on the floor of the car drags through it.
func print_wheels(points:Array,slip:float,depth:=0.):
	if last.is_empty():
		last=points.duplicate()
		return
	var radius=1.82+.55*slip
	if depth>19. and last[1].distance_to(points[1])<2.5:
		var n=ceili(last[1].distance_to(points[1])*SCALE)
		var belly=int(lerpf(6.,46.,smoothstep(19.,50.,depth)))
		for i in n:
			var t=float(i)/n
			var a=last[1].lerp(points[1],t)*SCALE
			var b=last[3].lerp(points[3],t)*SCALE
			for k in range(2,12):press(Vector2i(a.lerp(b,k/14.).floor()),belly)
	for j in 4:
		var a:Vector2=last[j]*SCALE
		var b:Vector2=points[j]*SCALE
		var count=ceili(a.distance_to(b))
		if count<2:continue
		if count>22:
			last[j]=points[j]
			continue
		for i in count:
			var point=a.lerp(b,float(i+1)/count)
			var center=Vector2i(point.floor())
			for y in range(-2,3):
				for x in range(-2,3):
					var q=center+Vector2i(x,y)
					var d=point.distance_to(Vector2(q)+Vector2(.5,.5))
					if d<radius:press(q,int((radius-d)*(37.+7.*slip)))
		last[j]=points[j]

func upload(materials:Array,p:Vector2,dt:float):
	cooldown-=dt
	var corner=Vector2i((p/32.).floor())-Vector2i.ONE
	if corner!=origin:
		origin=corner
		atlas.fill(Color.BLACK)
		for key in tiles:dirty[key]=true
		for m in materials:m.set_shader_parameter("track_corner",Vector2(origin)*32.)
	elif cooldown>0. or dirty.is_empty():return
	for key in dirty:
		var xy:Vector2i=key-origin
		if xy.x<0 or xy.y<0 or xy.x>2 or xy.y>2:continue
		if tiles.has(key):
			var tile=Image.create_from_data(N,N,false,Image.FORMAT_R8,tiles[key])
			atlas.blit_rect(tile,Rect2i(0,0,N,N),xy*N)
		else:atlas.fill_rect(Rect2i(xy*N,Vector2i(N,N)),Color.BLACK)
	dirty.clear()
	texture.update(atlas)
	cooldown=1./24.

# Falling snow fills the ruts. One tile per call, so the cost is spread over frames;
# `rate` is the share of a rut filled per second. Small steps would vanish in 8-bit
# rounding, so each tile saves up its share and applies it in larger steps.
var fill_cursor:=0
var owed={}
func fill(rate:float,dt:float):
	if tiles.is_empty() or rate<=0.:return
	fill_cursor=(fill_cursor+1)%tiles.size()
	var key=tiles.keys()[fill_cursor]
	var share=owed.get(key,0.)+rate*dt*tiles.size()
	if share<.04:
		owed[key]=share
		return
	owed.erase(key)
	var img=Image.create_from_data(N,N,false,Image.FORMAT_R8,tiles[key])
	img.adjust_bcs(clampf(1.-share,0.,1.),1.,1.)
	tiles[key]=img.get_data()
	dirty[key]=true
