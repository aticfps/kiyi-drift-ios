extends SceneTree
# Is every kind of building really on the screen? Each one is drawn twice, once with its
# node hidden: where the picture stays the same, nothing was drawn. Needs a screen and is
# meant for the graphics driver of a Mac or a phone, which refuses shaders others accept:
# godot --rendering-driver opengl3 --path . --script res://tests/seen.gd
const L=preload("res://world/land.gd")
const Landmark=preload("res://world/landmark.gd")
var g
var blank:=0

func _init():go()

func shot()->Image:
	for k in 2:await process_frame
	await RenderingServer.frame_post_draw
	var i=root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i

func differ(a:Image,b:Image)->int:
	var x=a.get_data()
	var y=b.get_data()
	var n=0
	for i in range(0,x.size(),12):
		if absi(x[i]-y[i])+absi(x[i+1]-y[i+1])+absi(x[i+2]-y[i+2])>18:n+=1
	return n

func go():
	print("SCREEN ",RenderingServer.get_video_adapter_vendor()," / ",RenderingServer.get_video_adapter_name()," / ",RenderingServer.get_video_adapter_api_version())
	g=load("res://coast.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.on_action("free")
	g.hud.visible=false
	g.set_physics_process(false)
	g.set_date(4.45)
	g.climate.forced=[0.,0.,0.,0.]
	g.weather.reset(g.climate)
	var places=[]
	var towns=[]
	for x in range(-2,3):
		for z in range(-2,3):
			var n=L.node(x,z)
			if not n.is_empty():towns.append(n)
	towns.sort_custom(func(a,b):return a.radius<b.radius)
	if not towns.is_empty():
		for k in [0,towns.size()/3,towns.size()*2/3,towns.size()-1]:places.append(towns[k].p)
	var seen={}
	for p in places:
		g.scene.update(p,999.)
		g.scene.finish()
		for c in g.scene.chunks.values():
			for it in c.items:
				if it.kind!="house" or it.gone:continue
				var s=it.get("build")
				var name="shelter" if s==null else "%s/%s/%s"%[s.use,s.get("kind",""),s.top]
				if seen.has(name):continue
				seen[name]=true
				var at=Vector2(it.base.x,it.base.z)
				g.walker.start(g,at)
				g.view_on_foot(0.,true)
				g.camera.size=30.
				g.paint()
				var a=await shot()
				it.node.visible=false
				var b=await shot()
				it.node.visible=true
				var n=differ(a,b)
				if n<150:
					blank+=1
					print("BLANK ",name," ",n," at ",at.round())
				else:print("DRAWN ",name," ",n)
				if seen.size() in [2,6] and OS.has_environment("SEEN_PICTURE"):
					a.resize(480,int(480.*a.get_height()/a.get_width()))
					print("PICTURE ",seen.size()," ",Marshalls.raw_to_base64(a.save_jpg_to_buffer(.7)))
	print("SEEN %d kinds, BLANK=%d"%[seen.size(),blank])
	quit(1 if blank>0 else 0)
