extends RefCounted
# Ölçüm turu: telefonda akıcılık. Beş ağır pisti kendi kendine sürer, her birinde önce takip sonra
# klasik kamerayla kare sürelerini tutar, sonunda hepsini tek ekranda gösterir. Yalnız deneme
# derlemesinde ayarlardan başlar; para, rekor ve kayıt değişmez.
const Meter=preload("res://drive/meter.gd")
# Pist, hava, saat, mevsim: en çok yapı, en çok ağaç, gece ışıkları ve yağmur, çim yamaçlar, tipi.
const STOPS:=[["brickhaven","clear",2,0],["holloway","storm",4,1],["lumengate","rain",4,0],["jadeterrace","clear",2,3],["frostholm","blizzard",1,2]]
const WARM:=5.
const TAKE:=[[2,16.],[0,8.]]
var game
var on:=false
var stop:=0
var part:=0
var wait:=0.
var left:=0.
var meter=null
var peak:=[0,0]
# [pist adı, kamera, özet, çizim, üçgen]
var rows:=[]
var began:=0.

func begin(g):
	game=g
	on=true
	rows=[]
	stop=0
	part=0
	began=Time.get_ticks_msec()
	game.store.lend()
	game.fade(place)

func place():
	var s=STOPS[stop]
	var d=game.store.d
	for i in game.Tracks.LIST.size():
		if game.Tracks.LIST[i].id==s[0]:d.track=i
	d.mode="race"
	d.sky={"how":"manual","sky":s[1],"hour":s[2],"season":s[3]}
	game.view.forced=TAKE[0][0]
	game.load_track()
	game.roll_sky()
	game.trying=""
	game.mode="menu"
	game.to_grid()
	var brain=preload("res://race/brain.gd").new()
	brain.setup(stop+3,.6,0.)
	game.me.brain=brain
	game.me.set_meta("level",.6)
	part=0
	aim()

func aim():
	game.view.forced=TAKE[part][0]
	wait=WARM if part==0 else 1.5
	left=TAKE[part][1]
	meter=Meter.new()
	peak=[0,0]

# Her karede; yarış sürerken ölçer.
func frame(dt:float):
	if not on or game.mode!="drive" or game.next.is_valid():
		if meter!=null:meter.pause()
		return
	if wait>0.:
		wait-=dt
		return
	meter.frame()
	left-=dt
	peak[0]=maxi(peak[0],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	peak[1]=maxi(peak[1],RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if left>0.:return
	rows.append([game.track_data().name,game.View.NAMES[TAKE[part][0]],meter.summary(),peak[0],peak[1]])
	part+=1
	if part<TAKE.size():
		aim()
		return
	stop+=1
	if stop<STOPS.size():game.fade(place)
	else:finish()

func finish():
	on=false
	game.view.forced=-1
	game.result={"survey":true}
	game.mode="end"
	game.hud.let_go()
	restore()

# Yarıda bırakılınca da çağrılır.
func restore():
	on=false
	game.view.forced=-1
	game.store.give_back()

func label()->String:return "ÖLÇÜM %d/%d   %s   %d sn"%[mini(stop+1,STOPS.size()),STOPS.size(),game.View.NAMES[TAKE[mini(part,TAKE.size()-1)][0]],ceili(maxf(0.,left))]

func summary()->String:
	var slow=0.
	for r in rows:
		if r[1]=="Takip" and not r[2].is_empty():slow=maxf(slow,r[2].p95)
	var hz=DisplayServer.screen_get_refresh_rate()
	if is_nan(hz) or hz<0.:hz=0.
	return "%s   %.0f Hz   %dx%d   %.1f dakika sürdü   takipte en kötü p95 %.1f ms"%[OS.get_model_name(),hz,DisplayServer.window_get_size().x,DisplayServer.window_get_size().y,(Time.get_ticks_msec()-began)/60000.,slow]
