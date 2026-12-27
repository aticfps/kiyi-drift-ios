extends RefCounted
# Zemin göstergesi: üç seçenek (önizleme). A önündeki yol, B dört lastik, C harita ve tabela.
const TINT:={"":Color("4b4a52"),"ISLAK":Color("5b86a8"),"SU":Color("3f7fd6"),"BUZ":Color("bff0ff"),"KAR":Color("efe9dc"),"EZİK KAR":Color("a9b7c4"),"YAĞ":Color("a566d8"),"ÇAMUR":Color("8f5a30"),"KUM":Color("dcb263")}
const BAD:=["SU","BUZ","YAĞ","ÇAMUR","KUM"]
var d
var game
var marks:=[]
var marks_at:=-9.
func _init(dial):d=dial
func at(along:float,o:float,speed:=22.)->Array:
	var t=game.circuit.track
	var h=t.half_at(along)
	return game.skin.feel(PackedFloat32Array([0.,3.,0.,t.norm(along),0.,0.,0.,o*h,0.,absf(o*h),h,99.]),speed,game.me.sim.rain,game.me.sim.winter,t.data.kind==3,game.me.sim.loose)
func ahead(me)->Array:
	var road=d.game.L.road_at(me.sim.p)
	var o=clampf(road[7]/road[10],-1.,1.)
	var out=[]
	for i in 14:out.append(at(me.along+6.+i*6.,lerpf(o,clampf(game.circuit.track.bend_at(me.along+6.+i*6.)*9.,-.4,.4),i/13.))[4])
	return out
func draw(which:String,me):
	game=d.game
	if game.skin==null:return
	match which:
		"A":strip(me)
		"B":tyres(me)
		"C":
			map()
			sign_(me)
		"L":prepare()
func first(row:Array)->Array:
	for i in row.size():
		if row[i] in BAD:return [row[i],6+i*6]
	return ["",0]
func strip(me):
	d.begin("dial")
	d.card(-90.,0.,86.,54.)
	var row=ahead(me)
	for i in 12:d.block(-83.+i*6.,8.,5.,10.,TINT[row[i]])
	var f=first(row)
	if f[0]!="":
		d.text(-83.,22.,f[0],20,TINT[f[0]].lightened(.25))
		d.text(-83.,37.,"%d m"%f[1],16,d.BONE)
	else:
		var here=at(me.along,0.)[4]
		d.text(-83.,26.,here if here!="" else "KURU",18,d.FADE.lightened(.2))
	d.done()
func tyres(me):
	d.begin("dial")
	d.card(-74.,0.,70.,54.)
	var s=me.sim
	var f=Vector2.UP.rotated(s.yaw)
	var r=Vector2.RIGHT.rotated(s.yaw)
	d.block(-48.,8.,18.,38.,d.EDGE)
	d.block(-45.,17.,12.,8.,d.OFF)
	d.block(-45.,33.,12.,6.,d.OFF)
	var worst=["",9.]
	for i in 4:
		var side=-1. if i%2==0 else 1.
		var front=i<2
		var p=s.p+r*side*s.track+(f*s.fore if front else -f*s.aft)
		var a=game.skin.feel(d.game.L.road_at(p),s.v.length(),s.rain,s.winter,game.circuit.track.data.kind==3,s.loose)
		if a[0]<worst[1]:worst=[a[4],a[0]]
		var c=d.MINT if a[0]>.86 else (d.AMBER if a[0]>.62 else d.RED)
		var x=-60. if i%2==0 else -28.
		d.block(x,9. if front else 32.,10.,14.,c)
	if worst[0]!="":
		d.card(-74.,-20.,70.,18.)
		d.text(-39.,-18.,worst[0],15,TINT[worst[0]].lightened(.2),1)
	d.done()
func map():
	var t=game.circuit.track
	d.begin("map")
	var n=int(t.length/7.)
	for i in n:
		var al=t.first+i*t.length/n
		var worst=""
		for o in [-.4,0.,.4]:
			var w=at(al,o)[4]
			if w in BAD:worst=w
		if worst=="":continue
		var p=((t.place(al)*d.fold[0]+d.fold[1])*.5).round()*2.
		d.block(p.x-2.,p.y-2.,4.,4.,TINT[worst])
	d.done()
	var me=game.me
	d.begin("map")
	var q=((me.sim.p*d.fold[0]+d.fold[1])*.5).round()*2.
	d.block(q.x-5.,q.y-5.,10.,10.,d.INK)
	d.block(q.x-4.,q.y-4.,8.,8.,d.AMBER)
	d.done()
func sign_(me):
	var f=first(ahead(me))
	if f[0]=="" or f[1]>66:return
	var x=d.hud.size.x*.5
	d.card(x-62.,88.,124.,34.,Color(d.AMBER,.95),Color("fff0c8"))
	# Üçgen tabela.
	for i in 9:d.block(x-46.-i*1.2,93.+i*2.6,2.4*i+2.,2.7,d.INK)
	d.block(x-46.,100.,2.,8.,d.AMBER)
	d.block(x-46.,111.,2.,2.,d.AMBER)
	d.text(x-28.,93.,f[0],24,d.INK)
	d.text(x+54.,97.,"%d m"%f[1],18,d.INK,2)
# Yarıştan önce lastik seçimi.
func prepare():
	var z=d.hud.size
	d.hud.pen.draw_rect(Rect2(Vector2.ZERO,z),Color(.05,.055,.08,.5))
	var w=600.
	var x=z.x*.5-w*.5
	var y=44.
	d.card(x,y,w,300.)
	d.text(x+18.,y+10.,"HAVA VE LASTİK",30,d.BONE)
	d.text(x+w-18.,y+16.,"%s · %d°"%[game.sky.name(),game.sky.degrees()],20,d.AMBER,2)
	d.text(x+18.,y+48.,"PİSTİN ÖNÜMÜZDEKİ 3 DAKİKASI",16,d.FADE)
	var row=[["ŞİMDİ","","Bulutlu"],["1. TUR","ISLAK","Yağmur başlar"],["2. TUR","SU","Yağmur"],["3. TUR","SU","Sağanak"]]
	for i in 4:
		var cx=x+18.+i*142.
		d.block(cx,y+68.,138.,8.,TINT[row[i][1]])
		d.text(cx,y+80.,row[i][0],16,d.FADE)
		d.text(cx,y+97.,row[i][2],18,d.BONE)
	var tyres=[["FABRİKA","SENİN",3,3,2,1],["YARI KAYGAN","$1.900",5,1,1,1],["YAĞMUR","SENİN",2,5,2,1],["KAR","$1.300",1,2,5,2],["ARAZİ","$1.500",2,2,3,5]]
	for i in 5:
		var cx=x+18.+i*114.
		var on=i==2
		d.card(cx,y+128.,108.,120.,d.PLATE if not on else Color(d.AMBER,.22),d.AMBER if on else d.EDGE)
		d.text(cx+54.,y+134.,tyres[i][0],18,d.AMBER if on else d.BONE,1)
		var k=0
		for g in [["Kuru",d.AMBER],["Islak",TINT.SU],["Kar",TINT.KAR],["Toprak",TINT["ÇAMUR"].lightened(.2)]]:
			d.text(cx+8.,y+155.+k*17.,g[0],16,d.FADE)
			d.cells(cx+52.,y+160.+k*17.,5,tyres[i][2+k]/5.,7.,8.,d.plain(g[1]))
			k+=1
		d.text(cx+54.,y+226.,tyres[i][1],16,d.MINT if tyres[i][1]=="SENİN" else d.FADE,1)
	d.card(x+18.+228.,y+252.,108.,18.,Color(d.MINT,.9),d.MINT)
	d.text(x+18.+282.,y+253.,"ÖNERİLEN",16,d.INK,1)
	d.card(x+w-148.,y+260.,130.,32.,Color(d.AMBER,.95),Color("fff0c8"))
	d.text(x+w-83.,y+263.,"BAŞLA",24,d.INK,1)
