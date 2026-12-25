extends SceneTree
# Temporary: plans the roads of a country on every core, over and over, to find a rare crash.
# EAGER=1: the scripts the land loads late are loaded before; ALONE=1: one thread only.
func _init():
	var t0=Time.get_ticks_msec()
	var Genesis=load("res://world/genesis.gd")
	var L=load("res://world/land.gd")
	var R=load("res://world/ranks.gd")
	if OS.get_environment("EAGER")=="1":
		for f in [L.passes,L.ways,L.flyovers,L.tracks]:f.call()
	var n=int(OS.get_environment("MANY"))
	var from=int(OS.get_environment("FROM"))
	for k in n:
		if k>0 or from>0:Genesis.use(1000+from+k)
		if OS.get_environment("ALONE")=="1":
			for c in R.askers(Vector2i(2,-3),2):R.needs(c)
		else:R.survey(Vector2i(2,-3))
	print("ROADS ",n," ",R.routes.size()," ms ",Time.get_ticks_msec()-t0," cores ",OS.get_processor_count())
	quit()
