extends SceneTree
# Ölçüm turunu kısaltılmış süreyle baştan sona dener: beş pist, iki kamera, sonuç, eski kayda dönüş.
#   godot --headless --path . --script tests/survey.gd
var bad:=0
func _init():run()
func ok(what:String,yes:bool,more:=""):
	print("  %s  %s %s"%["tamam" if yes else "HATA ",what,more])
	if not yes:bad+=1
func until(f:Callable,s:float)->bool:
	var t=Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec()-t<s*1000.:await process_frame
	return f.call()
func run():
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://survey%d.json"%OS.get_process_id())
	g.store.tester=true
	g.store.d.track=1
	g.store.d.view=3
	g.store.d.mode="drift"
	root.add_child(g)
	await until(func():return g.me!=null,20.)
	var S=g.survey
	var money=g.store.d.money
	g.act("settings")
	g.act("survey")
	for i in S.STOPS.size():
		ok("durak %d"%(i+1),await until(func():return g.mode=="drive" and S.stop==i and g.next.is_null(),25.),g.track_data().id)
		ok("kendi sürer",g.me.brain!=null and g.track_data().id==S.STOPS[i][0] and g.view.wanted()==2)
		for k in 2:
			S.wait=0.
			S.left=.2
			var had=S.rows.size()
			await until(func():return S.rows.size()>had,5.)
	ok("sonuç ekranı",g.mode=="end" and g.result.has("survey") and S.rows.size()==10,S.summary())
	ok("iki kamera da ölçülür",S.rows[0][1]=="Takip" and S.rows[1][1]=="Klasik" and S.rows.all(func(r):return not r[2].is_empty()))
	ok("kayıt değişmez",g.store.d.track==1 and g.store.d.mode=="drift" and g.store.d.view==3 and g.store.d.money==money and g.store.d.laps.is_empty())
	g.act("menu")
	ok("menüye döner",await until(func():return g.mode=="menu" and g.veil<=0.,10.) and g.view.forced==-1 and g.built==1)
	g.act("settings")
	g.act("survey")
	await until(func():return g.mode=="grid" and g.veil<=0.,20.)
	g.act("pause")
	g.act("menu")
	ok("yarıda bırakılır",await until(func():return g.mode=="menu" and g.veil<=0.,10.) and not S.on and g.built==1 and g.view.forced==-1)
	DirAccess.remove_absolute(g.store.path)
	print("%d hata"%bad)
	quit(bad)
