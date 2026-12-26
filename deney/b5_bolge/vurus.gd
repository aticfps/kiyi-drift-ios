extends SceneTree
# How much a trigger or a blow is worth: share that hits, harm each, by weapon and distance; and what a
# whole fight takes. Runs on the old tree and the new one. AMAC=0..3 (new only), N
const L=preload("res://world/land.gd")
func _init():go()
func go():
	var env=func(k,d):return OS.get_environment(k) if OS.has_environment(k) else d
	var g=load("res://coast.tscn").instantiate();root.add_child(g)
	for k in 4:await process_frame
	g.set_physics_process(false);g.life.file="";g.on_action("life_new")
	var l=g.life
	var u=l.undead
	var f=l.fight
	var p=Vector2.ZERO
	for i in 9000:
		var q=Vector2(sin(i*1.3),cos(i*2.1))*(1500.+i*1.7)
		var v=L.sample(q)
		if v[1]>90. and v[3]<.15 and v[4]<.05 and absf(v[7])>90. and L.slope(q).length()<.03:
			p=q;break
	g.scene.update(p,999.);g.scene.finish();g.walker.start(g,p);l.at=p
	var aims=int(env.call("AMAC","0"))
	var n=int(env.call("N","240"))
	var new_="aim_" in f
	if new_:f.aim_=aims
	l.dice.seed=5;u.dice.seed=5
	var way=Vector2.RIGHT
	for gun in ["pistol","revolver","shotgun","sawn","carbine","smg","rifle"]:
		var line=gun
		for d in [3.,7.,14.]:
			if d>f.GUN[gun].far*.95:continue
			var hits=0;var harm=0.;var kills=0;var parts={}
			for i in n:
				u.list.clear();u.bodies.clear()
				var z=u.rise(p+way*d+Vector2(0.,randf_range(-.0,.0)),0,30+i%40)
				z.yaw=Vector2.UP.angle_to(-way);z.clip="reach" if i%3 else "idle";z.t=fposmod(i*.137,1.);z.hp=50.;z.heat=5.;z.y=L.y(z.p)
				var gun_={"id":gun,"load":9}
				var st=f.GUN[gun].duplicate()
				var spread=l.person.k("aim")*(st.spread+.05*(1.-l.body.grip()))
				var base=l.dice.randfn(0.,spread*(1. if st.shots==1 else .5))
				var told={}
				var many=st.get("burst",1)
				var up=l.dice.randfn(0.,spread*(.4 if st.shots==1 else .2)) if new_ else 0.
				var at=f.line_up(p,way,st.far) if new_ else [way,0.]
				for k in st.shots*many:
					var one=st.shots*many==1
					var aim=at[0].rotated(base+(0. if one else l.dice.randfn(0.,st.spread)))
					if new_:f.trace(p,aim,st,told,at[1]+up+(0. if one else l.dice.randfn(0.,st.spread*.4)))
					else:f.trace(p,aim,st,told)
				var got=50.-z.hp
				if got>0.:hits+=1
				if new_ and f.told_part[1]>0.:parts[f.told_part[0]]=parts.get(f.told_part[0],0)+1
				if new_:f.told_part=[-1,0.]
				harm+=got
				if got>=1.:kills+=1
			line+="  %2dm: isabet %3d%% zarar %.2f tek %3d%%"%[int(d),hits*100/n,harm/n,kills*100/n]
			if aims>0 and d==7.:line+=str(parts)
		print("OUT ",line)
	for id in ["axe","bat","shovel","sledge","crowbar","sickle","knife","pitchfork","scythe","fist"]:
		var B=preload("res://life/bout.gd")
		var harm=0.;var parts={}
		for i in n:
			u.list.clear();u.bodies.clear()
			var z=u.rise(p+way*.95,0,30+i%40)
			z.yaw=Vector2.UP.angle_to(-way);z.clip="reach" if i%3 else "claw";z.t=fposmod(i*.137,1.);z.hp=50.;z.heat=5.;z.y=L.y(z.p)
			var ways=B.WAYS[id].moves
			var move=ways[i%ways.size()]
			f.blow={"id":id,"move":move,"way":way,"t":0.,"secs":1.}
			f.hit(z,f.blow_of(id,move),1.)
			f.blow={}
			harm+=50.-z.hp
			if new_:parts[f.told_part[0]]=parts.get(f.told_part[0],0)+1
		print("OUT %-9s zarar %.3f %s"%[id,harm/n,parts])
	quit()
