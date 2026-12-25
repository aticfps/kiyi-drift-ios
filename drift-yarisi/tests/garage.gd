extends SceneTree
# Garajın denetimi: her arabada her sayfa ve her seçenek açılır, düğmeler ekrana sığar ve
# birbirinin üstüne binmez, sürgüler ve klavye çalışır, çıkınca her şey yerine döner.
#   godot --headless --path . --script tests/garage.gd -- 1/4 [en]
const Kit=preload("res://cars/kit.gd")
const Shop=preload("res://race/shop.gd")
const L=preload("res://world/land.gd")
var g
var bad:=0
func _init():go.call_deferred()
func ok(name:String,on:bool,more:=""):
	if not on:
		bad+=1
		print("  HATA ",name," ",more)
func draw():
	g.hud.queue_redraw()
	await process_frame
	await process_frame
# Çizilen düğmeler: ekranın içinde, parmağa yeter, üst üste değil.
func look(where:String):
	await draw()
	var full=Rect2(Vector2.ZERO,g.hud.size)
	var hot=g.hud.hot
	ok(where+" düğme var",hot.size()>0)
	for i in hot.size():
		ok(where+" ekranda",full.encloses(hot[i][0]),str(hot[i]))
		for j in i:
			var both=hot[i][0].intersection(hot[j][0])
			ok(where+" üst üste",both.size.x<=1. or both.size.y<=1.,"%s %s"%[hot[i][1],hot[j][1]])
	for t in g.hud.tracks_:
		ok(where+" sürgü ekranda",full.encloses(t[0]),t[1])
		for h in hot:ok(where+" sürgü düğmenin üstünde",not t[0].intersects(h[0]),"%s %s"%[t[1],h[1]])
func drag(id:String,share:float):
	await draw()
	for t in g.hud.tracks_:
		if t[1]!=id:continue
		var y=t[0].get_center().y
		g.hud.press(0,Vector2(t[0].get_center().x,y),true)
		g.hud.slide(0,Vector2(t[0].position.x+t[0].size.x*share,y))
		g.hud.press(0,Vector2(t[0].position.x+t[0].size.x*share,y),false)
		return
	ok("sürgü yok",false,id)
func go():
	var a=OS.get_cmdline_user_args()
	var part=(a[0] if a.size()>0 else "1/1").split("/")
	g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://garage%d.json"%OS.get_process_id())
	g.store.tester=true
	g.store.d.all=true
	g.store.d.sound=false
	root.add_child(g)
	while g.me==null:await process_frame
	g.hud.set_anchors_preset(Control.PRESET_TOP_LEFT)
	g.hud.size=Vector2(float(a[1]) if a.size()>1 else 896.,414.)
	var land=L.track
	g.to_garage()
	g.veil=0.
	var n=0
	var all=0
	for k in Shop.CARS.size():
		if k%int(part[1])!=int(part[0])-1:continue
		var id=Shop.CARS[k].id
		n+=1
		g.act("car_"+id)
		if g.garage.page!="main":g.garage.go("main")
		await look(id+" araba")
		g.garage.go("parts")
		for tab in g.garage.tabs():
			g.garage.act("tab_"+tab[0])
			for slot in g.garage.slots(tab[0]):
				g.garage.act("slot_"+slot)
				if n<=3:await look(id+" "+slot)
				for v in g.garage.choices(slot):
					g.garage.act("opt_%d"%v)
					all+=1
					ok(id+" takılır",int(Kit.read(g.me.kind).get(slot,0))==v and int(Kit.read(g.store.full(id)).get(slot,0))==v,"%s %d"%[slot,v])
		g.garage.act("undo")
		ok(id+" eskisi",g.me.kind==id,g.me.kind)
		for page in ["tune","plate","profile","diff"]:
			g.garage.go(page)
			await look(id+" "+page)
		g.garage.go("paint")
		for b in g.garage.game.hud.workshop.BRUSH:
			g.garage.act("brush_"+b[0])
			await look(id+" "+b[0])
		if n>3:continue
		# Sürgüler uçlara kadar gider, sıfırlanınca fabrikaya döner.
		g.garage.go("tune")
		for t in Kit.TUNE:
			for s in [0.,1.]:
				await drag("g_dial_"+t.id,s)
				var want=g.garage.least(t) if s==0. else t.most
				ok(id+" "+t.id,int(Kit.read(g.store.full(id)).get(t.id,0))==want,"%s beklenen %d"%[g.store.full(id),want])
		g.garage.act("zero")
		ok(id+" sıfırlanır",g.store.full(id)==id)
		g.garage.go("paint")
		g.garage.act("brush_body")
		await drag("g_dial_hue",.4)
		ok(id+" renk",g.store.paint(id) is String,str(g.store.paint(id)))
		for f in 6:g.garage.act("set_finish_%d"%f)
		ok(id+" yüzey",g.me.car.panels.material.get_shader_parameter("finish")==5)
		g.garage.act("num_7")
		g.garage.act("num_7")
		ok(id+" numara",Kit.read(g.store.full(id)).get("number","")=="77")
		g.garage.go("plate")
		g.garage.act("set_plate_1")
		for c in ["3","4","space","A","P","X","space","2","7"]:g.garage.act("key_"+c)
		# X Türkiye düzeninde olmaz.
		ok(id+" il düzeni",g.garage.hint!="" and not Kit.read(g.store.full(id)).has("text"))
		for i in 4:g.garage.act("key_del")
		for c in ["R","space","2","7"]:g.garage.act("key_"+c)
		ok(id+" plaka",g.garage.hint=="" and Kit.read(g.store.full(id)).get("text","")=="34 APR 27",g.store.full(id))
		g.garage.go("profile")
		g.garage.act("profile_2")
		ok(id+" profil kopyayla başlar",g.store.rows(id).on==2 and Kit.read(g.me.kind).get("number","")=="77")
		g.garage.act("num_off")
		g.garage.act("profile_0")
		ok(id+" profiller ayrı",Kit.read(g.me.kind).get("number","")=="77" and not Kit.read(id+"#"+g.store.rows(id).rows[2].b).has("number"))
	# Kayıt dosyadan aynen gelir.
	g.store.keep()
	var r=load("res://store.gd").new(g.store.path)
	r.tester=true
	r.load_()
	for car in g.store.d.builds:ok("kayıt "+car,r.full(car)==g.store.full(car) and str(r.paint(car))==str(g.store.paint(car)))
	g.to_menu()
	ok("zemin geri gelir",L.track==land and not g.garage.visible and g.circuit.visible and g.fall.visible)
	ok("ışık geri gelir",is_equal_approx(g.light.shadow_bias,.035))
	for i in 30:await process_frame
	ok("bakış geri gelir",g.view.kind!=g.View.ROOM and g.camera.h_offset==0.)
	DirAccess.remove_absolute(g.store.path)
	print("%d araba, %d parça, %d hata"%[n,all,bad])
	quit(int(bad>0))
