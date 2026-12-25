extends SceneTree
# Galerideki küçük araba resimleri: oyundaki model, oyundaki renk paleti, saydam zemin.
# Yeni ya da değişen her arabadan sonra çalıştırılır; check.gd eskiyeni fark eder.
#   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1120x560 --script tests/thumbs.gd -- [id ...]
const W:=140
const H:=70
const K:=8
const Shop=preload("res://race/shop.gd")
func _init():go()
func go():
	var ids=Array(OS.get_cmdline_user_args())
	if ids.is_empty():ids=Shop.CARS.map(func(c):return c.id)
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://thumbs%d.json"%OS.get_process_id())
	g.sharp=true
	g.store.d.track=0
	root.add_child(g)
	while g.me==null:await process_frame
	g.to_garage()
	# Odada değil, açık havada ve yukarıdan çekilir.
	g.garage.leave()
	g.me.start(-24.,0.)
	g.veil=0.
	g.set_physics_process(false)
	g.set_process(false)
	g.circuit.hide()
	g.cloud.hide()
	g.hud.hide()
	g.fall.hide()
	root.transparent_bg=true
	var lut=Image.load_from_file("res://art/palette_lut.png")
	lut.convert(Image.FORMAT_RGB8)
	for id in ids:
		g.me.dress(id,Shop.colour(id,-1 if Shop.car(id).own!="" else int(g.store.d.paint.get(id,0))))
		g.me.sim.yaw=PI-1.02
		for k in 3:g.me.pose(.02,true)
		g.record_eye(true)
		g.eye_from=g.eye_to
		g._process(.001)
		# Oyundakinden biraz daha yandan bakar ki arabanın yan çizgisi okunsun.
		g.camera.rotation.x=-.62
		# Yüksek kasalı arabada biraz geri çekilir.
		var over=maxf(0.,Shop.Makes.kind(id).get("spec",{}).get("tall",2.4)-2.4)
		g.camera.size=3.3+over*1.1
		g.camera.position=Vector3(g.me.sim.p.x,g.me.sim.springs.y+.7+over*.5,g.me.sim.p.y)+g.camera.basis.z*g.BACK
		g.me.car.reset_physics_interpolation()
		for c in g.me.car.get_children():c.reset_physics_interpolation()
		for k in 3:await process_frame
		await RenderingServer.frame_post_draw
		var shot=root.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		if shot.get_size()!=Vector2i(W*K,H*K):shot.resize(W*K,H*K,Image.INTERPOLATE_BILINEAR)
		small(shot,lut).save_png("res://art/cars/%s.png"%id)
		print(id)
	# Hangi çizimden alındıkları.
	var stamp={}
	for c in Shop.CARS:stamp[c.id]=mark(c.id)
	var f=FileAccess.open("res://art/cars/stamp.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(stamp,"\t"))
	f.close()
	quit()

static func mark(id:String)->int:
	var spec=load("res://cars/list.gd").of(id).duplicate()
	# Fiyat ve huy resmi değiştirmez.
	for k in ["price","note","power","top","grip","angle","snap","save","kg","front","drive","gears","engine","class"]:spec.erase(k)
	return JSON.stringify(spec).hash()

# Sekiz noktanın ortalaması, sonra oyunun 80 rengi. Kenar ya vardır ya yoktur.
static func small(shot:Image,lut:Image)->Image:
	var raw=shot.get_data()
	var out=Image.create(W,H,false,Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var sum=[0.,0.,0.,0.]
			for j in K:
				var at=((y*K+j)*W*K+x*K)*4
				for i in K:
					var a=raw[at+3]/255.
					sum[0]+=raw[at]*a
					sum[1]+=raw[at+1]*a
					sum[2]+=raw[at+2]*a
					sum[3]+=a
					at+=4
			if sum[3]<K*K*.5:continue
			var c=Vector3(sum[0],sum[1],sum[2])/(sum[3]*255.)
			var l=c.dot(Vector3(.24,.66,.1))
			c=Vector3(l,l,l).lerp(c,1.09)*Vector3(1.05,1.,.96)
			c+=Vector3(.024,.034,.081)*(1.-smoothstep(.04,.53,l))
			var q=(c*32.).floor().clamp(Vector3.ZERO,Vector3.ONE*31.)
			out.set_pixel(x,y,lut.get_pixel(int(q.z)*32+int(q.x),int(q.y)))
	return out
