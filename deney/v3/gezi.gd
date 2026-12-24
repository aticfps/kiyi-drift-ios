extends SceneTree
# Long walks over hills: how he moves on the screen, step by step, and where it jerks.
const L=preload("res://world/land.gd")
var g
func _init():go()
func go():
	load("res://life/folk.gd").share=0.;load("res://life/undead.gd").share=0.
	root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate();root.add_child(g)
	g.set_physics_process(false);g.set_process(false)
	await process_frame
	g.on_action("life")
	var w=g.walker
	var base=w.hero.p
	var tx=11.6/300.
	var rng=RandomNumberGenerator.new();rng.seed=int(OS.get_environment("TOHUM"))
	var tot=0;var over=[0,0,0];var worst=[]
	var turns=0
	for run in 14:
		var p=base+Vector2(rng.randf_range(-4000,4000),rng.randf_range(-4000,4000))
		if L.dist(p)<60.:continue
		var dir=Vector2.from_angle(rng.randf()*TAU)
		w.has_car=false;w.world_solids=[];w.world=null;w.blocks.clear();w.extra.clear()
		w.hero.p=p;w.velocity=Vector2.ZERO;w.face(dir);w.pose()
		g.view_on_foot(0.,true)
		var ys=[];var hs=[];var pc=[]
		for i in 120*14:
			w.gathered=w.hero.p;w.gathered_version=g.scene.version;w.blocks.clear()
			w.step(1./120.,g,dir.rotated(w.YAW),true,1.)
			g.view_on_foot(1./120.)
			if i%2==0:continue
			var d=w.hero.body.position-g.camera.position
			ys.append(d.dot(g.camera.basis.y)/tx);hs.append(w.hero.body.position);pc.append(w.motion.speed)
		for i in range(40,ys.size()):
			var j=absf(ys[i]-2.*ys[i-1]+ys[i-2])
			tot+=1
			for k in 3:
				if j>[.05,.2,.6][k]:over[k]+=1
			worst.append([j,hs[i],pc[i],pc[i]-pc[i-1]])
	worst.sort_custom(func(a,b):return a[0]>b[0])
	print("kare ",tot," | sicrama >0.05 px: ",over[0]," >0.2: ",over[1]," >0.6: ",over[2])
	for k in range(0,40,8):
		var q=Vector2(worst[k][1].x,worst[k][1].z)
		print("  %.2f px  egim %.2f  yol %.1f m  hiz %.2f d %.3f  %s"%[worst[k][0],L.slope(q).length(),L.road_at(q)[9],worst[k][2],worst[k][3],L.biome(q)])
	quit()
