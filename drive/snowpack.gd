extends RefCounted
# 32 m tiles, 12.5 cm samples. Physics and shading share the same tracks.
const N=256
const SCALE=8.
const LIMIT=40
var tiles={}
var atlas=Image.create(N*3,N*3,false,Image.FORMAT_R8)
var texture=ImageTexture.create_from_image(atlas)
var origin=Vector2i(999,999)
var dirty={}
var cooldown=0.
var last=[]

func clear():
	tiles.clear()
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

func print_wheels(points:Array,slip:float):
	if last.is_empty():
		last=points.duplicate()
		return
	var radius=1.82+.55*slip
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

func upload(material,p:Vector2,dt:float):
	cooldown-=dt
	var corner=Vector2i((p/32.).floor())-Vector2i.ONE
	if corner!=origin:
		origin=corner
		atlas.fill(Color.BLACK)
		for key in tiles:dirty[key]=true
		material.set_shader_parameter("track_corner",Vector2(origin)*32.)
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
