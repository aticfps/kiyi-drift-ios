extends Node
# Fires every gun at a line of the dead, as in the scene of a player whose game stopped at a
# shot. Runs as the main scene of an iOS build on a simulator (.github/workflows/apple-fire.yml).
func _ready():go.call_deferred()
func say(what:String):
	print("FIRE ",what)
	printerr("FIRE ",what)
func wait(n:int):
	for k in n:await get_tree().process_frame
func go():
	say("start mobile=%s video=%s audio=%s"%[OS.has_feature("mobile"),RenderingServer.get_video_adapter_name(),AudioServer.get_driver_name()])
	seed(5)
	load("res://life/folk.gd").share=0.
	load("res://life/events.gd").share=0.
	var g=load("res://coast.tscn").instantiate()
	get_tree().root.add_child(g)
	await wait(4)
	var s=g.life
	g.opening.end()
	s.file=""
	g.on_action("creative")
	var items=load("res://life/items.gd")
	var guns=load("res://life/fight.gd").GUN
	s.creative.go_to(Vector2(11335,-8320))
	await wait(60)
	say("there")
	for id in ["rifle","shotgun","carbine","revolver","pistol","smg","sawn","rifle"]:
		s.bag=[items.make(id,1,{"load":guns[id].holds}),items.make(guns[id].ammo,99)]
		s.hunt.arm=id
		for k in 5:
			s.undead.list.clear()
			var p=s.here()
			for j in 8:
				var z=s.undead.rise(p+Vector2(4.+j*1.1,.05*j),0,j*7+3+k)
				z.heat=9.
			s.fight.filling=0.
			s.fight.rest=0.
			s.bag[0].load=guns[id].holds
			s.bag[0].erase("jam")
			s.hunt.hold()
			for j in 20:
				s.hunt.way=Vector2.RIGHT
				await get_tree().process_frame
			say("%s %d"%[id,k])
			s.hunt.loose()
			await wait(25)
	say("DONE shots=%d"%s.blast.shots)
	await wait(30)
	get_tree().quit()
