extends SceneTree
# gar.gd -- <liste.json>: garaj odasında parçalı arabaların görüntüleri.
const Kit=preload("res://kit.gd")
func _init():run()
func run():
	var list=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var Cars=load("res://cars/list.gd")
	var g=load("res://main.tscn").instantiate()
	g.store=load("res://store.gd").new("user://gar%d.json"%OS.get_process_id())
	g.store.d.track=0
	root.add_child(g)
	while g.me==null:await process_frame
	g.to_garage()
	g.veil=0.
	g.set_physics_process(false)
	g.set_process(false)
	g.hud.hide()
	g.fall.hide()
	for k in 3:
		g._process(.01)
	var at=Vector3(g.me.sim.p.x,0.,g.me.sim.p.y)
	g.me.sim.yaw=0.
	g.me.pose(.02,true)
	at.y=g.me.car.position.y-g.me.sim.springs.y+g.me.sim.springs.ground[0]
	g.circuit.hide()
	g.cloud.hide()
	var room=load("res://oda.gd").new()
	var mat=room.build()
	room.position=at
	g.add_child(room)
	g.light.look_at_from_position(Vector3.ZERO,-Vector3(-.42,1.,.5),Vector3.UP)
	g.light.shadow_enabled=true
	g.light.shadow_bias=.09
	g.light.shadow_normal_bias=1.6
	g.light.shadow_caster_mask=0xffffffff
	g.light.directional_shadow_max_distance=30.
	RenderingServer.set_default_clear_color(Color("1b1c26"))
	var c=g.camera
	c.projection=Camera3D.PROJECTION_PERSPECTIVE
	c.near=.1
	c.far=60.
	g.pixel.material.set_shader_parameter("deep",1.)
	g.pixel.material.set_shader_parameter("lift",.7)
	g.pixel.material.set_shader_parameter("origin",Vector2.ZERO)
	g.pixel.material.set_shader_parameter("shift",Vector2.ZERO)
	root.msaa_3d=Viewport.MSAA_4X
	var n=0
	for q in list:
		var id=q.car
		var base=Cars.of(id)
		if q.has("pick"):
			n+=1
			id="%s#%d"%[q.car,n]
			var spec=Kit.apply(base,q.pick,id)
			if q.has("second"):spec.second=q.second
			Cars.index[id]=spec
			base=spec
		g.me.dress(id,Color(q.get("own",base.get("own","fff8e9"))))
		g.me.sim.yaw=q.get("yaw",0.)
		for k in 3:g.me.pose(.02,true)
		var car=g.me.car
		var low=q.get("low",0.)
		car.body.position.y-=low
		car.panels.material.set_shader_parameter("axle",base.wheel.r+.02+low)
		var camb=deg_to_rad(q.get("camber",0.))
		for i in 4:
			car.wheels[i][0].rotation.z=camb*(1. if i<2 else -1.)*(-1.)*(1. if i%2==0 else .6)
			if i%2==0:car.wheels[i][0].rotation.y=-q.get("steer",0.)
		car.reset_physics_interpolation()
		for x in car.get_children():x.reset_physics_interpolation()
		for m in [mat,car.panels.material]:
			for z in {"daylight":Vector3(.86,.84,.92),"soft":0.,"level":.8,"gain":1.05,"dark":0.}.keys():
				m.set_shader_parameter(z,{"daylight":Vector3(.86,.84,.92),"soft":0.,"level":.8,"gain":1.05,"dark":0.}[z])
		car.panels.material.set_shader_parameter("lens",Vector4(1,1,1,1)*q.get("lens",0.))
		var o=q.cam
		var aim=at+Vector3(q.get("tx",0.),o[3],q.get("tz",0.))
		var dir=Vector3(sin(o[0])*cos(o[1]),sin(o[1]),cos(o[0])*cos(o[1]))
		c.fov=o[4]
		c.position=aim+dir*o[2]
		c.look_at(aim,Vector3.UP)
		c.h_offset=q.get("dx",0.)
		c.v_offset=q.get("dy",0.)
		for k in 3:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/claude-0/s/634793573549/scratchpad/bak/%s.png"%q.name)
	quit()
