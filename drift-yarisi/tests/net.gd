extends SceneTree
# Çok oyunculu: aynı bilgisayarda birden çok oyun birbirine bağlanır, birlikte sürer. Hepsini
# tests/net.py başlatır ve yazdıklarını karşılaştırır. Tek başına çalıştırmak için:
#   godot --headless --path . --script tests/net.gd -- <host|guest> <ad> <kişi> <kip> [port=N] [kop=sn] [hava=..]
var g
var a:=PackedStringArray()
var who:=""
var bad:=0
func _init():run()
func opt(k:String,d:String)->String:
	for x in a:
		if x.begins_with(k+"="):return x.substr(k.length()+1)
	return d
func check(ok:bool,what:String):
	if not ok:bad+=1
	print("%s %s %s"%[who,"tamam" if ok else "HATA",what])
func until(f:Callable,sec:float)->bool:
	var end=Time.get_ticks_msec()+sec*1000.
	while Time.get_ticks_msec()<end:
		if f.call():return true
		await process_frame
	return f.call()
func run():
	a=OS.get_cmdline_user_args()
	who=a[1]
	var host=a[0]=="host"
	var n=int(a[2])
	var mode=a[3]
	g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://net_%s_%d.json"%[who,OS.get_process_id()])
	g.store.d.name=who
	g.store.d.sky={"how":"manual","sky":opt("hava","clear"),"hour":2,"season":2 if opt("hava","clear")=="snow" else 0}
	if not host:
		g.store.d.mode="free"
		g.store.d.car="van"
		g.store.d.cars=["coupe","van"]
		# Konuğun arabası parçalı ve plakalı; kuranın plaka yazısını görmek istemiyor.
		g.store.d.plates=false
	var mod={"rim":3,"wing":3,"motor":2,"height":-1,"plate":1,"text":"34 APR 27","number":"7"}
	if not host:mod.erase("wing")
	for s in mod:if s in ["rim","wing","motor"]:g.store.own(g.store.d.car,s,mod[s])
	g.store.set_build(g.store.d.car,mod)
	var sent=g.store.full(g.store.d.car)
	print("%s KURULUM %s"%[who,sent])
	root.add_child(g)
	while g.me==null:await process_frame
	g.net.port=int(opt("port","47811"))
	g.net.only=PackedStringArray(["127.0.0.1"])
	await until(func():return g.veil<=0.,5.)
	var net=g.net
	if host:
		g.store.d.places[g.Tracks.LIST[int(opt("pist","2"))].id]=3
		g.act("net_open")
		g.act("net_make")
		check(net.role=="host" and g.page=="room","oda kuruldu")
		g.act("mode_"+mode)
		check(await until(func():return net.people.size()==n,30.),"%d kişi geldi"%n)
		g.act("track"+opt("pist","2"))
		check(await until(func():return net.all_ready() and not g.next.is_valid(),40.),"herkes hazır")
		await create_timer(1.).timeout
		g.act("go")
		g.act("net_begin")
	else:
		g.act("net_open")
		check(await until(func():return not net.rooms.is_empty(),25.),"oda bulundu")
		if net.rooms.is_empty():return await end()
		var room=net.rooms.values()[0]
		check(room.same and room.name=="KUR","odanın adı ve sürümü")
		g.act("net_join_"+net.rooms.keys()[0])
		check(await until(func():return net.role=="guest" and net.mine()!=null,8.),"odaya girdi")
		check(await until(func():return g.store.d.track==int(opt("pist","2")) and g.built==g.store.d.track and g.mode=="menu" and not g.next.is_valid(),20.),"kuranın pisti geldi")
		check(g.store.d.mode==mode,"kuranın kipi geldi")
		check(g.sky.recipe.seed==net.recipe.seed,"kuranın havası geldi")
		var file=JSON.parse_string(FileAccess.get_file_as_string(g.store.path)) if FileAccess.file_exists(g.store.path) else null
		g.store.keep()
		file=JSON.parse_string(FileAccess.get_file_as_string(g.store.path))
		check(int(file.track)==0 and file.mode=="free","kendi pisti dosyada durur")
		g.act("net_ready")
	check(await until(func():return g.mode=="grid",40.),"dizildi")
	print("%s DIZI %s %s %s"%[who,g.built,g.play,str(g.net.line.map(func(c):return [c.id,c.name,c.car,c.bot]))])
	for r in g.racers:
		var c=g.net.line.filter(func(x):return x.id==r.id)
		if c.is_empty() or c[0].bot:continue
		var parts=g.Shop.Kit.read(r.kind)
		check(parts.get("rim",0)==3 and parts.get("motor",0)==2 and parts.get("height",0)==-1 and parts.get("number","")=="7",r.name+" parçalarıyla geldi: "+r.kind)
		check((parts.get("text","")=="34 APR 27")==(host or r==g.me),r.name+" plaka yazısı "+("görünür" if parts.has("text") else "gizli"))
	check(await until(func():return g.mode=="drive",40.),"başladı")
	print("%s BASLA %.3f %.3f"%[who,net.now(),net.go_at])
	var money=g.store.d.money
	var brain=load("res://race/brain.gd").new()
	brain.setup(hash(who),.55+.1*net.my_id,[-1.5,1.5,0.,.7][net.my_id])
	brain.wild=mode=="drift"
	g.me.set_meta("level",.6)
	var quit_at=float(opt("kop","0"))
	var from=net.go_at
	var due=ceilf(net.now()*2.)/2.
	var jumped=mode=="free"
	var laps=g.track_data().laps
	var step=0
	var seconds=float(opt("sure","26"))
	while true:
		await physics_frame
		step+=1
		var t=net.now()
		if not net.on() or not net.racing:break
		if g.mode=="drive":
			if step%2==0:
				g.me.level()
				brain.think(1./60.,g.me.sim)
				g.L.track.deck=false
			g.hud.fingers={}
			for k in [["gas",brain.gas>0.],["reverse",brain.gas<0.],["left",brain.steer<-.12],["right",brain.steer>.12],["brake",brain.brake],["turbo",brain.turbo]]:
				if k[1]:g.hud.fingers[k[0]]=k[0]
		if t-from>10. and not jumped:
			# Yarış kısa sürsün: herkes son tura geçer.
			jumped=true
			for r in g.racers:
				if r.far!=null or r.done:continue
				r.travel+=(laps-1)*g.circuit.track.length
				r.lap=laps-1
		if t>=due:
			for r in g.racers:print("%s YER %.1f %d %d %.2f %.2f %.2f %.1f"%[who,due,r.id,int(r.far==null),r.sim.p.x,r.sim.p.y,r.sim.yaw,r.sim.v.length()])
			due+=.5
		if quit_at>0. and t-from>quit_at:
			print("%s KOPTU"%who)
			# Haber veremeden ölen uygulama gibi.
			if opt("ani","")!="":
				print("%s BITTI ansızın"%who)
				OS.kill(OS.get_process_id())
			return await end()
		if g.mode=="end" and net.everyone_done():break
		if mode=="free" and t-from>seconds:break
		if t-from>150.:break
	if not net.on():
		check(opt("kapanir","")!="","oda kapandı")
		check(await until(func():return g.mode=="menu" and g.page=="net" and g.built==0 and g.store.d.mode=="free",10.),"kendi pistine döndü")
		return await end()
	if mode!="free":
		check(g.mode=="end","bitti")
		check(g.store.d.money>money,"para kazandı")
		check(g.store.d.places.size()<=1 and g.store.d.stars.is_empty(),"odada yıldız yok")
		print("%s SONUC %s"%[who,str(g.order.map(func(r):return [r.id,snappedf(r.finish,.01),r.points,r.done]))])
	# Yolun haritası: değişmeyen yanı bire bir, aşınması neredeyse aynı olmalı.
	var skin=g.skin
	var still=PackedByteArray()
	var worn=[]
	for i in skin.rows*skin.W:
		still.append_array([skin.cells[i*4],skin.cells[i*4+2],skin.cells[i*4+3]])
		var k=int(i*40./(skin.rows*skin.W))
		if worn.size()<=k:worn.append(0.)
		worn[k]+=skin.cells[i*4+1]/255./(skin.rows*skin.W/40.)
	print("%s DERI %d %s"%[who,hash(still),",".join(worn.map(func(v):return "%.3f"%v))])
	print("%s HAVA %.2f %.3f %.2f"%[who,g.sky.gone,g.sky.weather.wetness,g.sky.lying])
	# Kuran biraz bekler ki ötekiler sonucu görsün.
	await create_timer(3. if host else 1.).timeout
	if host:check(net.people.all(func(p):return p.id==0 or not p.away) or mode=="free","konuklar odaya döndü")
	if host or mode!="free":g.act("menu")
	check(await until(func():return g.mode=="menu" and g.page=="room" and not net.racing,10.),"odaya döndü")
	await create_timer(2.).timeout
	check(net.on() and net.people.size()==int(opt("kalan",a[2])) if host else true,"kimse düşmedi")
	# Konuk biraz daha durur ki kuran herkesi görsün.
	if not host:await create_timer(5.).timeout
	await end()
func end():
	print("%s BITTI %d hata"%[who,bad])
	DirAccess.remove_absolute(g.store.path)
	g.net.leave()
	await process_frame
	quit(int(bad>0))
