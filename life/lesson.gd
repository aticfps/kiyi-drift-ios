extends RefCounted
# The first steps, one at a time: each says what to do, rings the place on the screen, and
# ends when it was done. Only in a life that was begun with it; "GEÇ" ends it for good.
var life
var hud
var at:=-1
var since:=0.
var from:=Vector2.ZERO
var had:=0
# Begun in the house of the story: the stove and the cupboards come before the woods.
var housed:=false
# Held back until the voices on the radio are done (life/arrival.gd).
var waits:=false

func setup(to):life=to

func clear():
	at=-1
	housed=false
	waits=false

func begin(in_house:=false):
	at=0
	housed=in_house
	waits=false
	enter()

func pack()->int:
	return at if not housed or at<0 else at+HOUSED

const HOUSED:=100
func unpack(n:int):
	housed=n>=HOUSED
	at=n-HOUSED if housed else n
	if at>=0:enter()

func enter():
	looked=false
	since=0.
	from=life.here()
	had=life.bag.size()
	was=life.searched.size()
	wood=0.
	for f in life.fires.list:if f.get("stove") is Vector4i:wood=f.wood+.05

# [text, where the ring goes, what ends it]
func steps()->Array:
	var sc=life.game.hud.life_screen
	var h=life.game.hud
	var out=[
		["Yürü: sol alttaki çubuğu sürükle",[Vector2(136,h.size.y-91),62.],func():return life.here().distance_to(from)>4.],
		["Koş: parmağını halkanın dışına çek. Altındaki yay nefesindir",[Vector2(136,h.size.y-91),70.],func():return life.game.walker.going>2.9],
		["Bitki, dal ya da taşın yanına git ve büyük düğmeyle topla",[sc.main_button(),54.],func():return life.bag.size()>had],
		["ÇANTA: taşıdıkların, giydiklerin ve ne işe yaradıkları",[sc.bag_button().get_center(),30.],func():return sc.open=="bag"],
		["YAP: elindekilerle neler yapılır, neler kilitli",[sc.make_button().get_center(),30.],func():return sc.open=="make"],
		["Üstteki satır sıradaki işi söyler: önce alet, sonra ateş, sonra çatı",[Vector2(216,88),0.],func():return sc.open=="" and since>7.],
		["Bir derdin olunca sağ üstte simgesi çıkar: dokun, nedeni ve çaresi yazar",[Vector2(h.size.x-80,43),40.],func():return since>7. or sc.open=="body"],
		["ÇÖMEL: sessiz ve yavaş yürürsün, zombi seni geç fark eder",[sc.low_button().get_center(),30.],func():return life.low],
		["Haritaya dokun: gezdiğin yerler açılır, işaret koyabilirsin",[h.chart.AT,h.chart.RADIUS+8.],func():return looked],
		["Gece zifiri karanlık. Hava kararmadan ateşin yanıyor olsun. İyi şanslar",[Vector2.ZERO,0.],func():return since>8.]]
	if housed:
		var button=[sc.main_button(),54.]
		# In place of the plants outside.
		out[2]=["Dolapların, çekmecelerin yanında büyük düğme onları arar",button,func():return life.searched.size()>was]
		out.insert(1,["Sobanın yanına git, büyük düğmeyle dal at",button,func():return life.fires.list.any(func(f):return f.get("stove") is Vector4i and f.wood>wood) or not life.has("stick")])
	return out

var looked:=false
var was:=0
var wood:=0.

func step(dt:float):
	if at<0 or life.over!="":return
	since+=dt
	var all=steps()
	if at>=all.size():
		at=-1
		return
	# Never faster than one can read.
	if since>1.6 and all[at][2].call():
		at+=1
		if at>=all.size():at=-1
		else:enter()

func skip_box()->Rect2:
	var s=life.game.hud.size
	return Rect2(s.x*.5+122,104,52,30)

func touch(p:Vector2)->bool:
	if not shown() or not skip_box().grow(5).has_point(p):return false
	at=-1
	return true

func shown()->bool:
	return at>=0 and life.over=="" and not life.body.asleep and life.undead.chasing==0

func draw():
	if not shown():return
	var hud=life.game.hud
	var s=steps()[at]
	var sc=hud.life_screen
	# An open page has its own words.
	if sc.open!="":return
	var w=292.
	var r=Rect2(hud.size.x*.5-w*.5-30,98,w+56,44)
	hud.frame(r,Color(.03,.1,.13,.88),Color(hud.GOLD,.6),12)
	var parts=halves(s[0])
	for k in parts.size():hud.label(r.position+Vector2(14,27 if parts.size()==1 else 19+k*16),parts[k],hud.fit(parts[k],12,w-14),hud.WHITE)
	hud.label(skip_box().get_center()+Vector2(0,4),"GEÇ",12,hud.GOLD,true)
	if s[1][1]>0.:
		var k=.5+.5*sin(since*4.)
		hud.pen.arc(s[1][0],s[1][1]+3.*k,0,TAU,48,Color(hud.GOLD,.55+.4*k),3.,true)

static func halves(t:String)->Array:
	if t.length()<44:return [t]
	var best=-1
	for i in t.length():
		if t[i]==" " and absi(i-t.length()/2)<absi(best-t.length()/2):best=i
	return [t.substr(0,best),t.substr(best+1)]
