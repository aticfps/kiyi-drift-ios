extends SceneTree
func _init():
	var o={}
	for n in [["back","back"],["front","front"],["run","run"],["kalk","up"]]:
		var d=FileAccess.open("/tmp/claude-0/s/988608902158/scratchpad/v6/dusus/%s.dat"%n[0],FileAccess.READ).get_var()[n[0]]
		if n[1]!="up":d.frames=d.frames.slice(0,67)
		o[n[1]]=d
	var f=FileAccess.open("res://life/falls.dat",FileAccess.WRITE);f.store_var(o);f.close()
	print("OUT ",o.up.frames.size());quit()
