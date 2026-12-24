extends RefCounted
# A wireless in the hand: a dial that is turned with the finger, what comes in at that point,
# line by line as it is said, and a button to keep it. The world goes on meanwhile. Shown by
# life/screen.gd while open is "radio"; what is on the air is in life/saga.gd.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Saga=preload("res://life/saga.gd")
const Airtime=preload("res://life/airtime.gd")
const Arrival=preload("res://life/arrival.gd")
const AMBERLIGHT:=Color("f2b45c")
const PALE:=Color("dcd6c6")
const FAINT:=Color("8b9794")
const EMBER:=Color("d9483b")
# MHz to a pixel of the scale, and in a second while it seeks by itself.
const FINE:=.0036
const SEEK:=.55
# Of a full battery in a second.
const DRAIN:={"radio":.0011,"field_radio":.0004,"set":.0006}
var screen
var hud
var life
var saga
# {"kind","item"} or {"kind":"set","key","p"}.
var device:={}
# What comes in: {"s","clear"} and what is said on it now.
var signal_:={}
var word:={}
# The line that is running: [id, line, the worst it was, whether it was heard from its start].
var line:=[]
# The last lines made out on this station: [[text, clear]..].
var shown:=[]
var shown_of:=""
var sweep:=0.
var goal:=0.
var finger:=[]
var look:=0.
var clock:=0.
var level:=0.
var pages:=[]
var scroll:=0.
var voice:AudioStreamPlayer
var noise:AudioStreamPlayer

func setup(to):
	screen=to
	hud=to.hud
	life=to.life
	saga=life.saga

func on()->bool:return screen.open=="radio"

func gear()->float:return Saga.GEAR[device.kind]

func charge()->float:
	return saga.left_in(device.key) if device.kind=="set" else device.item.get("charge",0.)

func drain(by:float):
	var left=maxf(0.,charge()-by)
	if device.kind=="set":saga.sets[device.key]=left
	else:device.item.charge=left

# Turned on: {"kind","item"} for one in the bag, {"kind":"set","key","p"} for one in a house.
func start(with:Dictionary):
	device=with
	finger=[]
	sweep=0.
	look=0.
	restart()
	saga.seek()
	screen.show("radio") if screen.open!="radio" else null

func restart():
	signal_={}
	word={}
	line=[]
	shown=[]
	shown_of=""
	pages=[]
	scroll=0.

func stop():
	sweep=0.
	level=0.
	for v in [voice,noise]:if v!=null:v.stop()

# --- Running ------------------------------------------------------------------------------

func alive()->bool:
	if life.over!="" or life.body.asleep or life.driving():return false
	if device.kind=="set":return life.house.inside and life.here().distance_to(device.p)<2.6
	return life.bag.any(func(i):return is_same(i,device.item))

func step(dt:float):
	if not on():
		if level>0. or voice!=null and voice.playing:stop()
		return
	if not alive():
		screen.close()
		stop()
		return
	clock+=dt
	drain(DRAIN[device.kind]*dt)
	if charge()<=0.:
		life.say(Tale.say("radio.flat"),6.)
		screen.close()
		stop()
		return
	if sweep!=0.:
		var by=SEEK*dt*signf(sweep)
		if absf(goal-saga.mhz)<=absf(by):
			tune(goal)
			sweep=0.
		else:saga.mhz+=by
	look-=dt
	if look<=0.:
		look=.25
		saga.seek()
		listen_in()
	hear(dt)

# What there is at this point of the dial.
func listen_in():
	signal_={} if sweep!=0. else saga.tuned(saga.mhz,gear())
	var key="" if signal_.is_empty() else "%.3f"%signal_.s.mhz
	if key!=shown_of:
		shown_of=key
		shown=[]
		line=[]
		pages=[]
		scroll=0.
		if key!="":life.mind.tuned()

func clear()->float:return 0. if signal_.is_empty() else signal_.clear

func hear(dt:float):
	word={"id":"","line":-1,"t":0.} if signal_.is_empty() else saga.now(signal_.s)
	life.deeds.heard(dt,signal_.s.kind if not signal_.is_empty() and word.id!="" else "",clear())
	var id=word.id
	if not signal_.is_empty() and signal_.s.ids.size()==1 and signal_.s.ids[0] in ["reed","weather"]:spoken(signal_.s.ids[0])
	elif id!="":follow(id)
	elif not line.is_empty():close_line()
	level=move_toward(level,1.,dt*3.)
	sound()

# Every line that was clear from its first word to its last is his.
func follow(id:String):
	if word.line<0:return
	if line.is_empty() or line[0]!=id or line[1]!=word.line:
		close_line()
		var m=saga.marks(id)
		line=[id,word.line,1.,word.t-m[word.line]<.7]
		if shown.size()>0 and word.line==0 and shown[-1][2]>0:shown=[]
		shown.append([saga.text(id)[word.line+1],clear(),word.line])
		if shown.size()>6:shown.pop_front()
	line[2]=minf(line[2],clear())
	shown[-1][1]=minf(shown[-1][1],clear())

func close_line():
	if line.is_empty():return
	var was=line
	line=[]
	if not was[3] or was[2]<Saga.CLEAR:return
	if saga.caught(was[0],was[1]) and signal_.get("s",{}).get("kind","")=="north":
		# What belongs to the great story keeps itself.
		saga.keep(was[0])
		life.say(Tale.say("records.kept"),7.)

# The weather and the man at the relay say what the calendar and the story have for him.
func spoken(id:String):
	if not pages.is_empty() or clear()<Saga.CLEAR:return
	if id=="weather":
		pages=[Tale.say("radio.weather")]
		pages.append_array(life.story.forecast())
		pages.append_array(life.events.news())
		# Scratched into its back by somebody.
		if life.story.state.step==life.story.SILENT:pages.append(Tale.say("dial.hint"))
	else:pages=life.story.voice()

func sound():
	if DisplayServer.get_name()=="headless":return
	if voice==null:
		voice=AudioStreamPlayer.new()
		noise=AudioStreamPlayer.new()
		noise.stream=Arrival.VOICES.hiss
		hud.add_child(voice)
		hud.add_child(noise)
		noise.finished.connect(func():if on():noise.play())
	if not noise.playing:noise.play()
	var c=smoothstep(Saga.FAINT*.6,.7,clear())
	var dead=not signal_.is_empty() and signal_.s.kind=="dead"
	noise.volume_db=linear_to_db(maxf(.0001,level*(.34-.27*c)*(.35 if dead else 1.)))
	noise.pitch_scale=1.6 if sweep!=0. else 1.
	if word.id=="":
		if voice.playing:voice.stop()
		return
	var tape=voice.stream if voice.stream!=null and voice.get_meta("id","")==word.id else Airtime.tape(word.id)
	if voice.stream!=tape or not voice.playing or absf(voice.get_playback_position()-word.t)>.6:
		voice.stream=tape
		voice.set_meta("id",word.id)
		if word.t<tape.get_length()-.1:voice.play(word.t)
	voice.volume_db=linear_to_db(maxf(.0001,level*.95*c))

func tune(to:float):
	saga.mhz=snappedf(clampf(to,Saga.LOW,Saga.HIGH),.001)
	look=0.

# --- On the glass -------------------------------------------------------------------------

func box()->Rect2:
	return Rect2(hud.size.x-486,64,428,hud.size.y-64-12)
func scale()->Rect2:
	var r=box()
	return Rect2(r.position+Vector2(16,46),Vector2(r.size.x-32,62))
func close_box()->Rect2:
	var r=box()
	return Rect2(r.end.x-46,r.position.y+2,44,40)
func seek_box(way:int)->Rect2:
	var s=scale()
	return Rect2(s.position.x if way<0 else s.end.x-92.,s.end.y+8,92,34)
func keep_box()->Rect2:
	var r=box()
	return Rect2(r.end.x-132,r.end.y-46,116,34)
func text_box()->Rect2:
	var s=scale()
	return Rect2(s.position.x,s.end.y+50,s.size.x,keep_box().position.y-s.end.y-56)

# Whether there is something here he can keep, and has not.
func keepable()->String:
	for i in [word.get("id","")]+(signal_.s.ids if not signal_.is_empty() else []):
		if i in ["","weather","reed"]:continue
		if saga.got.get(i,0)!=0 and not saga.kept.any(func(k):return k.id==i):return i
	return ""

# True when the finger was meant for it.
func touch(id:int,p:Vector2,down:bool,drag:bool)->bool:
	if not finger.is_empty() and finger[0]==id:
		if not down:
			var f=finger
			finger=[]
			if f[1]=="scale":
				if f[3]<8.:tune(saga.mhz+(p.x-scale().get_center().x)*FINE)
				settle()
		elif drag:
			var by=finger[2]-p
			finger[3]+=by.length()
			finger[2]=p
			if finger[1]=="scale":tune(saga.mhz+by.x*FINE)
			else:scroll=clampf(scroll+by.y,0.,far())
		return true
	if not down or drag or not box().has_point(p):return false
	if close_box().has_point(p):
		screen.close()
		stop()
		return true
	for way in [-1,1]:
		if seek_box(way).grow(4).has_point(p):
			scan(way)
			return true
	if keep_box().grow(4).has_point(p):
		var what=keepable()
		if what!="":
			saga.note(what)
		return true
	sweep=0.
	finger=[id,"scale" if scale().grow(6).has_point(p) else "text",p,0.]
	return true

# Close to a station the needle falls into place.
func settle():
	for s in Saga.STATIONS:
		if absf(s.mhz-saga.mhz)<.022 and saga.on_air(s,gear()) and saga.strength(s,gear())>=Saga.FAINT*.5:
			tune(s.mhz)
			return

func scan(way:int):
	goal=saga.next(saga.mhz,way,gear())
	if goal<0.:goal=saga.next(Saga.LOW-.1 if way>0 else Saga.HIGH+.1,way,gear())
	if goal<0.:goal=Saga.HIGH if way>0 else Saga.LOW
	# Round the end of the scale, not all the way back.
	if signf(goal-saga.mhz)!=way:saga.mhz=Saga.LOW if way>0 else Saga.HIGH
	sweep=way
	listen_in()

func far()->float:
	return maxf(0.,rows().size()*19.-text_box().size.y+8.)

func strike(e:InputEventKey)->bool:
	if e.keycode==KEY_COMMA:scan(-1)
	elif e.keycode==KEY_PERIOD:scan(1)
	else:return false
	return true

# What stands in the text field: [text, colour] by the row.
func rows()->Array:
	var out=[]
	var wide=text_box().size.x
	if not pages.is_empty():
		for part in pages:
			for r in split(part,wide):out.append([r,PALE])
		return out
	if signal_.is_empty():return [[Tale.say("dial.nothing"),FAINT]]
	if signal_.s.kind=="dead":return [[Tale.say("dial.dead"),FAINT]]
	if shown.is_empty() and clear()>=Saga.CLEAR:return [[Tale.say("dial.pause"),FAINT]]
	for q in shown:
		for r in split(q[0] if q[1]>=Saga.CLEAR else torn(q[0],q[1]),wide):out.append([r,PALE if q==shown[-1] else Color(PALE,.55)])
	if clear()<Saga.CLEAR:
		for r in split(Tale.say("dial.weak"),wide):out.append([r,FAINT])
	return out

func split(text:String,wide:float)->Array:
	var out=[]
	var row=""
	for w in text.split(" "):
		var longer=w if row=="" else row+" "+w
		if row!="" and hud.font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>wide:
			out.append(row)
			row=w
		else:row=longer
	out.append(row)
	return out

# Of a weak signal only some words arrive.
static func torn(text:String,clear_:float)->String:
	var out=PackedStringArray()
	var share=smoothstep(Saga.FAINT*.5,Saga.CLEAR+.06,clear_)
	var words=text.split(" ")
	for k in words.size():
		var there=L.hash2(k*7+words[k].length(),text.length(),7319)<share
		if there:out.append(words[k])
		elif out.is_empty() or out[-1]!="…":out.append("…")
	return " ".join(out)

func label_of()->String:
	if signal_.is_empty() or signal_.s.kind=="dead":return ""
	return Tale.say("dial."+signal_.s.kind)

func draw():
	var r=box()
	hud.frame(r,Color(.03,.06,.075,.96),Color(1.,.75,.35,.26),14)
	hud.label(r.position+Vector2(16,28),life.L.upper(Tale.say("dial.set") if device.kind=="set" else life.Items.DEF[device.item.id].name),14,FAINT)
	# Battery.
	var c=charge()
	var b=Rect2(r.end.x-86,r.position.y+17,26,12)
	hud.frame(b,Color(0,0,0,0),FAINT,3)
	hud.draw_rect(Rect2(b.end.x,b.position.y+4,2,4),FAINT)
	hud.draw_rect(Rect2(b.position+Vector2(2,2),Vector2(maxf(1.,22.*c),8)),EMBER if c<.15 else Color("9ab88c"))
	var x=close_box().get_center()
	hud.pen.line(x-Vector2(6,6),x+Vector2(6,6),PALE,2.2,true)
	hud.pen.line(x+Vector2(-6,6),x+Vector2(6,-6),PALE,2.2,true)
	draw_scale()
	for way in [-1,1]:
		var s=seek_box(way)
		hud.frame(s,Color(.08,.13,.15,.9),Color(PALE,.22),10)
		var m=s.get_center()
		hud.label(m+Vector2(way*-6.,5),Tale.say("dial.scan"),12,PALE if sweep!=way else AMBERLIGHT,true)
		hud.pen.path(PackedVector2Array([m+Vector2(way*28.,-5),m+Vector2(way*33.,0),m+Vector2(way*28.,5)]),PALE if sweep!=way else AMBERLIGHT,1.8,true)
	var s=scale()
	hud.label(Vector2(s.get_center().x,s.end.y+24),"%s MHz"%Saga.written(saga.mhz),17,AMBERLIGHT,true)
	hud.label(Vector2(s.get_center().x,s.end.y+40),label_of(),10,FAINT,true)
	var t=text_box()
	var all=rows()
	scroll=clampf(scroll,0.,far())
	for k in all.size():
		var y=t.position.y+16.+k*19.-scroll
		var a=smoothstep(t.position.y-2.,t.position.y+12.,y)*(1.-smoothstep(t.end.y-4.,t.end.y+8.,y))
		if a>0.:hud.label(Vector2(t.position.x,y),all[k][0],14,Color(all[k][1],all[k][1].a*a))
	draw_meter()
	var what=keepable()
	var k=keep_box()
	if what!="":
		hud.box(k,AMBERLIGHT,10)
		hud.label(k.get_center()+Vector2(0,5),Tale.say("dial.keep"),13,hud.INK,true)
	elif word.get("id","")!="" and saga.kept.any(func(q):return q.id==word.id):
		hud.label(k.get_center()+Vector2(0,5),Tale.say("dial.kept"),12,FAINT,true)

func draw_scale():
	var s=scale()
	hud.box(s,Color("0b1214"),8)
	var mid=s.get_center().x
	var glow=.5+.5*clear()
	var half=s.size.x*.5
	var from=ceili((saga.mhz-half*FINE)*20.)
	for k in range(from,floori((saga.mhz+half*FINE)*20.)+1):
		var f=k/20.
		if f<Saga.LOW-.001 or f>Saga.HIGH+.001:continue
		var x=mid+(f-saga.mhz)/FINE
		var a=1.-smoothstep(half*.55,half-4.,absf(x-mid))
		var tall=16. if k%10==0 else (10. if k%2==0 else 6.)
		hud.draw_rect(Rect2(roundf(x)-.5,s.position.y+8,1.,tall),Color(AMBERLIGHT,a*(.8 if k%10==0 else .42)*glow))
		if k%10==0:hud.label(Vector2(x,s.position.y+38),("%.1f"%f).replace(".",","),12,Color(AMBERLIGHT,a*glow),true)
	# What he has heard before is marked on the glass.
	for q in Saga.STATIONS:
		if q.kind=="dead" or q.ids!=["weather"] and not q.ids.any(func(i):return saga.got.get(i,0)!=0):continue
		var x=mid+(q.mhz-saga.mhz)/FINE
		if absf(x-mid)>half-8.:continue
		hud.pen.circle(Vector2(x,s.end.y-11),2.4,Color(EMBER if q.kind=="north" else PALE,.85),true,-1,true)
	hud.draw_rect(Rect2(mid-1.,s.position.y+3,2.,s.size.y-6),EMBER)

# By the compass, not by the picture.
static func bearing(way:Vector2)->String:
	return Tale.get_("compass")[posmod(roundi((way.angle()+PI*.5)/(PI*.25)),8)]

# How strong it is, and with a set of the army which way it grows.
func draw_meter():
	var r=box()
	var at=Vector2(r.position.x+16,r.end.y-18)
	var c=clear()
	for k in 7:
		var tall=5.+k*2.2
		var lit=c*1.12>(k+.6)/7.
		hud.draw_rect(Rect2(at.x+k*7.,at.y-tall,4.,tall),Color(AMBERLIGHT if lit else PALE,.95 if lit else .16))
	if device.kind=="field_radio" and not signal_.is_empty() and signal_.s.has("far") and not saga.eden.is_empty() and c>Saga.FAINT:
		hud.label(at+Vector2(62,-3),Tale.say("dial.way",[bearing(saga.eden.p-life.here())]),12,AMBERLIGHT)
