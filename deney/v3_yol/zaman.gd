extends SceneTree
const L=preload("res://world/land.gd")
func _init():
	var code=int(OS.get_environment("TOHUM"))
	if code!=0:load("res://world/genesis.gd").use(code)
	var t=Time.get_ticks_usec()
	L.road_at(Vector2(100,100))
	var a=Time.get_ticks_usec()-t
	var worst=0;var all=0
	for k in range(1,9):
		t=Time.get_ticks_usec()
		L.road_at(Vector2(100+k*1100,100))
		var d=Time.get_ticks_usec()-t
		worst=maxi(worst,d);all+=d
	print("OUT ilk bolge %.0f ms, sonraki 8 bolge ortalama %.0f en cok %.0f ms"%[a/1000.,all/8000.,worst/1000.])
	quit()
