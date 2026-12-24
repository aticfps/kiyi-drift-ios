extends RefCounted
# What was found out about the roads of a world, kept on the device. Looking for them takes
# seconds in a country nobody has been to; whoever comes back reads them in a moment.
# Nothing here is needed: without the file, or with one of another version, all of it is
# simply looked for again, and comes out the same.
const L=preload("res://world/land.gd")
const Ranks=preload("res://world/ranks.gd")
const Genesis=preload("res://world/genesis.gd")
# Worlds kept, and how much has to be new before one is written again.
const MOST:=4
const WORTH:=60
# The scripts these roads follow from: a file made by others is of no use.
const FROM:=["land","ranks","passes","wayside","motorway","cityplan","townplan","landmark","aftermath"]

static var dir:="user://roads"
# Checks run headless and leave the files of the player alone.
static var on:=DisplayServer.get_name()!="headless"
static var written:=0
static var maker:=0

static func path_of(code:int)->String:
	return dir+"/%d.map"%code

static func stamp()->Array:
	if maker==0:
		maker=1
		for name in FROM:
			var file="res://world/"+name+".gd"
			if not FileAccess.file_exists(file):file+="c"
			maker=hash([maker,FileAccess.get_file_as_bytes(file)])
	return [Genesis.VERSION,L.SEED,maker]

static func size()->int:
	return L.straights.size()+L.passes().climbs.size()+Ranks.laid.size()

# After going to a world, before anybody asks about its roads. True if something was known.
static func recall()->bool:
	written=0
	if not on:return false
	var file=FileAccess.open_compressed(path_of(L.SEED),FileAccess.READ,FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(path_of(L.SEED)) else null
	if file==null:return false
	var had=file.get_var()
	file.close()
	if not had is Array or had.size()!=3 or not had[0] is Array or had[0]!=stamp() or not had[1] is Array or had[1].size()!=2:return false
	for list in had[1]:for d in list:if not d is Dictionary:return false
	if hash(had[1])!=had[2]:return false
	for k in 2:
		var to=held()[k]
		var lock=[L.lock,Ranks.lock][k]
		lock.lock()
		for n in to.size():to[n].merge(had[1][k][n])
		lock.unlock()
	written=size()
	return true

static func held()->Array:
	return [[L.straights,L.passes().climbs],[Ranks.costs,Ranks.worths,Ranks.laid,Ranks.routes,Ranks.known]]

# From any thread, while the world stays (world.gd, look_ahead). True if it was written.
static func keep()->bool:
	if not on or size()<written+WORTH:return false
	var mark=stamp()
	var what=[]
	for k in 2:
		var lock=[L.lock,Ranks.lock][k]
		lock.lock()
		what.append(held()[k].map(func(d):return d.duplicate()))
		lock.unlock()
	written=size()
	DirAccess.make_dir_recursive_absolute(dir)
	var path=path_of(mark[1])
	var file=FileAccess.open_compressed(path+".new",FileAccess.WRITE,FileAccess.COMPRESSION_ZSTD)
	if file==null:return false
	file.store_var([mark,what,hash(what)])
	var fine=file.get_error()==OK
	file.close()
	if not fine or DirAccess.rename_absolute(path+".new",path)!=OK:
		DirAccess.remove_absolute(path+".new")
		return false
	thin()
	return true

# The worlds he has not been to for the longest time make room.
static func thin():
	var all=[]
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".map"):all.append([FileAccess.get_modified_time(dir+"/"+f),f])
	all.sort_custom(func(a,b):return a[0]>b[0])
	for old in all.slice(MOST):DirAccess.remove_absolute(dir+"/"+old[1])
