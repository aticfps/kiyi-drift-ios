extends SceneTree
# Works out the films of all animals and writes them to life/gaits.res:
# godot --headless --path . --script deney/v3_hayvan/yaz.gd
const Beasts=preload("res://life/beasts.gd")
const Wild=preload("res://life/wild.gd")
const Limbs=preload("res://life/limbs.gd")
func _init():
	var dir=ProjectSettings.globalize_path("res://deney/v3_hayvan/olum/")
	var deaths={}
	for f in DirAccess.get_files_at(dir):deaths.merge(FileAccess.open(dir+f,FileAccess.READ).get_var())
	var r=Resource.new()
	for kind in Beasts.WHAT.size():
		for male in (2 if kind in Wild.SEXED else 1):
			var form=Beasts.body(kind,male==1).form
			form.stride=Beasts.PACE[kind].stride
			var im=Limbs.film(form,deaths)
			r.set_meta(Limbs.key(kind,male==1),[im.get_data(),form.gone])
			print(form.name," ",male," ",form.gone)
	print("OUT ",ResourceSaver.save(r,Limbs.BAKED,ResourceSaver.FLAG_COMPRESS))
	quit()
