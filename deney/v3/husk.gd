extends SceneTree
func _init():
	var H=load("res://life/husk.gd")
	var F=load("res://life/figure.gd");var M=load("res://life/motion.gd")
	var out=[]
	for n in ["drag","reach","limp","claw","run"]:
		var f=F.new();var m=M.new(f)
		for i in 12:
			var r=H.moment(m,n,i/12.)
			for x in r[0]:out.append(snappedf(x,.0001))
			out.append(snappedf(r[1],.0001))
	print("HUSK ",hash(out)," ",out.size());quit()
