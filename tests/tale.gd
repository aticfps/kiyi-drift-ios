extends RefCounted
# Checks of the story, run by tests/check.gd (PART=tale): the name of the game, the table of
# words, foreign names of people and places, and old saves that take them over.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Folk=preload("res://life/folk.gd")
const Items=preload("res://life/items.gd")
const Story=preload("res://life/story.gd")
const Kerbside=preload("res://world/kerbside.gd")
const Outpost=preload("res://world/outpost.gd")
const Sign=preload("res://world/sign.gd")
const FILE:="user://check_tale.save"
# Whom one met before the story was written, and what stood on the signs.
const GONE:=["Derya","Nermin","Pamuk","Hasan","Murat","Yusuf","Cemal","Selim","Kemal","Orhan","Halil","Zeynep","Fatma","Hülya","Songül","Sibel","ANADOLU","YAKAMOZ","TCD","PTT","KIYI DRIFT","Kıyı İstasyonu"]
var t
var g
var s

func _init(to):
	t=to

func run(tree:SceneTree):
	brand()
	words()
	names()
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	await tree.process_frame
	g.set_physics_process(false)
	g.set_process(false)
	s=g.life
	s.file=FILE
	if FileAccess.file_exists(FILE):DirAccess.remove_absolute(FILE)
	old_save()
	if FileAccess.file_exists(FILE):DirAccess.remove_absolute(FILE)
	s.file=""
	g.free()

func brand():
	t.test(ProjectSettings.get_setting("application/config/name")=="The Silence","the name under the icon")
	var preset=FileAccess.get_file_as_string("res://export_presets.cfg")
	t.test('application/bundle_identifier="com.aticfps.kiyidrift"' in preset,"the same app as before for the App Store and for the saves")
	t.test(preset.count("res://art/icon.png")==2 and load("res://art/icon.png").get_size()==Vector2(1024,1024),"an icon of 1024 pixels")
	var icon=load("res://art/icon.png").get_image()
	t.test(not icon.detect_alpha(),"without holes: the store refuses them")
	t.test(load("res://art/logo.png").get_size()==Vector2(1200,420),"the name, drawn")

# Every key the code asks for is there, in every tongue, with as many gaps as in the first.
func words():
	var asked={}
	var find=RegEx.create_from_string('Tale\\.(?:say|page|get_)\\("([a-z0-9_.]*[a-z0-9_])"')
	var bad=[]
	var old=[]
	for dir in ["life","world","drive"]:
		for f in DirAccess.get_files_at("res://"+dir):
			if not f.ends_with(".gd"):continue
			var text=FileAccess.get_file_as_string("res://%s/%s"%[dir,f])
			for m in find.search_all(text):asked[m.get_string(1)]=f
			for w in GONE:if w in text:old.append("%s: %s"%[f,w])
	for id in load("res://life/airtime.gd").LINES.keys()+load("res://life/airtime.gd").EARLY:asked["cast."+id]="saga.gd"
	var all=func(tongue):
		var out={}
		for part in Tale.TONGUES[tongue]:out.merge(part.WORDS)
		return out
	var first=all.call(Tale.FIRST)
	for k in asked:if not first.has(k):bad.append("%s (%s)"%[k,asked[k]])
	t.test(asked.size()>30 and bad.is_empty(),"every word of the story that is asked for is there: %d %s"%[asked.size(),bad])
	t.test(old.is_empty(),"nobody and nothing of the old names is left: %s"%[old.slice(0,5)])
	var gaps=func(v):return [str(v).count("%s"),str(v).count("{")]
	for tongue in Tale.TONGUES:
		var own=all.call(tongue)
		for k in own:if not first.has(k) or gaps.call(first[k])!=gaps.call(own[k]):bad.append(tongue+" "+k)
	t.test(bad.is_empty(),"other tongues have the same gaps: %s"%[bad])
	t.test(Tale.letters()==19 and Tale.leaf(-1)[0]=="Çantadaki not" and Tale.leaf(3)[0]==Tale.get_("letters")[3][0],"pages by their number")

static func foreign(text:String)->bool:
	for c in text:if not (c>="A" and c<="Z" or c>="a" and c<="z" or c in " .&'"):return false
	return text!=""

func names():
	var bad=[]
	var many=0
	for list in [Folk.MEN,Folk.WOMEN,L.PREFIX,L.SUFFIX,L.CITY,L.Landmark.Safe.NAMES,Kerbside.NAMES,Outpost.CARRIERS.map(func(c):return c[1]),L.BIOME_NAMES.values()]:
		var seen={}
		for n in list:
			many+=1
			if not foreign(n) or seen.has(n):bad.append(n)
			seen[n]=true
	t.test(many>=130 and bad.is_empty(),"%d names, none twice in its list, none with a Turkish letter: %s"%[many,bad])
	t.test(L.PREFIX.size()==24 and L.SUFFIX.size()==16 and L.Landmark.Safe.NAMES.size()==20 and Kerbside.NAMES.size()==30 and Folk.MEN.size()==16 and Folk.WOMEN.size()==14,"as many as before: no world moves by it")
	# What is written on signs has a letter for all of it.
	for n in L.PREFIX+L.SUFFIX+L.CITY+L.Landmark.Safe.NAMES+Kerbside.NAMES+["UNITED","NORTH STAR","ROVERS","OLD INN","MOONLIGHT","NORTHWIND","MERMAID"]:
		for c in n.to_upper():if not Sign.FONT.has(c):bad.append(n)
	t.test(bad.is_empty(),"the signs have every letter: %s"%[bad])
	var towns={}
	for i in range(-9,10):
		for j in range(-9,10):
			var n=L.node(i,j)
			if n.is_empty() or n.size<1:continue
			towns[n.name]=true
			if not foreign(n.name) or not foreign(L.region(n.p).get_slice(" ",0)) or n.name.to_upper()!=L.region(n.p) and L.Landmark.at(n.p).is_empty():bad.append([n.name,L.region(n.p)])
	t.test(towns.size()>60 and bad.is_empty(),"%d towns about, each by its name on the screen: %s"%[towns.size(),bad.slice(0,4)])
	bad=[]
	for k in L.Landmark.Safe.NAMES:if L.Landmark.called({"kind":"haven","name":k}).to_upper()!=k:bad.append(k)
	t.test(bad.is_empty() and L.Landmark.called({"kind":"haven","name":"NEW HOPE"})=="New Hope","walled places on the map: %s"%[bad])

# A save of Build 23 with the old names in it.
func old_save():
	s.create()
	var town=L.nearest_node(s.here())
	var c=L.Landmark.Safe.cell_of(s.here())
	var site=[]
	for x in range(-4,5):
		for y in range(-4,5):for q in L.Landmark.Safe.of(c+Vector2i(x,y)):if q.kind=="haven" and site.is_empty():site=[q,c+Vector2i(x,y)]
	s.bag.append({"id":"letter","n":1,"about":-1,"name":"Eski not"})
	s.bag.append({"id":"letter","n":1,"about":8,"name":"Eski mektup"})
	var data=s.pack()
	data.story={"step":Story.VOICE,"letters":[8],"town":"Eskiköy","spot":town.p,"relay":town.p+Vector2(900,0),"shore":town.p+Vector2(0,1500)}
	data.folk.known=[["town",town.p,"Eskiköy"],["danger",town.p+Vector2(300,0),"Haydut"],["haven",site[0].p,"Umutkent"]]
	data.map.found={Vector2i(site[0].p.round()):"Umutkent",Vector2i(5,5):"Liman"}
	s.unpack(data)
	t.test(s.story.state.town==town.name and s.story.state.step==Story.VOICE and town.name in s.goal(),"the way goes on, to the town by its new name: "+s.goal())
	var called=L.Landmark.called(site[0])
	t.test(s.folk.known.map(func(q):return q[2])==[town.name,"Haydut",called],"what he was told of: %s"%[s.folk.known.map(func(q):return q[2])])
	t.test(s.atlas.found.values()==[called,"Liman"],"what stands on his map: %s"%[s.atlas.found.values()])
	t.test(s.bag.slice(-2).map(func(i):return Items.label(i))==[Tale.leaf(-1)[0],Tale.leaf(8)[0]],"and the pages in his bag")
	s.story.read_letter(s.bag[-2])
	var said=" ".join(g.hud.life_screen.pages.map(func(l):return l.text))
	t.test(s.story.state.step==Story.NOTE and "Tobias Reed" in said,"which still lead on")
