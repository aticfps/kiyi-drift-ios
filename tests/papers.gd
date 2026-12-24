extends RefCounted
# What people left in writing, and how a town tells its end (PART=papers): one story for every
# town, a board at the way in, papers that fit the place, the secret ones in their order.
const L=preload("res://world/land.gd")
const Tale=preload("res://life/tale.gd")
const Papers=preload("res://life/papers.gd")
const Chronicle=preload("res://world/chronicle.gd")
const Identity=preload("res://world/identity.gd")
const Entrance=preload("res://world/entrance.gd")
const Roads=preload("res://world/roads.gd")
const Sign=preload("res://world/sign.gd")
const Items=preload("res://life/items.gd")
const Loot=preload("res://life/loot.gd")
var t
var g
var h
var s
var towns:=[]

func _init(to):t=to

func run(tree:SceneTree):
	for i in range(-9,10):
		for j in range(-9,10):
			var n=L.node(i,j)
			if not n.is_empty() and n.size>0:towns.append(n)
	texts()
	fates()
	boards()
	tree.root.size=Vector2i(896,414)
	g=load("res://coast.tscn").instantiate()
	tree.root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	await tree.process_frame
	h=g.hud
	s=g.life
	s.file=""
	g.opening.end()
	g.on_action("life_new")
	s.saga.settle()
	secrets()
	of_town()
	of_places()
	board_read()
	shelves()
	saves()
	g.queue_free()
	await tree.process_frame

func texts():
	var bad=[]
	var many=0
	var names={"town":"Aa","next":"Bb","a":"Cc","b":"Dd","l1":"Ee","l2":"Ff","l3":"Gg","e":"Hh","north":"Kuzey","n":3,"east":"Batı","m":2}
	var look=func(about):
		var leaf=Tale.leaf(about,names)
		if leaf[0].length()<3 or leaf[0].length()>30 or leaf[1].length()<40 or leaf[1].length()>330 or "{" in leaf[1]:bad.append(about)
	for tale in Tale.get_("notice"):
		for step in 3:for way in 2:
			many+=1
			look.call("town.%s.%d.%d"%[tale,step,way])
	for way in 2:look.call("town.left.%d"%way)
	for w in Papers.PLACES:
		for n in Tale.get_("place."+w).size():
			many+=1
			look.call("place.%s.%d"%[w,n])
	for d in Papers.DOCS:
		many+=1
		look.call("doc."+d[0])
		for w in d[1]:if not Papers.PLACES.has(w):bad.append(d[0]+" "+w)
	t.test(many>90 and bad.is_empty(),"%d papers can be read: %s"%[many,bad])
	for tale in Tale.get_("notice"):
		for c in Tale.get_("notice")[tale][0]:if not Sign.FONT.has(Sign.MARKS[c][0] if Sign.MARKS.has(c) else c):bad.append(tale)
		if not Entrance.PAINT.has(tale) or not Entrance.new(null_chunk(),Vector2.ZERO,0.).has_method("of_"+tale):bad.append(tale)
	t.test(bad.is_empty(),"and every board painted: %s"%[bad])
	for w in Papers.PLACES:for k in Papers.PLACES[w]:if not Loot.PLACE.has(k) and not k in ["hospital","university","court","post","museum","radio"]:bad.append(k)
	t.test(bad.is_empty(),"the places they lie in exist: %s"%[bad])

# Just enough of a piece of land to ask a scene what it can do.
func null_chunk():
	var c=load("res://world/chunk.gd").new()
	c.build(Vector2i(0,0))
	return c

func fates():
	var tales={}
	var left=0
	var bad=[]
	for n in towns:
		var c=Chronicle.of(n)
		tales[c.tale]=tales.get(c.tale,0)+1
		if c.left:
			left+=1
			if n.size>2:bad.append(n.name)
		if not c.tale in Chronicle.TALES[Identity.of(n).fate] or c.a==c.b or Chronicle.of(n)!=c:bad.append(n.name)
		if Chronicle.next(n)==n.name:bad.append(n.name+" alone")
	t.test(tales.size()==8 and bad.is_empty(),"eight ways for a town to end: %s %s"%[tales,bad])
	t.test(left>towns.size()*.1 and left<towns.size()*.4,"some were never to be fetched: %d of %d"%[left,towns.size()])

func boards():
	var have=0
	var could=0
	var bad=[]
	for n in towns:
		if n.size>3:continue
		could+=1
		var o=Chronicle.board(n)
		if o.is_empty():continue
		have+=1
		if o.p.distance_to(n.p)<n.radius+30. or absf(L.road_at(o.p)[0])<4.2:bad.append(n.name)
		for q in L.segments_near(o.p):
			if q[8]!=0. or not L.plain(int(q[11])):continue
			for site in Roads.sites(q):if site[1].distance_to(o.p)<3.2:bad.append(n.name+" "+site[0])
	t.test(have>could*.8,"%d of %d towns have a board at the way in"%[have,could])
	t.test(bad.is_empty(),"beside the road, clear of signs and stops: %s"%[bad])

func secrets():
	t.test(s.saga.docs.is_empty() and s.papers.next_secret(["hospital"])=="memo" and s.papers.next_secret(["fair"])=="","the first of the secret papers lies in a hospital")
	s.saga.eden=s.saga.Eden.find(s.here())
	var order=[]
	var tries=0
	var most=0
	var kinds=Papers.PLACES.keys()
	for k in 900:
		var w=kinds[k%kinds.size()]
		var got=s.papers.at([Papers.PLACES[w][0]],Vector2(k*300.,7000.),Vector2i(k,1))
		tries+=1
		if got.is_empty() or not got.about.begins_with("doc."):continue
		most=maxi(most,tries)
		tries=0
		# A control tower counts for an airport and for a mast.
		if not Papers.where([Papers.PLACES[w][0]]).any(func(q):return q in Papers.DOCS[order.size()][1]):t.test(false,"%s in %s"%[got.about,w])
		s.story.read_letter(got)
		order.append(got.about.trim_prefix("doc."))
		if order.size()==Papers.DOCS.size():break
	t.test(order==Papers.DOCS.map(func(d):return d[0]) and s.saga.docs==order,"all of them come, one after the other, whatever he searches: %s"%[order])
	t.test(most<140,"never more than %d places of any kind in vain"%most)
	var said=" ".join(h.life_screen.pages.map(func(l):return l.text))
	var e=s.saga.Eden.town(s.saga.eden.p)
	t.test(e[0] in said and "%d km"%absi(e[1]) in said,"the last one names the place: %s"%said)
	h.life_screen.close()
	# One he left lying unread is not lost to him.
	s.saga.docs=[]
	var paper=Papers.paper("doc.memo")
	s.bag.append(paper)
	t.test(s.papers.next_secret(["hospital"])=="","while he carries it unread there is no second")
	s.bag.erase(paper)
	t.test(s.papers.next_secret(["hospital"])=="memo","thrown away, it turns up again")
	s.saga.docs=order

func of_town():
	var n=null
	for q in towns:if Chronicle.of(q).left:n=q
	var got=[]
	for k in 300:
		var paper=s.papers.at(["house","bed","desk"],n.p,Vector2i(k,2))
		if paper.is_empty():continue
		s.story.read_letter(paper)
		got.append(paper)
	var tale=Chronicle.of(n).tale
	t.test(got.size()==3 and got[0].about.begins_with("town.%s.0"%tale) and got[1].about.begins_with("town.left") and got[2].about.begins_with("town.%s.2"%tale),"the houses of a town tell its story in three papers: %s"%[got.map(func(p):return p.about)])
	t.test(n.name in Tale.leaf(got[1].about,got[1].with)[1],"by its name: "+Tale.leaf(got[1].about,got[1].with)[1])
	t.test(s.papers.at(["house"],n.p,Vector2i(400,2),true).is_empty() and s.papers.at(["house","kitchen","fridge"],n.p,Vector2i(401,2)).is_empty(),"none where people live, none in a fridge")
	h.life_screen.close()

func of_places():
	s.saga.dry={"any":50}
	var got=s.papers.at(["airport"],Vector2(500,90000),Vector2i(1,3))
	t.test(got.about.begins_with("place.airport"),"an airport has its own")
	t.test(s.papers.at(["airport"],Vector2(500,90000),Vector2i(1,3)).is_empty(),"one from each building")
	t.test(Items.label(got)==Tale.leaf(got.about,got.with)[0],"called by its title: "+Items.label(got))
	# A real one, searched the usual way.
	s.saga.dry={"any":50}
	s.saga.given={}
	var spot=Vector2(700,90000)
	s.open_place(["car",spot,2.])
	t.test(s.searched[s.key_of(["car",spot,2.])].things.any(func(i):return i.id=="letter" and i.about is String and i.about.begins_with("place.road")),"in a car on the road, among the other things")
	h.life_screen.close()

func board_read():
	for n in towns:
		var o=Chronicle.board(n)
		if o.is_empty():continue
		var offers=s.papers.offers(o.p+Vector2(1.5,1.5))
		t.test(offers.size()==1 and s.papers.offers(o.p+Vector2(9,0)).is_empty(),"the board can be read from close by")
		s.start("notice",offers[0].arg)
		var said=" ".join(h.life_screen.pages.map(func(l):return l.text))
		t.test(h.life_screen.open=="page" and said.length()>50 and not "{" in said,"it says: "+said)
		h.life_screen.close()
		return

func shelves():
	var r=h.records
	g.on_action("pause")
	h.mode="records"
	r.open()
	t.test(r.shelf=="papers" and r.all_().size()==s.saga.read.size(),"the page of records has a shelf for papers: %d"%r.all_().size())
	t.touch(h,3,r.tab(0).get_center(),true)
	t.touch(h,3,r.tab(0).get_center(),false)
	t.test(r.shelf=="air","and one for broadcasts")
	t.touch(h,3,r.tab(1).get_center(),true)
	t.touch(h,3,r.tab(1).get_center(),false)
	t.test(r.shelf=="papers" and r.wrapped.size()>1,"a finger turns from one to the other")
	t.test(not r.tab(0).intersects(r.tab(1)) and r.tab(1).end.x<896.-40.,"next to each other, on the screen")
	g.on_action("pause")
	g.on_action("play")

func saves():
	var was=[s.saga.read.duplicate(true),s.saga.docs.duplicate(),s.saga.given.duplicate(),s.saga.dry.duplicate()]
	s.unpack(bytes_to_var(var_to_bytes(s.pack())))
	t.test([s.saga.read,s.saga.docs,s.saga.given,s.saga.dry]==was,"all he read is saved")
	s.saga.forget()
	t.test(s.saga.read.is_empty() and s.papers.next_secret(["hospital"])=="memo","somebody new knows nothing of it")
