extends RefCounted
# Ekran düzeni sayfası: parça parmakla sürüklenir, dokununca seçilir; alttaki tahtadan boyu,
# görünürlüğü ve hepsinin ortak boyu, saydamlığı, ayrıntısı değişir. Kayıt store.d.hud içindedir.
const Score=preload("res://race/score.gd")
var hud
var on:=false
var chosen:="gas"
var moved:=false
# Sürükleyen parmaklar: [parça, parmağın başladığı yer, parçanın o anki kayması].
var held:={}
var kept=null
# Tahtanın yeri: altında kalan parça parmakla değil, başlığa basarak seçilir.
var board:=Rect2()

func data()->Dictionary:return hud.game.store.d.hud

func open():
	on=true
	held={}
	# Göstergeler bir yarışın ortasındaymış gibi görünsün; gerçek puan bekler.
	var g=hud.game
	kept=[g.score,g.play]
	g.score=Score.new()
	g.score.total=5600
	g.score.chain=1930.
	g.score.times=2.1
	g.score.on=true
	g.play="drift" if g.store.d.mode=="drift" else "race"

func close():
	on=false
	hud.game.score=kept[0]
	hud.game.play=kept[1]
	hud.game.store.keep()

func row(id:String)->Array:
	var d=data()
	if not d.move is Dictionary:d.move={}
	if not (d.move.get(id) is Array and d.move[id].size()==4):d.move[id]=[0.,0.,1.,0.]
	return d.move[id]

func act(id:String):
	var d=data()
	match id:
		"level":d.level=(int(d.level)+1)%3
		"open":open()
		"close":close()
		"kind":hud.game.play="drift" if hud.game.play=="race" else "race"
		"small":row(chosen)[2]=clampf(snappedf(float(row(chosen)[2])-.1,.1),.7,1.5)
		"large":row(chosen)[2]=clampf(snappedf(float(row(chosen)[2])+.1,.1),.7,1.5)
		"hide":
			if hud.dial.PARTS[chosen][4]:row(chosen)[3]=1.-float(row(chosen)[3])
		"next":
			var all=hud.dial.PARTS.keys().filter(visible)
			chosen=all[(all.find(chosen)+1)%all.size()]
		"home":d.move.erase(chosen)
		"scale":d.scale=1. if d.scale>=1.25 else snappedf(maxf(.8,float(d.scale))+.1,.1)
		"scale_less":d.scale=maxf(.8,snappedf(float(d.scale)-.1,.1))
		"scale_more":d.scale=minf(1.3,snappedf(float(d.scale)+.1,.1))
		"alpha_less":d.alpha=maxf(0.,snappedf(float(d.alpha)-.2,.1))
		"alpha_more":d.alpha=minf(1.,snappedf(float(d.alpha)+.2,.1))
		"reset":
			d.move={}
			d.scale=1.
			d.alpha=1.
	hud.game.store.keep()

func visible(id:String)->bool:return hud.dial.shown(id) or hud.dial.hidden(id)

# Parmağın altındaki parça: seçili olan önce, sonra küçükten büyüğe.
func under(p:Vector2)->String:
	var best=""
	var least=1e9
	for id in hud.dial.PARTS:
		if not visible(id):continue
		var r=hud.dial.rect(id)
		if not r.grow(6.).has_point(p):continue
		var big=r.get_area() if id!=chosen else 0.
		if big<least:
			least=big
			best=id
	return best

func grab(i:int,p:Vector2):
	if board.has_point(p):return
	var id=under(p)
	if id=="":return
	chosen=id
	var m=row(id)
	var off=hud.dial.rect(id).position-hud.dial.loose(id).position
	held[i]=[id,p,Vector2(float(m[0]),float(m[1]))+off,hud.dial.mine(id)]

func drag(i:int,p:Vector2):
	if not held.has(i):return
	var h=held[i]
	var m=row(h[0])
	var to=((h[2]+p-h[1])*.5).round()*2.
	m[0]=to.x
	m[1]=to.y
	var off=hud.dial.rect(h[0]).position-hud.dial.loose(h[0]).position
	m[0]+=off.x
	m[1]+=off.y

func drop(i:int):
	if held.erase(i):hud.game.store.keep()

func draw():
	var D=hud.dial
	hud.draw_rect(Rect2(Vector2.ZERO,hud.size),Color(.01,.03,.045,.42))
	D.draw()
	# Buradaki duraklat ve kamera yalnız taşınır.
	hud.hot.clear()
	for id in D.PARTS:
		if not visible(id):continue
		var r=D.rect(id)
		if D.hidden(id):
			hud.draw_rect(r,Color(D.INK,.5))
			hud.draw_rect(r,Color(D.BONE,.3),false,2.)
			D.text(r.get_center().x,r.get_center().y-9.,"gizli",18,Color(D.BONE,.6),1)
		if id==chosen:hud.draw_rect(r.grow(3.),D.AMBER,false,2.)
	board=Rect2()
	# Sürüklerken tahta çekilir, altı görünür.
	for i in held:if hud.dial.mine(held[i][0])!=held[i][3]:return
	var d=data()
	var w=452.
	var x=(hud.size.x-w)*.5-24.
	var y=hud.size.y*.5-78.
	D.plates=1.
	# Seçili parçayı örtmez.
	var mine=D.rect(chosen).grow(6.)
	for to in [y,hud.size.y-150.,8.]:
		if not Rect2(x,to,w,142.).intersects(mine):
			y=to
			break
	board=Rect2(x,y,w,142.)
	D.card(x,y,w,142.,Color(D.PLATE,.96),D.AMBER)
	var part=D.PARTS[chosen]
	key(Rect2(x+8.,y+6.,152.,42.),"next","")
	D.text(x+16.,y+8.,part[0],24,D.AMBER)
	D.text(x+146.,y+14.,">",24,D.AMBER,1)
	D.text(x+16.,y+30.,"%%%d boy"%roundi(float(D.mine(chosen)[2])*100.),16,D.FADE)
	key(Rect2(x+168.,y+10.,40.,34.),"small","-")
	key(Rect2(x+212.,y+10.,40.,34.),"large","+")
	key(Rect2(x+258.,y+10.,88.,34.),"hide","GÖSTER" if D.hidden(chosen) else "GİZLE",part[4])
	key(Rect2(x+352.,y+10.,88.,34.),"home","YERİNE")
	D.block(x+12.,y+52.,w-24.,2.,D.EDGE)
	D.text(x+14.,y+63.,"Hepsinin boyu",16,D.FADE)
	key(Rect2(x+104.,y+60.,30.,28.),"scale_less","-")
	D.text(x+158.,y+64.,"%%%d"%roundi(float(d.scale)*100.),20,D.BONE,1)
	key(Rect2(x+182.,y+60.,30.,28.),"scale_more","+")
	D.text(x+232.,y+63.,"Levha koyuluğu",16,D.FADE)
	key(Rect2(x+330.,y+60.,30.,28.),"alpha_less","-")
	D.text(x+385.,y+64.,"%%%d"%roundi(float(d.alpha)*100.),20,D.BONE,1)
	key(Rect2(x+410.,y+60.,30.,28.),"alpha_more","+")
	key(Rect2(x+12.,y+98.,118.,34.),"level",D.LEVELS[D.level()])
	key(Rect2(x+136.,y+98.,92.,34.),"kind","YARIŞ" if hud.game.play=="race" else "DRİFT")
	key(Rect2(x+234.,y+98.,92.,34.),"reset","SIFIRLA")
	key(Rect2(x+332.,y+98.,108.,34.),"close","TAMAM",true,true)

func key(r:Rect2,id:String,t:String,live:=true,strong:=false):
	var D=hud.dial
	var down=hud.pressed=="hud_"+id
	D.card(r.position.x,r.position.y,r.size.x,r.size.y,D.AMBER if strong or down else Color(.17,.18,.23,1.),Color("fff0c8") if strong else D.EDGE)
	D.text(r.get_center().x,r.get_center().y-11.,t,22 if t.length()<3 else 20,D.INK if strong or down else (D.BONE if live else D.FADE),1)
	if live:hud.touchable(r,"hud_"+id)
