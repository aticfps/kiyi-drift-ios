extends RefCounted
# The page of worlds: those that have been begun, to go on in or to give up, and the world
# of the free drive. Drawn on drive/touch.gd.
const Genesis=preload("res://world/genesis.gd")
const TABS:=[["life","HAYATTA KALMA"],["creative","YARATICI"],["free","SERBEST SÜRÜŞ"]]
const LEFT:=62.
const TOP:=92.

var hud
var pad=preload("res://drive/seedpad.gd").new()
var tab:="life"
var worlds:=[]
var picked:=0
# A new creative world is being chosen.
var making:=false
# Asked once whether it shall go.
var sure:=false
var said:=""

func setup(to):
	hud=to
	pad.setup(to)
	pad.at=Vector2(LEFT,TOP+8)

func open(on:=""):
	if on!="":tab=on
	making=false
	sure=false
	said=""
	picked=0
	worlds=hud.game.life.shelf.list(tab) if tab!="free" else []
	if tab=="free":pad.choose(hud.game.kept_seed)

func back_box()->Rect2:return Rect2(LEFT,20,46,44)
func tab_box(i:int)->Rect2:return Rect2(LEFT+56+i*164,20,158,44)
func row(i:int)->Rect2:return Rect2(LEFT,TOP+i*38,300,35)
func new_box()->Rect2:return Rect2(LEFT,TOP+7*38+2,300,34)
func side(i:int)->Rect2:return Rect2(LEFT+536,TOP+92+i*46,236,40)
func go_box()->Rect2:return Rect2(LEFT+536,TOP+226,236,50)

func touch(p:Vector2):
	var asked=sure
	sure=false
	said=""
	hud.queue_redraw()
	if back_box().grow(4).has_point(p):
		if making:open()
		else:hud.action.emit("home")
		return
	for i in TABS.size():
		if tab_box(i).has_point(p):
			open(TABS[i][0])
			return
	if tab=="free" or making:
		pad.touch(p)
		if go_box().grow(3).has_point(p):
			if pad.typing:pad.settle()
			if making:
				hud.game.life.next_seed=pad.code
				hud.action.emit("creative")
			else:
				hud.game.settle_free(pad.code)
				hud.action.emit("free")
		return
	if new_box().grow(2).has_point(p):
		if hud.game.life.shelf.full(tab):said="Raf dolu: önce bir dünyayı sil"
		elif tab=="life":hud.action.emit("maker_new")
		else:
			making=true
			pad.choose(Genesis.any())
		return
	for i in worlds.size():
		if row(i).has_point(p):picked=i
	if worlds.is_empty():return
	var w=worlds[picked]
	if side(0).grow(2).has_point(p):
		DisplayServer.clipboard_set(str(w.seed))
		said="Tohum kopyalandı"
	elif side(1).grow(2).has_point(p):
		if not asked:
			sure=true
			return
		hud.game.life.shelf.drop(tab,w.slot)
		open()
		said="Dünya silindi"
	elif go_box().grow(3).has_point(p):
		hud.game.life.shelf.open(tab,w.slot)
		hud.action.emit(tab)

func strike(e:InputEventKey):
	if (tab=="free" or making) and pad.strike(e):hud.queue_redraw()
	elif e.keycode==KEY_ESCAPE:hud.action.emit("home")

# --- Drawing ----------------------------------------------------------------------------

func when(w:Dictionary)->String:
	var c=hud.game.climate
	var out="%s, %d. gün"%[c.SEASONS[c.season_of(w.time)],int(w.time)+1]
	if tab=="life":out+=("  /  %d. kişi"%w.lives if w.lives>1 else "")+("  /  öldü" if w.over!="" else "")
	return out

func draw():
	hud.frame(back_box(),hud.GLASS,hud.RIM,12)
	hud.arrow(back_box().get_center(),PI,hud.WHITE,.7)
	for i in TABS.size():
		var r=tab_box(i)
		var on=tab==TABS[i][0]
		hud.frame(r,Color(hud.GOLD,.95) if on else hud.GLASS,hud.RIM,12)
		hud.label(r.get_center()+Vector2(0,5),TABS[i][1],13,hud.INK if on else hud.WHITE,true)
	if tab=="free" or making:
		pad.draw()
		var words=["Serbest ve karda sürüş","bu dünyada geçer."] if tab=="free" else ["Yeni yaratıcı dünya.","Eskisi rafta kalır."]
		for i in 2:hud.label(Vector2(LEFT+538,TOP+26+i*18),words[i],13,hud.WHITE)
		main("SÜRÜŞE ÇIK" if tab=="free" else "DÜNYAYI KUR")
		return
	for i in worlds.size():
		var w=worlds[i]
		var r=row(i)
		var on=i==picked
		hud.frame(r,Color(.17,.3,.33,.96) if on else Color(.035,.1,.135,.85),Color(hud.TEAL,.9) if on else Color(1.,1.,1.,.14),9,2 if on else 1)
		hud.label(r.position+Vector2(12,16),Genesis.show(w.seed),15,hud.WHITE)
		hud.label(r.position+Vector2(12,30),when(w),10,hud.DIM)
		if w.slot==0:hud.label(Vector2(r.end.x-62,r.position.y+23),"SON",11,hud.GOLD)
	if worlds.is_empty():hud.label(Vector2(LEFT+2,TOP+22),"Henüz başlanmış bir dünya yok.",14,hud.WHITE)
	var full=hud.game.life.shelf.full(tab)
	hud.frame(new_box(),Color(hud.GLASS,.4) if full else hud.GLASS,hud.RIM,9)
	hud.label(new_box().get_center()+Vector2(0,5),"+  YENİ DÜNYA",13,hud.DIM if full else hud.GOLD,true)
	if said!="":hud.label(Vector2(LEFT+538,TOP+222-12),said,12,hud.GOLD)
	if worlds.is_empty():return
	var w=worlds[picked]
	pad.draw_map(Rect2(LEFT+316,TOP,204,204),w.seed)
	hud.label(Vector2(LEFT+538,TOP+14),"TOHUM",11,hud.DIM)
	hud.label(Vector2(LEFT+538,TOP+40),Genesis.show(w.seed),22,hud.WHITE)
	hud.label(Vector2(LEFT+538,TOP+60),when(w),12,hud.WHITE)
	hud.label(Vector2(LEFT+538,TOP+78),("Üretim sürümü %d"%w.made if w.made>0 else "Eski sürümden"),11,hud.DIM)
	for i in 2:
		var bad=i==1 and sure
		hud.frame(side(i),Color("8d3324") if bad else hud.GLASS,hud.RIM,10)
		hud.label(side(i).get_center()+Vector2(0,5),["TOHUMU KOPYALA","EMİN MİSİN? HER ŞEYİ GİDER" if bad else "SİL"][i],13 if not bad else 12,hud.WHITE,true)
	main("BU DÜNYADA OYNA")

func main(text:String):
	hud.frame(go_box(),Color(hud.GOLD,.96),Color(1.,1.,1.,.35),14)
	hud.label(go_box().get_center()+Vector2(0,6),text,16,hud.INK,true)
