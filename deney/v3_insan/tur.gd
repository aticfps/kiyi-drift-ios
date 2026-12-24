extends SceneTree
# A row of people in the game's own picture; the same people in the old and the new figure.
const L=preload("res://world/land.gd")
const Figure=preload("res://life/figure.gd")
const Person=preload("res://life/person.gd")
const Items=preload("res://life/items.gd")
const Motion=preload("res://life/motion.gd")
func _init():go()
# build, woman, skin, hair colour, style, beard, clothes {id:[tint,weave]}, held, walking phase or -1, facing
const ROWS:={
	"tip":[
		["slim",false,1,1,0,0,{"tee":["b8483c",0],"jeans":["",6],"sneakers":["",0]},"",-1.,.25,"pockets"],
		["plain",false,2,0,0,1,{"hoodie":["56606a",0],"cargo":["",0],"boots":["",0]},"",-1.,-.3,"ease"],
		["broad",false,0,2,0,2,{"shirt":["8b3f33",2],"jeans":["",6],"boots":["",0]},"axe",-1.,.2,"wide"],
		["heavy",false,1,0,5,2,{"shirt":["6d7d4e",0],"track":["",7],"sneakers":["",0]},"",-1.,-.2,"folded"],
		["old",false,1,4,5,1,{"sweater":["7a4a4a",0],"cargo":["5a5340",0],"boots":["",0]},"",-1.,.35,""],
		["slim",true,0,3,1,0,{"tee":["5c7a48",0],"jeans":["",6],"sneakers":["",0]},"",-1.,-.25,"hip"],
		["plain",true,3,0,4,0,{"shirt":["d8d0c0",0],"skirt":["",0],"boots":["",0]},"",-1.,.3,"ease"],
		["broad",true,2,0,2,0,{"sweater":["c49a3c",4],"cargo":["",0],"boots":["",0]},"",-1.,-.3,"folded"]],
	"giysi":[
		["plain",false,1,0,0,1,{"shirt":["8a6a4a",0],"jacket":["4e6272",0],"jeans":["",6],"boots":["",0],"beanie":["",0]},"",.1,.6],
		["broad",false,2,0,0,2,{"sweater":["",0],"parka":["",0],"thermal":["",0],"boots":["",0],"bag":["",0]},"rifle",-1.,-.4],
		["plain",true,0,2,2,0,{"sweater":["",0],"raincoat":["",0],"jeans":["",6],"rubber":["",0]},"",.35,1.1],
		["heavy",false,3,0,0,0,{"tee":["d8d0c0",0],"hivis":["",0],"cargo":["",0],"boots":["",0],"hard_hat":["",0]},"crowbar",-1.,.1],
		["slim",true,1,0,3,0,{"shirt":["7fa7a6",0],"lab_coat":["",0],"jeans":["3a3f46",0],"sneakers":["",0]},"",.6,-.9],
		["old",true,0,4,1,0,{"sweater":["6b4a52",0],"skirt":["3a3f46",0],"boots":["",0],"kerchief":["",0],"scarf":["",0]},"",-1.,.2],
		["broad",false,1,0,0,1,{"camo_top":["",3],"plate_vest":["",0],"camo_legs":["",3],"combat_boots":["",0],"helmet":["",0]},"carbine",-1.,-.3],
		["plain",false,1,1,0,0,{"shirt":["8a6a4a",0],"leather_jacket":["",0],"jeans":["",6],"boots":["",0],"pack":["",0]},"",.85,PI+.5]]}
func go():
	var neu=OS.get_environment("YENI")=="1"
	var row=ROWS[OS.get_environment("SIRA")]
	row=[0,2,3,4,5,6,7].map(func(k):return row[k])
	var hour=float(OS.get_environment("SAAT")) if OS.has_environment("SAAT") else 4.45
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.opening.end()
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	g.climate.jump(hour);l.time=hour
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.04:
			p=q;break
	g.scene.update(p,999.);g.scene.finish()
	g.walker.start(g,p);l.at=p;g.walker.hero.body.hide();g.hud.hide()
	g.view_on_foot(0.,true)
	var right=Vector2(g.camera.basis.x.x,g.camera.basis.x.z).normalized()
	var near=Vector2(g.camera.basis.z.x,g.camera.basis.z.z).normalized()
	var all=[]
	for i in row.size():
		var w=row[i]
		var node=Node3D.new();g.add_child(node)
		var f=Figure.new()
		Person.colour(f,{"skin":w[2],"hair":w[3],"long":w[4]==1,"style":w[4],"woman":w[1],"beard":w[5],"top":0,"fat":{"heavy":.04,"slim":-.012}.get(w[0],0.)})
		var size=.95 if w[1] else 1.
		if neu:
			f.form(w[0]);f.bearded=w[5]==2
			size*=f.BUILDS[w[0]][4]
		var worn={}
		for id in w[6]:
			var more={}
			if w[6][id][0]!="":more.tint=w[6][id][0]
			if w[6][id][1]!=0:more.weave=w[6][id][1]
			worn[Items.DEF[id].slot]=Items.make(id,1,more)
		f.build(node,Items.outfit(worn))
		f.hold(w[7])
		node.scale=Vector3.ONE*size
		node.position=L.xyz(p)
		node.rotation.y=g.walker.YAW+PI+w[9]
		var m=Motion.new(f)
		m.speed=1.2;m.stride=i*.37
		m.snap();m.tick(0.)
		if false:
			var q=Figure.stand()
			match w[10]:
				"hip":
					# The weight on one leg, a hand on the hip.
					for e in [[Figure.ROLL,.06],[Figure.LEAN,-.1],[Figure.STEP_R,.16],[Figure.KNEE_R,.3],[Figure.WIDE_R,.1],[Figure.OUT_L,.72],[Figure.SWING_L,-.3],[Figure.IN_L,1.1],[Figure.ELBOW_L,1.75],[Figure.TILT,.05]]:q[e[0]]=e[1]
				"folded":
					for e in [[Figure.SWING_L,.42],[Figure.SWING_R,.36],[Figure.IN_L,1.05],[Figure.IN_R,1.05],[Figure.ELBOW_L,1.7],[Figure.ELBOW_R,1.62],[Figure.OUT_L,.1],[Figure.OUT_R,.1],[Figure.WIDE_L,.08],[Figure.WIDE_R,.08],[Figure.BEND,.05]]:q[e[0]]=e[1]
				"pockets":
					for e in [[Figure.OUT_L,.3],[Figure.OUT_R,.3],[Figure.SWING_L,-.18],[Figure.SWING_R,-.18],[Figure.ELBOW_L,.75],[Figure.ELBOW_R,.75],[Figure.IN_L,.55],[Figure.IN_R,.55],[Figure.SHRUG,.012],[Figure.STEP_L,.12],[Figure.KNEE_L,.2],[Figure.NOD,-.08]]:q[e[0]]=e[1]
				"wide":
					for e in [[Figure.WIDE_L,.12],[Figure.WIDE_R,.12],[Figure.OUT_L,.2],[Figure.OUT_R,.2],[Figure.ELBOW_L,.35],[Figure.ELBOW_R,.35]]:q[e[0]]=e[1]
				"ease":
					for e in [[Figure.ROLL,-.05],[Figure.LEAN,.08],[Figure.STEP_L,.14],[Figure.KNEE_L,.28],[Figure.WIDE_L,.08],[Figure.ELBOW_L,.3],[Figure.LOOK,.35]]:q[e[0]]=e[1]
			f.settle(q)
		if neu:f.outline(float(OS.get_environment("CIZGI")) if OS.has_environment("CIZGI") else 1.).set_shader_parameter("bones",f.rows)
		all.append([node,f,m,i])
	var lines=float(OS.get_environment("SATIR")) if OS.has_environment("SATIR") else 300.
	g.pixel.material.set_shader_parameter("lines",lines*4.67/11.6);g.fit_resolution()
	for z in 4:await process_frame
	g.camera.size=4.67;g.aim=L.xyz(p+near*.35,.85);g.camera.position=g.aim+g.camera.basis.z*g.back;g.jump_camera();g.place_camera(1.)
	var out=FileAccess.open(OS.get_environment("OUT"),FileAccess.WRITE)
	var R=Vector2(3.1,1.15)
	for k in 303:
		for e in all:
			# At an even pace round an oval.
			if not e[0].has_meta("a"):e[0].set_meta("a",TAU*e[3]/all.size())
			var a=e[0].get_meta("a")
			var way=Vector2(-sin(a)*R.x,cos(a)*R.y)
			a+=1.2/30./way.length();e[0].set_meta("a",a)
			e[0].position=L.xyz(p+right*cos(a)*R.x+near*sin(a)*R.y)
			var d=(right*way.x+near*way.y).normalized()
			e[0].rotation.y=atan2(-d.x,-d.y)
			for h in 2:
				e[2].travel(1.2,1./60.);e[2].tick(1./60.)
			if e[1].material.next_pass!=null:e[1].material.next_pass.set_shader_parameter("bones",e[1].rows)
		await process_frame
		await RenderingServer.frame_post_draw
		if k<3:continue
		var im=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8);out.store_buffer(im.get_data())
	print("OUT ok ",root.get_texture().get_size())
	quit()
