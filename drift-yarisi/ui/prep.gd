extends RefCounted
# Yarıştan önce: hava yarış boyunca nasıl gidecek, hangi lastik takılsın. Söyledikleri
# race/tyres.gd'den gelir. Tek başına BAŞLA'dan önce, odada LASTİK düğmesinden açılır.
const Shop=preload("res://race/shop.gd")
const Kit=preload("res://cars/kit.gd")
const NAMES:=["FABRİKA","YARI KAYGAN","DRİFT","YAĞMUR","KAR","ARAZİ"]
const SUITS:=["Her yere biraz","Kuru yolda en hızlı","Kolay kayar","Suyu atar","Kara tutunur","Çamurda ve kumda"]
var hud
# Alınmamış ama dokunulmuş lastik; -1: yok.
var picked:=-1

func car()->String:return hud.game.store.d.car
func fitted()->int:return int(Kit.read(hud.game.store.full(car())).get("tyre",0))

func act(id:String):
	var g=hud.game
	if id=="buy":
		if picked<0:return
		var price=Shop.cost("tyre",picked,car())
		if g.store.d.money<price:
			hud.say("Paran yetmiyor")
			return
		g.store.own(car(),"tyre",picked)
		fit(picked)
		g.store.money(-price)
		g.tones.coin()
		return
	var v=int(id)
	if v<0 or v>=NAMES.size() or not Kit.allowed(car(),"tyre",v):return
	if g.store.owns(car(),"tyre",v):fit(v)
	else:picked=v

func fit(v:int):
	picked=-1
	var b=Kit.read(hud.game.store.full(car()))
	b.tyre=v
	hud.game.store.set_build(car(),b)
	hud.game.store.keep()

func draw():
	var D=hud.dial
	var g=hud.game
	D.game=g
	D.plates=1.
	var tips=g.ask_tyres()
	var z=hud.size
	hud.draw_rect(Rect2(Vector2.ZERO,z),Color(.01,.03,.045,.42))
	var w=648.
	var x=(z.x-w)*.5
	var y=maxf(10.,(z.y-372.)*.5)
	D.card(x,y,w,300.)
	D.text(x+16.,y+9.,"HAVA VE LASTİK",30,D.BONE)
	D.text(x+w-16.,y+8.,g.track_data().name,20,D.AMBER,2)
	D.text(x+w-16.,y+27.,hud.outlook(false),16,D.FADE.lightened(.25),2)
	# Yarış boyunca hava.
	var n=tips.slots.size()
	var room=(w-32.)/n
	for i in n:
		var s=tips.slots[i]
		var cx=x+16.+i*room
		D.block(cx,y+52.,room-4.,8.,D.TINT[s[3]])
		D.text(cx,y+63.,s[0],16,D.FADE)
		D.text(cx,y+79.,s[1],20,D.BONE)
		D.text(cx,y+98.,s[2],16,D.TINT[s[3]].lightened(.3))
	# Lastikler.
	var on=fitted()
	var wide=(w-32.+6.)/NAMES.size()
	for i in NAMES.size():
		var cx=x+16.+i*wide
		var cw=wide-6.
		var mine=g.store.owns(car(),"tyre",i)
		var can=Kit.allowed(car(),"tyre",i)
		var edge=D.AMBER if i==on else (D.BONE if i==picked else D.EDGE)
		D.card(cx,y+124.,cw,128.,Color(D.AMBER,.2) if i==on else D.PLATE,edge)
		D.text(cx+cw*.5,y+129.,NAMES[i],18,D.AMBER if i==on else D.BONE,1)
		var k=0
		for r in [["Kuru",D.AMBER],["Islak",D.TINT[4]],["Kar",D.TINT[2]],["Toprak",D.TINT[8].lightened(.25)]]:
			D.text(cx+7.,y+150.+k*16.,r[0],16,D.FADE)
			D.cells(cx+50.,y+155.+k*16.,5,tips.tyres[i].marks[k]/5.,6.,8.,D.plain(r[1]))
			k+=1
		var state="TAKILI" if i==on else ("SENİN" if mine else hud.cash(Shop.cost("tyre",i,car())))
		D.text(cx+cw*.5,y+218.,state if can else "UYMAZ",18,D.AMBER if i==on else (D.MINT if mine else D.BONE),1)
		if i==tips.best:
			D.card(cx,y+240.,cw,18.,Color(D.MINT,.95),D.MINT)
			D.text(cx+cw*.5,y+241.,"ÖNERİLEN",16,D.INK,1)
		if can:hud.touchable(Rect2(cx,y+124.,cw,134.),"tyre_%d"%i)
	var look=picked if picked>=0 else on
	D.text(x+16.,y+270.,Shop.car(Kit.base(car())).name+"  ·  "+NAMES[look]+": "+SUITS[look],18,D.BONE)
	D.text(x+w-16.,y+270.,hud.cash(g.store.d.money),18,D.AMBER,2)
	# Düğmeler.
	var by=y+310.
	key(Rect2(x,by,130.,48.),"to_room" if g.net.on() else "to_tracks","GERİ")
	if picked>=0:
		var price=Shop.cost("tyre",picked,car())
		var rich=g.store.d.money>=price
		key(Rect2(x+144.,by,300.,48.),"tyre_buy",("AL VE TAK   " if rich else "PARAN YETMİYOR   ")+hud.cash(price),false,rich)
	key(Rect2(x+w-190.,by,190.,48.),"to_room" if g.net.on() else "start","TAMAM" if g.net.on() else "BAŞLA",true)

func key(r:Rect2,id:String,t:String,strong:=false,live:=true):
	var D=hud.dial
	var down=hud.pressed==id
	D.card(r.position.x,r.position.y,r.size.x,r.size.y,Color(D.BONE,.95) if down else (Color(D.AMBER,.96) if strong else D.PLATE),Color("fff0c8") if strong else D.EDGE)
	D.text(r.get_center().x,r.get_center().y-14.,t,28 if strong else 22,D.INK if strong or down else (D.BONE if live else D.FADE),1)
	hud.touchable(r,id)
