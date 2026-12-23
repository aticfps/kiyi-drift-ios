extends RefCounted
# The worlds somebody has begun. The one that is played lies in the file it always lay in;
# the others stand beside it, numbered. A new world never costs an old one.
const L=preload("res://world/land.gd")
const Genesis=preload("res://world/genesis.gd")
# As many as the page shows beside the one that is played.
const MOST:=6

var life

func setup(to):life=to

# kind: "life" or "creative".
func base(kind:String)->String:
	if life.file=="":return ""
	return life.creative.file_of(life.file) if kind=="creative" else life.file

func place(kind:String,slot:int)->String:
	var b=base(kind)
	return b if slot==0 or b=="" else b.get_basename()+"_dunya%d."%slot+b.get_extension()

static func there(path:String)->bool:
	return path!="" and (FileAccess.file_exists(path) or FileAccess.file_exists(path+".old"))

# [{"slot","seed","made","time","lives","over","began"}], the played one first.
func list(kind:String)->Array:
	var out=[]
	for slot in range(0,99):
		var path=place(kind,slot)
		if not there(path):
			if slot>MOST:break
			continue
		var data=life.read(path)
		if data.is_empty():continue
		out.append({"slot":slot,"seed":data.get("seed",Genesis.HOME),"made":data.get("made",0),"time":data.time,"lives":data.lives,"over":data.over,"began":data.began})
	return out

func free_slot(kind:String)->int:
	for slot in range(1,99):
		if not there(place(kind,slot)):return slot
	return -1

func full(kind:String)->bool:
	return there(base(kind)) and free_slot(kind)>MOST

static func shift(from:String,to:String):
	for end in ["",".old",".new"]:
		if FileAccess.file_exists(from+end):DirAccess.rename_absolute(from+end,to+end)

# The played one goes to the others. False if there is no room at all.
func store(kind:String)->bool:
	life.written()
	if not there(base(kind)):return true
	var slot=free_slot(kind)
	if slot<0:return false
	shift(base(kind),place(kind,slot))
	return true

# That one is played from now on, the present one takes its place.
func open(kind:String,slot:int):
	if slot==0 or base(kind)=="" or not there(place(kind,slot)):return
	life.written()
	var aside=base(kind)+".tmp"
	shift(base(kind),aside)
	shift(place(kind,slot),base(kind))
	shift(aside,place(kind,slot))

func drop(kind:String,slot:int):
	life.written()
	if base(kind)=="":return
	for end in ["",".old",".new"]:
		if FileAccess.file_exists(place(kind,slot)+end):DirAccess.remove_absolute(place(kind,slot)+end)
