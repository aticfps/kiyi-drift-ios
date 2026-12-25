extends SceneTree
# Proof of a fault in Godot 4.8 (gdscript_vm.cpp, OPCODE_OPERATOR): run it alone, not in the game.
# godot --headless --path . --script res://deney/yaris_kaniti.gd crashes nearly every time.
# Many small functions, each run for the first time by every core at once. TYPED=1: the same with
# types written out. WARM=1: each run once by one core before.
func _init():
	var typed=OS.get_environment("TYPED")=="1"
	var src="extends RefCounted\n"
	var n=3000
	for i in n:
		src+=("static func f%d(a:float,b:float)->float:\n\treturn a*b+a-b*a+b\n" if typed else "static func f%d(a,b):\n\treturn a*b+a-b*a+b\n")%i
	src+="static func all(k):\n\tvar s=0.\n"
	for i in n:src+="\ts+=f%d(1.5,2.5)\n"%i
	src+="\treturn s\n"
	var g=GDScript.new()
	g.source_code=src
	g.reload()
	if OS.get_environment("WARM")=="1":g.all(0)
	var t=WorkerThreadPool.add_group_task(func(k):g.all(k),4,4,true)
	WorkerThreadPool.wait_for_group_task_completion(t)
	print("RACED")
	quit()
