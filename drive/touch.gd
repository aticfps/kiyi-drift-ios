extends Control
signal action(name:String)
var primary:=-1
var other:=-1
var anchor:=Vector2.ZERO
var finger:=Vector2.ZERO
var steering:=0.
var throttle:=0.
var brake:=false
var intro:=true
var opened:=false
var music:=true
var best:=0.
var distance:=0.
var buttons=["DEVAM ET","SAHİLE GİT","BAŞA DÖN","SESİ KAPAT"]
var events=["play","beach","restart","sound"]
const INK=Color("172d34")
const MILK=Color("fff4df")
const CITRUS=Color("ffbe6c")

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

func reset_input():
	primary=-1
	other=-1
	brake=false
	steering=0.
	throttle=0.
	queue_redraw()

func change_pause(on:bool):
	opened=on
	reset_input()
	action.emit("pause" if on else "play")

func pause_center()->Vector2:
	return Vector2(size.x-38,74.)

func menu_rect(i)->Rect2:
	return Rect2(size.x*.5-131.,size.y*.5-21.+i*59.,262.,49.)

func down(idx:int,p:Vector2):
	if p.distance_to(pause_center())<29.:
		change_pause(not opened)
		return
	if opened:
		for i in events.size():
			if not menu_rect(i).has_point(p):continue
			if i==3:
				music=not music
				buttons[3]="SESİ KAPAT" if music else "SESİ AÇ"
				action.emit("sound")
				queue_redraw()
			else:
				change_pause(false)
				action.emit(events[i])
			return
		return
	if primary==-1:
		primary=idx
		anchor=p
		finger=p
		throttle=1.
		intro=false
	elif idx!=primary and other<0:
		other=idx
		brake=true
	queue_redraw()

func drag(idx:int,p:Vector2):
	if idx!=primary:return
	finger=p
	var delta=p-anchor
	var side=clampf(delta.x/74.,-1.,1.)
	if abs(delta.x)>78.:anchor.x=p.x-signf(delta.x)*78.
	steering=signf(side)*smoothstep(.06,1.,abs(side))
	throttle=-1. if delta.y>84. else (0. if delta.y>52. else 1.)
	queue_redraw()

func up(idx:int):
	if idx==primary:reset_input()
	elif idx==other:
		other=-1
		brake=false
	queue_redraw()

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:down(e.index,e.position)
		else:up(e.index)
	elif e is InputEventScreenDrag:drag(e.index,e.position)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:down(200,e.position)
		else:up(200)
	elif e is InputEventMouseMotion and primary==200:drag(200,e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_ESCAPE,KEY_P]:change_pause(not opened)
		elif e.keycode==KEY_R:
			change_pause(false)
			action.emit("restart")
		elif e.keycode==KEY_B:
			change_pause(false)
			action.emit("beach")
		elif intro:
			intro=false
			queue_redraw()

func title(s:String,y:float,px:int,col:Color):
	draw_string(ThemeDB.fallback_font,Vector2(0,y),s,HORIZONTAL_ALIGNMENT_CENTER,size.x,px,col)

func panel(rect:Rect2,col:Color,r:int):
	var style=StyleBoxFlat.new()
	style.set_corner_radius_all(r)
	style.bg_color=col
	draw_style_box(style,rect)

func _draw():
	var c=pause_center()
	if opened:
		draw_rect(Rect2(Vector2.ZERO,size),Color(.045,.123,.146,.86))
		draw_line(c-Vector2(6,6),c+Vector2(6,6),MILK,2.,true)
		draw_line(c+Vector2(-6,6),c+Vector2(6,-6),MILK,2.,true)
		var y=size.y*.5
		title("K I Y I    /    D R I F T",y-167,16,CITRUS)
		title("%.1f m" % best,y-94.,45,MILK)
		title("En uzun drift   ·   Bu sürüş %.0f m" % distance,y-60.,15,MILK)
		for i in events.size():
			panel(menu_rect(i),CITRUS if i==0 else Color(1,1,1,.11),16)
			title(buttons[i],menu_rect(i).position.y+30.,14,INK if i==0 else MILK)
		title("İkinci parmakla el freni  ·  Aşağı çekerek geri vites",y+263,13,MILK)
		return
	draw_circle(c,19.,Color(.06,.105,.11,.36),true,-1.,true)
	for dx in [-3.2,3.2]:draw_line(c+Vector2(dx,-6),c+Vector2(dx,6),MILK,3.1,true)
	if intro:
		var y=size.y-127.
		panel(Rect2(size.x*.5-154.,y-31.,308.,77.),Color(.06,.122,.137,.84),22)
		title("Basılı tut ve sağa sola sürükle",y,17,MILK)
		title("El freni için ikinci parmağınla dokun",y+24,13,CITRUS)
	elif primary>=0 and (brake or throttle<=0.):
		panel(Rect2(size.x*.5-51.,size.y-96.,102.,32.),Color(.075,.15,.17,.64),15)
		title("EL FRENİ" if brake else ("GERİ" if throttle<0 else "BOŞTA"),size.y-75,12,MILK)
