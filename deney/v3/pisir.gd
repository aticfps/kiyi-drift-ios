extends SceneTree
# Bakes the CC0 clips to what life/figure.gd needs: per frame 13 global turns and the hip's place.
const PAIR:=["pelvis","spine_02","Head","upperarm_l","upperarm_r","lowerarm_l","lowerarm_r","thigh_l","thigh_r","calf_l","calf_r","foot_l","foot_r"]
const KEEP:=["Idle_Torch_Loop","Pistol_Shoot","Punch_Cross","LayToIdle","ClimbUp_1m","Walk_Loop","Walk_Formal_Loop","Jog_Fwd_Loop","Sprint_Loop","Idle_Loop","Crouch_Fwd_Loop","Crouch_Idle_Loop","Death01","Hit_Chest","Hit_Knockback","PickUp_Table","Fixing_Kneeling","Zombie_Idle_Loop","Zombie_Scratch","Zombie_Walk_Fwd_Loop","TreeChopping_Loop","Walk_Carry_Loop","Roll","Sword_Attack","Push_Loop"]
func _initialize():go.call_deferred()
func go():
	await process_frame
	var out={"fps":60,"clips":{}}
	for n in ["UAL1_Standard","UAL2_Standard"]:
		var d=FBXDocument.new();var st=FBXState.new()
		d.append_from_file("/home/user/iafahim/humanoid-clips/com.humanoid.clips/Models/"+n+".fbx",st)
		var r=d.generate_scene(st,60.)
		root.add_child(r)
		var ap=r.find_children("*","AnimationPlayer",true,false)[0]
		var sk=r.find_children("*","Skeleton3D",true,false)[0]
		var world=sk.global_transform
		if n=="UAL1_Standard":
			out.rest=PAIR.map(func(b):return world*sk.get_bone_global_rest(sk.find_bone(b)))
			for b in ["root","pelvis","spine_01","spine_02","spine_03","neck_01","Head","upperarm_l","lowerarm_l","hand_l","thigh_l","calf_l","foot_l","ball_l","ball_leaf_l"]:print(b," ",(world*sk.get_bone_global_rest(sk.find_bone(b))).origin)
		for a in ap.get_animation_list():
			var name=a.get_slice("|",1)
			if not name in KEEP:continue
			ap.play(a);ap.pause()
			var frames=[]
			var len_=ap.get_animation(a).length
			for f in int(round(len_*60.))+1:
				ap.seek(minf(f/60.,len_),true)
				frames.append((PAIR+["root","ball_l","ball_r"]).map(func(b):return world*sk.get_bone_global_pose(sk.find_bone(b))))
			out.clips[name]={"len":len_,"frames":frames}
			print(name," ",frames.size()," kok ",frames[0][13].origin," -> ",frames[-1][13].origin)
		r.queue_free()
	var f=FileAccess.open("/tmp/claude-0/s/988608902158/scratchpad/v3/klipler.dat",FileAccess.WRITE)
	f.store_var(out);f.close()
	quit()
