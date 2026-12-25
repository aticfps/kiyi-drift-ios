extends Node
# Müzik ve küçük sesler: geri sayım, tık, kazanç. Küçük sesler burada hesaplanır.
const MENU:=preload("res://art/music_menu.ogg")
const ROAD:=[preload("res://art/music_road.ogg"),preload("res://art/music_truth.ogg")]
# Yerin kendi sesi; pistin "air"i seçer.
const PLACE:={"shore":preload("res://art/amb_lap.ogg"),"trees":preload("res://art/wind_trees.ogg"),"town":preload("res://art/wind_town.ogg"),"storm":preload("res://art/wind_storm.ogg"),"open":preload("res://art/wind_open.ogg")}
const RIVAL:=preload("res://art/engine_drive.ogg")
var sound:=true
var air:=AudioStreamPlayer.new()
var other:=AudioStreamPlayer.new()
var music:=AudioStreamPlayer.new()
var voices:=[]
var bank:={}
var driving:=false
var on:=true
var turn:=0

func _ready():
	add_child(music)
	music.volume_db=-9.
	music.finished.connect(func():if on:start())
	for p in [air,other]:
		add_child(p)
		p.volume_db=-60.
	other.stream=RIVAL
	for i in 5:
		var v=AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	bank={"low":note([523.],.16,.5),"high":note([1046.],.5,.5),"click":note([880.],.035,.25),"coin":note([1174.,1568.],.24,.3),
		"lost":note([392.,294.],.3,.3),"win":note([523.,659.,784.,1046.],.9,.4),"end":note([523.,659.,784.],.7,.35)}

# Art arda çalınan notalar; her biri sönerek biter.
static func note(tones:Array,length:float,gain:float)->AudioStreamWAV:
	var rate=22050
	var n=int(length*rate)
	var data=PackedByteArray()
	data.resize(n*2)
	var each=float(n)/tones.size()
	for i in n:
		var k=mini(int(i/each),tones.size()-1)
		var t=(i-k*each)/rate
		var x=TAU*tones[k]*t
		var fall=exp(-t*tones.size()*3.2/length)*minf(1.,t*600.)*minf(1.,(n-i)/200.)
		data.encode_s16(i*2,int((sin(x)+.32*sin(x*2.)+.14*sin(x*3.))*.68*gain*fall*32000.))
	var w=AudioStreamWAV.new()
	w.format=AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate=rate
	w.data=data
	return w

func play_note(key:String):
	if not sound or DisplayServer.get_name()=="headless":return
	for v in voices:
		if v.playing:continue
		v.stream=bank[key]
		v.play()
		return

func beep(go:bool):play_note("high" if go else "low")
func click():play_note("click")
func coin():play_note("coin")
func lost():play_note("lost")
func fanfare(won:bool):play_note("win" if won else "end")

func start():
	if DisplayServer.get_name()=="headless":return
	music.stream=ROAD[turn%2] if driving else MENU
	if driving:turn+=1
	music.play()

func play_music(want:bool):
	on=want
	if not want:music.stop()
	elif not music.playing:start()

func mood(racing:bool):
	if racing==driving:return
	driving=racing
	if on:start()

func place(what:String):
	air.stream=PLACE[what]
	air.volume_db=-20.
	if sound and DisplayServer.get_name()!="headless":air.play()

# En yakındaki rakibin motoru. far: metre, revs: 0..1.
func rival(far:float,revs:float,dt:float):
	if DisplayServer.get_name()=="headless":return
	if air.playing!=sound:
		if sound:air.play()
		else:air.stop()
	var gain=.3*(1.-smoothstep(4.,42.,far)) if sound else 0.
	other.volume_db=lerpf(other.volume_db,linear_to_db(maxf(gain,.0005)),1.-exp(-dt*8.))
	other.pitch_scale=lerpf(other.pitch_scale,.7+1.1*revs,1.-exp(-dt*9.))
	if gain>0. and not other.playing:other.play()
	elif gain<=0. and other.playing and other.volume_db<-55.:other.stop()
