extends SceneTree
func _init():
	var d=FileAccess.open("/tmp/claude-0/s/988608902158/scratchpad/v6/oyun/life/falls.dat",FileAccess.READ).get_var()
	var r=Resource.new()
	# Flat, four numbers a joint: small and quick to read.
	for n in d:
		var turns=PackedFloat32Array();var hips=PackedVector3Array()
		for fr in d[n].frames:
			for q in fr[0]:turns.append_array([q.x,q.y,q.z,q.w])
			hips.append(fr[1])
		r.set_meta(n,[turns,hips])
	print("OUT ",ResourceSaver.save(r,"res://life/falls.res",ResourceSaver.FLAG_COMPRESS))
	quit()
