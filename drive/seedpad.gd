extends RefCounted
# Choosing a world by its number: dice, keys to type it, copy and paste, and a small map of
# what it looks like. Drawn on drive/touch.gd, for life/maker.gd and drive/worlds.gd.
const Genesis=preload("res://world/genesis.gd")
const WIDE:=520.
const MAP:=204.
# Metres across the small map, and how many points of it are worked out.
const ACROSS:=15000.
const POINTS:=136

var hud
var code:=Genesis.HOME
# What has been typed so far; "" while nobody types.
var typed:=""
var typing:=false
var said:=""
var at:=Vector2.ZERO
# code -> {"tex","cities"}; the one that is being drawn: [code, task, box].
var maps:={}
var job:=[]

func setup(to):hud=to

func choose(c:int):
	code=Genesis.fit(c)
	typing=false
	typed=""

func field()->Rect2:return Rect2(at+Vector2(0,18),Vector2(300,46))
func button(i:int)->Rect2:return Rect2(at+Vector2(153*(i%2),74+46*(i/2)),Vector2(147,40))
func key(i:int)->Rect2:return Rect2(at+Vector2(101*(i%3),70+34*(i/3)),Vector2(98,32))
func map_box()->Rect2:return Rect2(at+Vector2(316,0),Vector2(MAP,MAP))

const BUTTONS:=[["dice","RASTGELE"],["home","İLK DÜNYA"],["copy","KOPYALA"],["paste","YAPIŞTIR"]]
const KEYS:=["1","2","3","4","5","6","7","8","9","SİL","0","TAMAM"]

func touch(p:Vector2)->bool:
	if field().grow(3).has_point(p):
		typing=not typing
		typed=""
		said=""
		return true
	if typing:
		for i in KEYS.size():
			if key(i).grow(1).has_point(p):
				press(KEYS[i])
				return true
		if map_box().has_point(p):settle()
		return false
	for i in BUTTONS.size():
		if button(i).grow(2).has_point(p):
			do(BUTTONS[i][0])
			return true
	return false

func press(k:String):
	match k:
		"SİL":typed=typed.left(-1)
		"TAMAM":settle()
		_:if typed.length()<10:typed+=k

# A keyboard, where there is one.
func strike(e:InputEventKey)->bool:
	if e.keycode==KEY_V and e.is_command_or_control_pressed():do("paste")
	elif e.keycode==KEY_C and e.is_command_or_control_pressed():do("copy")
	elif e.unicode>=48 and e.unicode<58:
		typing=true
		press(char(e.unicode))
	elif typing and e.keycode==KEY_BACKSPACE:press("SİL")
	elif typing and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_ESCAPE]:settle()
	else:return false
	return true

func settle():
	var n=Genesis.read(typed)
	typing=false
	typed=""
	if n>0:code=n

func do(what:String):
	said=""
	match what:
		"dice":choose(Genesis.any())
		"home":choose(Genesis.HOME)
		"copy":
			DisplayServer.clipboard_set(str(code))
			said="Kopyalandı"
		"paste":
			var n=Genesis.read(DisplayServer.clipboard_get().left(200))
			if n>0:choose(n)
			else:said="Panoda bir şey yok"

# --- The small map ----------------------------------------------------------------------

func collect():
	if job.is_empty() or not job[2].has("cities"):return
	finish()

func finish():
	if job.is_empty():return
	WorkerThreadPool.wait_for_task_completion(job[1])
	var got=job[2]
	if maps.size()>12:maps.clear()
	maps[job[0]]={"tex":ImageTexture.create_from_image(got.img),"cities":got.cities}
	job=[]
	hud.queue_redraw()

func map_of(c:int)->Dictionary:
	collect()
	if maps.has(c):return maps[c]
	if job.is_empty():
		var box={}
		job=[c,WorkerThreadPool.add_task(func():
			box.merge(Genesis.Glimpse.new(c).picture(POINTS,ACROSS))
			hud.queue_redraw.call_deferred(),false,"glimpse"),box]
	return {}

func draw_map(r:Rect2,c:int):
	hud.frame(r.grow(2),Color("173a4b"),hud.RIM,6)
	var m=map_of(c)
	if m.is_empty():
		hud.label(r.get_center()+Vector2(0,4),"Harita çiziliyor",12,hud.DIM,true)
		return
	hud.draw_texture_rect(m.tex,r,false)
	for q in m.cities:
		var p=r.position+q[0]*r.size
		hud.pen.circle(p,3.6,Color(.05,.08,.1,.9),true,-1,true)
		hud.pen.circle(p,2.3,hud.GOLD,true,-1,true)
		var wide=hud.font.get_string_size(q[1],HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
		hud.word(Vector2(clampf(p.x-wide*.5,r.position.x+3,r.end.x-wide-3),p.y-6 if p.y>r.position.y+16 else p.y+14),q[1],9,hud.WHITE)
	# Where the roads begin.
	var o=r.get_center()
	for s in [-1.,1.]:hud.pen.line(o+Vector2(-3.4*s,-3.4),o+Vector2(3.4*s,3.4),hud.WHITE,1.6,true)
	hud.word(Vector2(r.position.x+5,r.end.y-6),"%d km"%roundi(ACROSS*.001),9,hud.WHITE)

# --- Drawing ----------------------------------------------------------------------------

func draw():
	hud.label(at+Vector2(2,10),"DÜNYANIN TOHUMU",11,hud.DIM)
	var f=field()
	hud.frame(f,Color(.17,.3,.33,.96) if typing else Color(.035,.1,.135,.9),Color(hud.TEAL,.9) if typing else hud.RIM,10,2 if typing else 1)
	var t=Genesis.show(code)
	if typing:t=(Genesis.show(int(typed)) if typed!="" else "")+"|"
	hud.label(f.position+Vector2(16,32),t,24,hud.WHITE)
	if not typing:hud.label(Vector2(f.end.x-46,f.position.y+28),"YAZ",12,hud.GOLD)
	if typing:
		for i in KEYS.size():
			var r=key(i)
			var done=KEYS[i]=="TAMAM"
			hud.frame(r,Color(hud.GOLD,.95) if done else hud.GLASS,hud.RIM,8)
			hud.label(r.get_center()+Vector2(0,5),KEYS[i],14 if KEYS[i].length()==1 else 12,hud.INK if done else hud.WHITE,true)
	else:
		for i in BUTTONS.size():
			var r=button(i)
			hud.frame(r,hud.GLASS,hud.RIM,10)
			hud.label(r.get_center()+Vector2(0,5),BUTTONS[i][1],13,hud.WHITE,true)
		hud.label(at+Vector2(2,184),said if said!="" else "Aynı tohum her cihazda aynı dünyayı kurar.",12,hud.GOLD if said!="" else hud.DIM)
		hud.label(at+Vector2(2,201),"Üretim sürümü %d"%Genesis.VERSION,11,hud.DIM)
	draw_map(map_box(),code)
