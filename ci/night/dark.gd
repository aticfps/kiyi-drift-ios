extends SceneTree
# A town in a night without a lamp: nothing may shine there. Counts the dots that do, from a
# car that stands still, and tells where and in what colour. Run by hand on Apple hardware
# Its first count is the game as it is, the others tell what the dots are made of.
# (.github/workflows/apple-night.yml), whose drivers show seams that no other one shows.
const FRAMES:=14
const SPOTS:=7
const FLOOR:=52
var g
func _init():go()
func grab()->Image:
	await RenderingServer.frame_post_draw
	return root.get_viewport().get_texture().get_image()
func count(name:String):
	var all=0
	var lit=0
	var seen={}
	var last:Image
	for i in SPOTS:
		g.sim.p=Vector2(-556.+i*1.137,709.5+i*.031)
		g.sim.v=Vector2.ZERO
		g.view_on_car(0.,true)
		for k in 3:await process_frame
		for k in FRAMES:
			var im=await grab()
			im.convert(Image.FORMAT_RGB8)
			var w=im.get_width()
			var h=im.get_height()
			var d=im.get_data()
			var car=Rect2i(int(w*.40),int(h*.32),int(w*.2),int(h*.3))
			var here=0
			for y in range(1,h,2):
				for x in range(0,w,2):
					var o=(y*w+x)*3
					if d[o]<FLOOR and d[o+1]<FLOOR and d[o+2]<FLOOR:continue
					if car.has_point(Vector2i(x,y)):continue
					here+=1
					var c="%d,%d,%d"%[d[o]/12*12,d[o+1]/12*12,d[o+2]/12*12]
					if not seen.has(c):seen[c]=[0,Vector3i(i,x,y)]
					seen[c][0]+=1
			all+=here
			if here>0:
				lit+=1
				last=im
	var keys=seen.keys()
	keys.sort_custom(func(a,b):return seen[a][0]>seen[b][0])
	print("DARK ",name," dots ",all," in ",lit," of ",SPOTS*FRAMES," pictures ",keys.slice(0,7).map(func(k):return [k,seen[k]]))
	if last!=null and OS.get_environment("OUT")!="":last.save_png(OS.get_environment("OUT")+"/"+name+".png")
func go():
	g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	for k in 6:await process_frame
	g.opening.end()
	for k in 4:await process_frame
	g.kept_seed=1453
	g.on_action("free")
	g.set_date(22.+1.25/24.)
	g.close_view=false
	g.lights.state=0
	g.sim.p=Vector2(-553,709.5)
	g.sim.yaw=-PI/2
	g.aim=preload("res://world/land.gd").xyz(g.sim.p)
	g.scene.update(g.sim.p,90.)
	g.scene.finish()
	g.hud.hide()
	for k in 60:await process_frame
	print("DARK on ",RenderingServer.get_video_adapter_name()," ",RenderingServer.get_video_adapter_api_version()," ",root.size)
	await count("as_it_is")
	var was=RenderingServer.get_default_clear_color()
	RenderingServer.set_default_clear_color(Color.GREEN)
	await count("green_ground")
	RenderingServer.set_default_clear_color(Color.BLACK)
	await count("black_ground")
	RenderingServer.set_default_clear_color(was)
	g.light.shadow_enabled=false
	await count("no_shadows")
	g.light.shadow_enabled=true
	var houses=[]
	for k in g.scene.chunks:for item in g.scene.chunks[k].items:if item.get("node")!=null:houses.append(item.node)
	for n in houses:n.hide()
	await count("no_houses")
	quit()
