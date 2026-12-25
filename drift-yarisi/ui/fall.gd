extends Control
# Yağan her şey: yağmur, kar, dolu, savrulan toz. Çizim oyundaki drive/touch.gd'den gelir: piksel
# görünümün karelerine oturur, kamera kayınca yerinde kalır, gece ancak ışıkta görünür.
const MAX_FLAKES:=330
const FLAKE:=preload("res://art/flake.tres")
# Üç uzaklık: yere göre kayma, boy, saydamlık, düşme hızı.
const FLAKE_LAYERS:=[[.78,.55,.45,.55],[.9,.85,.68,.8],[1.05,1.35,.9,1.15]]
const RAIN_PER_LAYER:=104
const STONES:=230
const SQUARES:=Vector2i(24,12)
var game
var had:=false

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE

func _process(_dt):
	var now=busy()
	if now or had:queue_redraw()
	had=now

func busy()->bool:
	if game.circuit==null or game.mode=="garage":return false
	return rain_count()+flake_count()+stone_count()>0 or dusty()>.05

func rain_count()->int:
	var c=game.sky.climate
	return int(game.sky.weather.rain*RAIN_PER_LAYER*(1.+(1.15 if c.kind==c.FLOOD else .7)*c.severe))
func flake_count()->int:return int(game.sky.weather.snowfall*MAX_FLAKES)
func stone_count()->int:return int(game.sky.weather.hail*STONES)
func dusty()->float:
	var c=game.sky.climate
	return c.severe*float(c.kind==c.GALE)

func _draw():
	if not busy():return
	draw_rain()
	draw_snow()
	draw_hail()
	draw_dust()

func texel()->float:
	return size.y/game.pixel.material.get_shader_parameter("lines") if game.pixel.visible else 0.

# Ekrandan yere: köşe ve piksel başına adım.
func ground_map()->Array:
	var c=game.camera
	var floor_y=game.aim.y+.6
	var spot=func(p:Vector2)->Vector2:
		var from=c.project_ray_origin(p)
		var dir=c.project_ray_normal(p)
		var q=from+dir*((floor_y-from.y)/dir.y)
		return Vector2(q.x,q.z)
	var o=spot.call(Vector2.ZERO)
	return [o,(spot.call(Vector2(100,0))-o)*.01,(spot.call(Vector2(0,100))-o)*.01]

func draw_snow():
	var count=flake_count()
	if count==0:return
	var w=game.sky.weather
	var t=w.clock
	var scale_px=size.y/720.
	var eye=w.travel*size.y
	var step=texel()
	var blind=game.day.pitch()
	var glow=(.55+.45*(1.-game.day.night()))*(1.-.3*blind)
	var dark=blind>.02
	if dark:look_for_light()
	var drift=w.drift*70.*scale_px
	var dots=[PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
	var tints=[PackedColorArray(),PackedColorArray(),PackedColorArray()]
	for i in count:
		var of=FLAKE_LAYERS[i%3]
		var seed_=fposmod(i*.6180339,1.)
		var fall=(34.+30.*seed_)*of[3]*scale_px
		var sway=(9.+8.*seed_)*scale_px*sin(t*(.7+.6*seed_)+i*1.7)
		var x0=fposmod(i*149.81+drift*of[3]+sway-eye.x*of[0],size.x+24.)-12.
		var y0=fposmod(i*57.17+t*fall-eye.y*of[0],size.y+24.)-12.
		var col=Color(1.,1.,1.,of[2]*(.75+.25*seed_))*Color(glow,glow,glow*1.04,1.)
		if dark:
			var hit=shone(x0,y0)*blind
			if hit>.02:col=col.lerp(Color(1.,.95,.84,col.a),hit)
		if step>0.:
			# Üç boyun her biri tek çağrıda, kısa kalın çizgiler olarak.
			var big=[1,2,2 if seed_<.6 else 3][i%3]
			var at=Vector2(floorf(x0/step),floorf(y0/step)+big*.5)*step
			dots[big-1].append(at)
			dots[big-1].append(at+Vector2(step*big,0.))
			tints[big-1].append(col)
		else:
			var r=(1.5+1.6*seed_)*of[1]*scale_px
			draw_texture_rect(FLAKE,Rect2(x0-r*2.,y0-r*2.,r*4.,r*4.),false,col)
	for k in 3:
		if not tints[k].is_empty():draw_multiline_colors(dots[k],tints[k],step*(k+1))

func draw_rain():
	var w=game.sky.weather
	var count=rain_count()
	if count>0:streaks(count,Vector2(124.,768.),Vector2(.32*w.wind.x*(1.+w.gust),1.),Color(.76,.87,1.,.28))
	# Tipide savrulan kar yere neredeyse koşut gider.
	count=int(w.snowfall*game.sky.climate.severe*RAIN_PER_LAYER*1.5)
	if count>0:streaks(count,Vector2(150.,260.),Vector2(1.9*signf(w.wind.x),.42),Color(.93,.96,1.,.3))

# Dolu: neredeyse dik iner, düştüğü yerde iki kez seker.
func draw_hail():
	var count=stone_count()
	if count==0:return
	var w=game.sky.weather
	streaks(ceili(count*.3),Vector2(60.,1500.),Vector2(.12*w.wind.x,.62),Color(.93,.96,1.,.42))
	var scale_px=size.y/720.
	var step=texel() if game.pixel.visible else maxf(1.5,2.4*scale_px)
	var eye=w.travel*size.y
	var blind=game.day.pitch()
	var glow=(.6+.4*(1.-game.day.night()))*(1.-.35*blind)
	var wide=size+Vector2(24.,24.)
	var small=PackedVector2Array()
	var big=PackedVector2Array()
	for i in count:
		var seed_=fposmod(i*.6180339,1.)
		# Her tanenin kendi temposu var; her seferinde başka yere düşer.
		var beat=w.clock*(1.5+.7*seed_)+i*.377
		var n=floorf(beat)
		var t=beat-n
		var at=Vector2(fposmod(i*149.81+n*271.3-eye.x,wide.x),fposmod(i*57.17+n*183.7-eye.y,wide.y))-Vector2(12.,12.)
		if t<.72:
			var a=t/.45 if t<.45 else (t-.45)/.27
			var high=(15.+15.*seed_)*(1. if t<.45 else .3)*4.*a*(1.-a)
			at+=Vector2((fposmod(i*.37+n*.71,1.)-.5)*30.*t,-high)*scale_px
		if blind>.6 and shone(at.x,at.y)<.08:continue
		at=(at/step).floor()*step
		var to=big if i%4==0 else small
		to.append(at)
		to.append(at+Vector2(step*(2. if i%4==0 else 1.),0.))
	var col=Color(.95,.98,1.,.95)*Color(glow,glow,glow,1.)
	if not small.is_empty():draw_multiline(small,col,step)
	if not big.is_empty():draw_multiline(big,col,step*2.)

# Kuru fırtına: uzun toz çizgileri, yuvarlanan yaprak ve saman.
func draw_dust():
	var gale=dusty()
	if gale<.05:return
	var w=game.sky.weather
	var c=game.sky.climate
	var way=signf(w.wind.x) if w.wind.x!=0. else 1.
	if w.dust>.05:streaks(int(w.dust*RAIN_PER_LAYER*.75),Vector2(330.,46.),Vector2(2.3*way,.16),Color(.86,.74,.54,.26))
	var scale_px=size.y/720.
	var step=texel() if game.pixel.visible else maxf(1.5,2.4*scale_px)
	var eye=w.travel*size.y
	var light=(.5+.5*(1.-game.day.night()))*(1.-.4*game.day.pitch())
	var wide=size+Vector2(60.,60.)
	var dots=PackedVector2Array()
	var tints=PackedColorArray()
	var kinds=[Color("b98a3e"),Color("8f5a2a"),Color("a7a04e"),Color("6e5a3a")] if c.season()!=3 and c.season()!=0 else [Color("8c9a4c"),Color("b3a35c"),Color("6e7f3c"),Color("9a7a48")]
	for i in int(gale*46.*(1.-.5*c.bare)):
		var seed_=fposmod(i*.6180339,1.)
		var run=w.drift*(230.+150.*seed_)*scale_px
		var hop=absf(sin(w.clock*(1.7+1.6*seed_)+i*2.1))
		var at=Vector2(fposmod(i*211.7+run-eye.x,wide.x),fposmod(i*97.3+w.clock*(12.+22.*seed_)*scale_px-eye.y,wide.y))-Vector2(30.,30.)-Vector2(0.,hop*30.*scale_px)
		at=(at/step).floor()*step
		var turn=int(w.clock*(7.+4.*seed_)+i)%3
		dots.append(at)
		dots.append(at+(Vector2(step*2.,0.) if turn==0 else (Vector2(step,step) if turn==1 else Vector2(step,0.))))
		tints.append(kinds[i%4]*Color(light,light,light,1.))
	if not dots.is_empty():draw_multiline_colors(dots,tints,step)

# Bir katın çizgileri hep birlikte kayar: görüntüden biraz büyük bir yaprak bir kez dizilir,
# kenarından yinelenerek itilir.
var sheets:={}
var sheets_for:=[]
func sheet(k:int,count:int,lean:Vector2,step:float,scale_px:float)->PackedVector2Array:
	var now=[size,step]
	if sheets_for!=now or sheets.size()>40:
		sheets_for=now
		sheets.clear()
	var key=[k,count,lean]
	if sheets.has(key):return sheets[key]
	var depth=.68+k*.22
	var lines=PackedVector2Array()
	lines.resize(count*2)
	for i in count:
		var id=i*3+k
		var a=Vector2(fposmod(id*293.77,size.x+48.),fposmod(id*147.41+sin(id*7.17)*151.,size.y+48.))
		lines[i*2]=(a/step).floor()*step
		lines[i*2+1]=((a+lean*(11.+10.*fposmod(id*.618,1.))*depth*scale_px)/step).floor()*step
	sheets[key]=lines
	return lines

# Görüntünün hangi karesi ne kadar aydınlık; her karede iki sıraya yeniden bakılır. Tek tek her
# damlaya ve tanesine bakmak telefonda pahalıdır.
var shine:=PackedFloat32Array()
var light_row:=0
var looked:=-1
func look_for_light():
	if looked==Engine.get_process_frames():return
	looked=Engine.get_process_frames()
	var all=shine.is_empty()
	if all:shine.resize(SQUARES.x*SQUARES.y)
	var cell=size/Vector2(SQUARES)
	var ground=ground_map()
	for k in SQUARES.y if all else 2:
		light_row=(light_row+1)%SQUARES.y
		for x in SQUARES.x:
			var q=ground[0]+ground[1]*((x+.5)*cell.x)+ground[2]*((light_row+.5)*cell.y)
			shine[light_row*SQUARES.x+x]=game.lamps.lit(q.x,q.y)

func shone(x:float,y:float)->float:
	var i=int(x/size.x*SQUARES.x)
	var j=int(y/size.y*SQUARES.y)
	return shine[j*SQUARES.x+i] if i>=0 and j>=0 and i<SQUARES.x and j<SQUARES.y else 0.

# pace: rüzgârla yana ve saniyede aşağı kaç piksel. lean: bir çizginin yönü.
func streaks(count:int,pace:Vector2,lean:Vector2,tint:Color):
	var w=game.sky.weather
	var scale_px=size.y/720.
	var eye=w.travel*size.y
	var step=texel() if game.pixel.visible else 1.
	var blind=game.day.pitch()
	var light=(.54+.46*(1.-game.day.night()))*(1.-.35*blind)
	if blind>.02:look_for_light()
	var wide=size+Vector2(48.,48.)
	# Görülmeyecek kadar küçük adımlarla: yapraklar uzun süre kullanılsın.
	count=ceili(count/8.)*8
	lean.x=snappedf(lean.x,.06)
	for k in 3:
		var depth=.68+k*.22
		var offset=Vector2(w.drift*pace.x,w.clock*pace.y)*depth*scale_px-eye*depth
		offset=(Vector2(fposmod(offset.x,wide.x),fposmod(offset.y,wide.y))/step).floor()*step
		var lines=sheet(k,count,lean,step,scale_px)
		var col=Color(tint.r*light,tint.g*light,tint.b*light,tint.a+.095*k)
		var thick=maxf(1.,scale_px*(.86+k*.29))
		for q in 4:
			draw_set_transform(offset-Vector2(24.,24.)-Vector2(wide.x*(q%2),wide.y*(q/2)))
			draw_multiline(lines,col,thick)
		draw_set_transform(Vector2.ZERO)
		if blind<=.02:continue
		var seen=PackedVector2Array()
		for i in range(0,count*2,2):
			var a=lines[i]+offset
			if a.x>=wide.x:a.x-=wide.x
			if a.y>=wide.y:a.y-=wide.y
			a-=Vector2(24.,24.)
			if shone(a.x,a.y)*blind<.12:continue
			seen.append(a)
			seen.append(a+lines[i+1]-lines[i])
		if not seen.is_empty():draw_multiline(seen,Color(1.,.93,.78,tint.a*1.1+.1*k),thick)
