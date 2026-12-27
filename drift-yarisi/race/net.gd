extends Node
# Aynı Wi-Fi'da birlikte oynamak: bir telefon oda kurar, en çok üçü katılır. Her telefon kendi
# arabasını hesaplar ve durumunu yollar; havayı, bot rakipleri ve odanın seçimini kuran yönetir.
# Oda, ağdaki adresler tek tek yoklanarak bulunur: iOS toplu yayın için ayrı izin ister, buna istemez.
# Ağdan gelen her şey yabancıdır: türü, boyu ve aralığı denetlenmeden kullanılmaz.
const Shop=preload("res://race/shop.gd")
const Tracks=preload("res://race/tracks.gd")
const Skies=preload("res://race/sky.gd")
const SEATS:=4
const VERSION:=3
const ASK:=0x41504558
const REPLY:=0x41504559
const MODES:=["race","drift","free"]
# Saniyede kaç durum gider.
const RATE:=30.
# Bir paketteki araba başına bayt.
const ROW:=52
# Yolun aşınması kaç saniyede bir dilim gider (race/skin.gd slice): bütün pist birkaç saniyede.
const WORN_EVERY:=.12
var port:=47811
# Denemede: yalnız bu adresler yoklanır.
var only:=PackedStringArray()
var game
# "": ağda değil, "host": odayı kuran, "guest": katılan, "seek": oda arıyor, "knock": katılmak üzere.
var role:=""
var my_id:=0
# Odadakiler: {"id","name","car","paint","ready","away"}. away: hâlâ yarışta.
var people:=[]
var bots:=true
# Odanın havası. Konuğun kendi pisti ve kipi store.lent içinde bekler.
var recipe:={}
# Kuranın son seçimi; konuk menüdeyken uygulanır.
var room:={}
var stale:=false
var look_in:=0.
var said=null
# Bulunan odalar: adres -> {"name","track","mode","n","busy","seen"}.
var rooms:={}
# Kaç saniyedir hiç oda görünmüyor.
var quiet:=0.
var racing:=false
# Yarışta olan insanların kimlikleri ve herkesin dizilişi.
var runners:=[]
var line:=[]
var loaded:={}
var waited:=0.
# Başlama anı, ortak saatle; -1: daha belli değil.
var go_at:=-1.
# Fade boşalınca yapılacak iş.
var wanted:=Callable()
var link:ENetConnection=null
var ears:PacketPeerUDP=null
var seats:={}
var host_peer:ENetPacketPeer=null
var offset:=0.
var trips:=[]
var ping_in:=0.
var send_in:=0.
var sky_in:=0.
var worn_in:=0.
var worn_at:=0
var ask_in:=0.
var to_ask:=PackedStringArray()
var patience:=0.

# Pistleri ve arabaları aynı olmayan sürümler birlikte oynayamaz. Sürüş değişince VERSION artar.
static var made:=""
static func version()->String:
	if made=="":made="%d:%d:%d"%[VERSION,str(Tracks.LIST).hash(),str(Shop.CARS).hash()]
	return made
func on()->bool:return role=="host" or role=="guest"
# Ortak saat, saniye: odayı kuranın saati.
func now()->float:return Time.get_ticks_usec()/1e6+offset

static func clean(t)->String:
	if typeof(t)!=TYPE_STRING:return "Oyuncu"
	var out=""
	for c in (t as String).left(40):
		var u=c.unicode_at(0)
		if u>=32 and u<127 or u>=0xa1 and u<0x250:out+=c
	out=out.strip_edges().left(12)
	return out if out!="" else "Oyuncu"

func my_name()->String:
	if game.store.d.name=="":game.store.d.name="Oyuncu %d"%randi_range(10,99)
	return clean(game.store.d.name)
func my_card()->Dictionary:return {"name":my_name(),"car":game.store.full(game.store.d.car),"paint":game.store.paint(game.store.d.car)}
func mine():
	for p in people:
		if p.id==my_id:return p
	return null
func person(id:int):
	for p in people:
		if p.id==id:return p
	return null
func all_ready()->bool:return people.all(func(p):return (p.ready or p.id==0) and not p.away)

# --- Oda bulmak ---------------------------------------------------------------------------
static func private_ip(ip:String)->bool:
	var b=ip.split(".")
	if b.size()!=4:return false
	return b[0]=="10" or b[0]=="192" and b[1]=="168" or b[0]=="172" and int(b[1])>=16 and int(b[1])<32

func addresses()->PackedStringArray:
	if not only.is_empty():return only.duplicate()
	var out=PackedStringArray()
	for face in IP.get_local_interfaces():
		var n=str(face.get("name",""))
		# Hücresel, VPN ve cihazlar arası bağlantılar ev ağı değildir.
		if n.begins_with("pdp") or n.begins_with("utun") or n.begins_with("ipsec") or n.begins_with("awdl") or n.begins_with("llw") or n.begins_with("lo"):continue
		for ip in face.get("addresses",[]):
			if not private_ip(ip):continue
			var head=ip.left(ip.rfind(".")+1)
			for k in range(1,255):
				var one=head+str(k)
				if one!=ip and not one in out:out.append(one)
	return out
func has_network()->bool:return not addresses().is_empty()

func seek():
	leave()
	role="seek"
	rooms={}
	quiet=0.
	ears=PacketPeerUDP.new()
	if ears.bind(0)!=OK:
		ears=null
		return
	ask_in=0.
	to_ask=PackedStringArray()

func question()->PackedByteArray:
	var b=PackedByteArray()
	b.resize(4)
	b.encode_u32(0,ASK)
	return b

func search(dt:float):
	if ears==null:return
	quiet=quiet+dt if rooms.is_empty() else 0.
	ask_in-=dt
	if ask_in<=0. and to_ask.is_empty():
		ask_in=2.5
		to_ask=addresses()
	# Hepsi bir karede yollanırsa telefonun ağı bir kısmını atar.
	for i in mini(24,to_ask.size()):
		var ip=to_ask[to_ask.size()-1]
		to_ask.remove_at(to_ask.size()-1)
		if ears.set_dest_address(ip,port+1)==OK:ears.put_packet(question())
	for i in 32:
		if ears.get_available_packet_count()<=0:break
		var b=ears.get_packet()
		var ip=ears.get_packet_ip()
		if b.size()<8 or b.size()>400 or b.decode_u32(0)!=REPLY:continue
		var d=bytes_to_var(b.slice(4))
		if typeof(d)!=TYPE_DICTIONARY:continue
		rooms[ip]={"name":clean(d.get("name")),"track":whole(d.get("track"),0,Tracks.LIST.size()-1),"mode":pick(d.get("mode"),MODES),"n":whole(d.get("n"),1,SEATS),"busy":yes(d.get("busy")),"same":same(d.get("v")),"seen":Time.get_ticks_msec()}
	for ip in rooms.keys():
		if Time.get_ticks_msec()-rooms[ip].seen>9000:rooms.erase(ip)

# Kuran, soranlara cevap verir.
func answer():
	if ears==null:return
	for i in 16:
		if ears.get_available_packet_count()<=0:break
		var b=ears.get_packet()
		if b.size()!=4 or b.decode_u32(0)!=ASK:continue
		var head=PackedByteArray()
		head.resize(4)
		head.encode_u32(0,REPLY)
		head.append_array(var_to_bytes({"v":version(),"name":my_name(),"track":game.store.d.track,"mode":game.store.d.mode,"n":people.size(),"busy":racing}))
		if ears.set_dest_address(ears.get_packet_ip(),ears.get_packet_port())==OK:ears.put_packet(head)

# --- Kurmak, katılmak, ayrılmak -----------------------------------------------------------
func open_room()->bool:
	leave()
	link=ENetConnection.new()
	if link.create_host_bound("*",port,8,4)!=OK:
		link=null
		return false
	ears=PacketPeerUDP.new()
	if ears.bind(port+1)!=OK:
		ears=null
		link.destroy()
		link=null
		return false
	role="host"
	my_id=0
	offset=0.
	var me=my_card()
	me.merge({"id":0,"ready":true,"away":false})
	people=[me]
	recipe=game.sky.recipe
	said=null
	# iPhone yerel ağ iznini ilk gönderimde sorar: oda beklerken değil, kurulurken sorsun.
	for ip in addresses().slice(0,2):
		if ears.set_dest_address(ip,port+1)==OK:ears.put_packet(question())
	return true

func join(ip:String)->bool:
	if role=="seek" and ears!=null:ears.close()
	ears=null
	link=ENetConnection.new()
	if link.create_host(1,4)!=OK:
		link=null
		role=""
		return false
	host_peer=link.connect_to_host(ip,port,4)
	if host_peer==null:
		link.destroy()
		link=null
		role=""
		return false
	role="knock"
	patience=6.
	trips=[]
	return true

# Bağlantıyı kapatır; konuğun kendi pisti, kipi ve havası geri gelir.
func leave():
	if link!=null:
		for p in link.get_peers():
			if p.get_state()==ENetPacketPeer.STATE_CONNECTED:p.peer_disconnect_now()
		link.flush()
		link.destroy()
	link=null
	host_peer=null
	if ears!=null:ears.close()
	ears=null
	role=""
	people=[]
	seats={}
	racing=false
	runners=[]
	line=[]
	go_at=-1.
	offset=0.
	recipe={}
	wanted=Callable()
	room={}
	stale=false
	game.leaf=false
	game.store.give_back()

# Oda kapandı ya da bağlantı koptu.
func dropped(why:String):
	leave()
	game.hud.say(why)
	home()

# Oda listesine döner; konuğun kendi pisti geri yüklenir.
func home():
	wanted=func():
		game.page="net"
		game.load_track()
		game.to_menu()
		seek()

# --- Mesajlar -----------------------------------------------------------------------------
static func whole(v,lo:int,hi:int)->int:
	if typeof(v)!=TYPE_INT and typeof(v)!=TYPE_FLOAT or is_nan(float(v)):return lo
	return clampi(int(clampf(float(v),-1e9,1e9)),lo,hi)
static func real(v,lo:float,hi:float)->float:
	if typeof(v)!=TYPE_INT and typeof(v)!=TYPE_FLOAT or not is_finite(float(v)):return lo
	return clampf(float(v),lo,hi)
static func yes(v)->bool:return typeof(v)==TYPE_BOOL and v
static func same(v)->bool:return typeof(v)==TYPE_STRING and v==version()
static func pick(v,list:Array)->String:return v if typeof(v)==TYPE_STRING and v in list else list[0]

func tell(peer:ENetPacketPeer,kind:String,d=null):
	if peer!=null and peer.get_state()==ENetPacketPeer.STATE_CONNECTED:peer.send(0,var_to_bytes([kind,d]),ENetPacketPeer.FLAG_RELIABLE)
func tell_all(kind:String,d=null,but:=-1):
	for p in seats:
		if seats[p]!=but:tell(p,kind,d)

# Odadakilerin ve seçimin son hali; kuran değiştirdikçe yollar.
func share():
	if role!="host":return
	# Garajın kendi havası vardır; odanınki değişmez.
	if game.mode in ["menu","settings"]:recipe=game.sky.recipe
	tell_all("room",{"people":people,"track":game.store.d.track,"mode":game.store.d.mode,"bots":bots,"sky":game.store.d.sky,"recipe":recipe})

# Arabam, rengim, adım; kurandaysa pist, kip ve hava değiştiyse söyler.
func look():
	var now_=my_card()
	if role=="host":
		mine().merge(now_,true)
		now_=[now_,game.store.d.track,game.store.d.mode,bots,game.store.d.sky.duplicate(),game.sky.recipe if game.mode in ["menu","settings"] else recipe]
	if said!=null and said==now_:return
	said=now_
	if role=="host":share()
	else:tell(host_peer,"me",now_)

# Konuk, kuranın seçimini üstüne alır.
func take_room():
	stale=false
	if room.is_empty():return
	game.store.d.mode=room.mode
	game.store.d.sky=room.sky
	game.store.d.track=room.track
	recipe=room.recipe
func follow():
	if not stale or racing or game.mode!="menu" or game.next.is_valid() or wanted.is_valid():return
	if room.track!=game.store.d.track:
		wanted=func():
			if role!="guest":return
			take_room()
			game.load_track()
			game.to_menu()
	else:
		var had=recipe
		take_room()
		if had!=recipe:game.roll_sky()

func set_ready(yes:bool):
	var me=mine()
	if me==null:return
	me.ready=yes
	tell(host_peer,"ready",yes)

func card(d)->Dictionary:
	if typeof(d)!=TYPE_DICTIONARY:d={}
	# Kurulum kodu da denetlenir: sınırı aşan parça ve uygunsuz plaka düşer.
	var car=Shop.Kit.clean(d.get("car"))
	return {"name":clean(d.get("name")),"car":car if car!="" and Shop.has(car) else "coupe","paint":game.store.colour_of(d.get("paint"))}

# Havanın tarifi: yarış/hava düzeninin beklediği aralıklarda.
func weather(d)->Dictionary:
	if typeof(d)!=TYPE_DICTIONARY:return {}
	var ids=Skies.SKIES.map(func(s):return s.id)
	return {"seed":whole(d.get("seed"),0,0x7fffffff),"sky":pick(d.get("sky"),ids),"season":whole(d.get("season"),0,3),"time":real(d.get("time"),0.,10000.),"air":real(d.get("air"),-40.,50.),"snow":real(d.get("snow"),0.,60.),"class":pick(d.get("class"),["dry","wet","ice","snow"]),"turn":pick(d.get("turn"),[""]+ids),"at":real(d.get("at"),0.,600.)}

func hear_host(kind:String,d,peer:ENetPacketPeer):
	var id=seats.get(peer,-1)
	if kind=="hello":
		if id>=0:return
		var why=""
		if typeof(d)!=TYPE_DICTIONARY or not same(d.get("v")):why="Sürümler farklı: ikiniz de güncelleyin"
		elif racing:why="Yarış sürüyor, bitince katıl"
		elif people.size()>=SEATS:why="Oda dolu"
		if why!="":
			tell(peer,"no",why)
			peer.peer_disconnect_later()
			return
		for k in range(1,SEATS):
			if person(k)==null:
				id=k
				break
		seats[peer]=id
		var c=card(d)
		c.merge({"id":id,"ready":false,"away":false})
		people.append(c)
		tell(peer,"in",id)
		share()
		game.hud.say(c.name+" katıldı")
		return
	if id<0:return
	var p=person(id)
	match kind:
		"me":
			p.merge(card(d),true)
			share()
		"ready":
			p.ready=yes(d)
			share()
		"loaded":loaded[id]=true
		"done":finished(id,d)
		"out":out_of_race(id)

func hear_guest(kind:String,d):
	match kind:
		"no":
			dropped(str(d).left(60))
		"in":
			my_id=whole(d,1,SEATS-1)
			role="guest"
			said=null
			game.store.lend()
			game.tones.coin()
			game.turn_to("room")
		"room":
			if role!="guest" or typeof(d)!=TYPE_DICTIONARY or typeof(d.get("people"))!=TYPE_ARRAY:return
			people=[]
			for q in d.people.slice(0,SEATS):
				if typeof(q)!=TYPE_DICTIONARY:continue
				var c=card(q)
				c.merge({"id":whole(q.get("id"),0,SEATS-1),"ready":yes(q.get("ready")),"away":yes(q.get("away"))})
				if person(c.id)==null:people.append(c)
			bots=yes(d.get("bots"))
			var sky=d.get("sky")
			if typeof(sky)!=TYPE_DICTIONARY:return
			room={"mode":pick(d.get("mode"),MODES),"track":whole(d.get("track"),0,Tracks.LIST.size()-1),"recipe":weather(d.get("recipe")),
				"sky":{"how":pick(sky.get("how"),["track","random","manual"]),"sky":pick(sky.get("sky"),Skies.SKIES.map(func(s):return s.id)),"hour":whole(sky.get("hour"),0,4),"season":whole(sky.get("season"),0,3)}}
			stale=true
		"grid":
			if role=="guest" and typeof(d)==TYPE_DICTIONARY and typeof(d.get("line"))==TYPE_ARRAY:lined_up(d)
		"go":
			if racing:
				go_at=real(d,0.,1e9)
				strict(true)
		"done":
			if typeof(d)==TYPE_ARRAY and d.size()==2:finished(whole(d[0],0,99),d[1])
		"out":out_of_race(whole(d,0,99))
		"halt":
			if racing:
				# Sonucuna bakanın elinden ekran alınmaz.
				if game.mode=="end":return
				game.hud.say("Odayı kuran bitirdi")
				back_to_room()
		"sky":
			if racing and typeof(d)==TYPE_DICTIONARY:
				if not game.mode in ["drive","end"]:return
				var s=game.sky.state()
				for k in s:
					if typeof(s[k])==TYPE_FLOAT:s[k]=real(d.get(k),0.,20000.)
				game.sky.take(s)

# --- Yarış --------------------------------------------------------------------------------
# Kuran: herkesi dizer. Boş yerlere yarışta bot rakip gelir.
func begin():
	if role!="host" or racing or not all_ready() or game.mode!="menu" or game.next.is_valid():return
	look()
	var row=[]
	for p in people:row.append({"id":p.id,"name":p.name,"car":p.car,"paint":p.paint,"bot":false})
	row.shuffle()
	if bots and game.store.d.mode=="race":
		var cast=game.cast(true)
		var extra=[]
		for i in SEATS-people.size():extra.append({"id":10+i,"name":cast[i][0],"car":cast[i][2],"paint":-1,"colour":cast[i][1],"bot":true})
		# Botlar önde başlar.
		row=extra+row
	var d={"line":row,"recipe":recipe,"track":game.store.d.track,"mode":game.store.d.mode}
	tell_all("grid",d)
	lined_up(d)

func lined_up(d:Dictionary):
	line=[]
	for q in d.line.slice(0,SEATS):
		if typeof(q)!=TYPE_DICTIONARY:continue
		var c=card(q)
		c.id=whole(q.get("id"),0,99)
		c.spot=line.size()
		c.bot=yes(q.get("bot"))
		var col=q.get("colour")
		c.colour=col if typeof(col)==TYPE_COLOR else Shop.colour(c.car,c.paint)
		line.append(c)
	recipe=weather(d.get("recipe"))
	if recipe.is_empty():return
	room={"track":whole(d.get("track"),0,Tracks.LIST.size()-1),"mode":pick(d.get("mode"),MODES),"sky":room.get("sky",game.store.d.sky),"recipe":recipe}
	racing=true
	go_at=-1.
	loaded={}
	waited=0.
	runners=line.filter(func(c):return not c.bot).map(func(c):return c.id)
	for p in people:
		p.away=true
		if p.id!=0:p.ready=false
	if not my_id in runners:
		racing=false
		return
	# Pist yüklenirken telefon cevap veremez; koptu sanılmasın.
	strict(false)
	wanted=func():
		if not racing:return
		take_room()
		game.leaf=false
		game.load_track()
		game.to_grid()
		loaded[my_id]=true
		tell(host_peer,"loaded")

# Biten: süresi ve puanı.
func finished(id:int,d):
	if typeof(d)!=TYPE_DICTIONARY:return
	var clean_={"finish":real(d.get("finish"),0.,36000.),"points":whole(d.get("points"),0,100000000)}
	if role=="host":tell_all("done",[id,clean_],id)
	for r in game.racers:
		if r.id==id and r.far!=null:
			r.done=true
			r.finish=clean_.finish
			r.points=clean_.points
	if racing:game.rank()

func i_finished(r):
	var d={"finish":r.finish,"points":r.points}
	if role=="host":tell_all("done",[r.id,d])
	else:tell(host_peer,"done",d)

# Yarıştan çıktı ya da bağlantısı koptu; odada kalabilir.
func out_of_race(id:int):
	runners.erase(id)
	loaded.erase(id)
	line=line.filter(func(c):return c.id!=id)
	var p=person(id)
	if p!=null:p.away=false
	if role=="host":
		tell_all("out",id)
		share()
	if racing:game.remove_racer(id)

# Bütün insanlar bitirdi mi.
func everyone_done()->bool:
	return game.racers.all(func(r):return r.done or not r.id in runners)

func back_to_room():
	if not racing:return
	if role=="host":tell_all("halt")
	else:tell(host_peer,"out")
	racing=false
	runners=[]
	line=[]
	go_at=-1.
	strict(false)
	var me=mine()
	if me!=null:me.away=false
	share()
	wanted=func():
		if not on():return
		if role=="guest":take_room()
		game.page="room"
		game.load_track()
		game.to_menu()

# Yarışta kopan hemen anlaşılsın, yüklerken ve odada sabırlı olunsun.
func strict(yes:bool):
	if link==null:return
	for p in link.get_peers():p.set_timeout(32,4000 if yes else 20000,7000 if yes else 30000)

func pack_row(b:StreamPeerBuffer,r):
	var s=r.sim
	b.put_u8(r.id)
	b.put_u8(int(r.brake)|int(s.boost>.3)<<1|int(s.slide>.5)<<2|int(r.gas>0.)<<3)
	for v in [s.p.x,s.p.y,s.yaw,s.v.x,s.v.y,s.turn,s.steering,r.travel,s.rpm]:b.put_float(v)
	b.put_u32(maxi(0,r.points))
	for v in [s.slip,s.slide,s.spin,s.damage,s.engine,s.air]:b.put_u8(int(clampf(v,0.,1.)*255.))
	b.put_u8(clampi(r.lap,0,255))
	b.put_u8(clampi(int(r.tank*255.),0,255))
	b.put_u16(0)

func send_states():
	var own=game.racers.filter(func(r):return r.far==null)
	var b=StreamPeerBuffer.new()
	b.put_double(now())
	b.put_u8(own.size())
	for r in own:pack_row(b,r)
	var bytes=b.data_array
	if role=="guest":
		if host_peer!=null and host_peer.get_state()==ENetPacketPeer.STATE_CONNECTED:host_peer.send(1,bytes,0)
	else:
		for p in seats:
			if p.get_state()==ENetPacketPeer.STATE_CONNECTED:p.send(1,bytes,0)

func send_worn():
	worn_at%=game.skin.rows
	var b=PackedByteArray([0,0])
	b.encode_u16(0,worn_at)
	b.append_array(game.skin.slice(worn_at))
	worn_at+=game.skin.SLICE
	for p in seats:
		if p.get_state()==ENetPacketPeer.STATE_CONNECTED:p.send(3,b,0)

# from: gönderenin kimliği. Konuk yalnız kendi arabasını, kuran kendini ve botları anlatabilir.
func hear_states(bytes:PackedByteArray,from:int)->bool:
	if bytes.size()<9 or bytes.size()>9+ROW*SEATS or not racing:return false
	var b=StreamPeerBuffer.new()
	b.data_array=bytes
	var t=b.get_double()
	var n=b.get_u8()
	if bytes.size()!=9+n*ROW or not is_finite(t):return false
	# Saati bozuk olanın sözü geçmez.
	t=clampf(t,now()-.5,now()+.05)
	for i in n:
		var id=b.get_u8()
		var flags=b.get_u8()
		var f=[]
		for k in 9:f.append(b.get_float())
		var points=b.get_u32()
		var u=[]
		for k in 6:u.append(b.get_u8()/255.)
		var lap=b.get_u8()
		b.get_u8()
		b.get_u16()
		if f.any(func(x):return not is_finite(x)) or absf(f[0])>5000. or absf(f[1])>5000. or Vector2(f[3],f[4]).length()>80.:return false
		if role=="host" and id!=from:return false
		if id==my_id:continue
		for r in game.racers:
			if r.id==id and r.far!=null:r.far.hear({"t":t,"flags":flags,"p":Vector2(f[0],f[1]),"yaw":f[2],"v":Vector2(f[3],f[4]),"turn":clampf(f[5],-6.,6.),"steer":clampf(f[6],-1.,1.),"travel":clampf(f[7],-1000.,1e6),"rpm":clampf(f[8],0.,12000.),"points":points,"slip":u[0],"slide":u[1],"spin":u[2],"damage":u[3],"engine":u[4],"lap":lap})
	return true

# --- Saat ve akış -------------------------------------------------------------------------
func ping():
	var b=PackedByteArray()
	b.resize(8)
	b.encode_double(0,Time.get_ticks_usec()/1e6)
	host_peer.send(2,b,0)

func hear_clock(bytes:PackedByteArray,peer:ENetPacketPeer):
	if role=="host":
		if bytes.size()!=8:return
		bytes.resize(16)
		bytes.encode_double(8,Time.get_ticks_usec()/1e6)
		peer.send(2,bytes,0)
	elif bytes.size()==16:
		var t=Time.get_ticks_usec()/1e6
		var trip=t-bytes.decode_double(0)
		var theirs=bytes.decode_double(8)
		if trip<0. or trip>2. or not is_finite(theirs):return
		# En kısa yolculuk saati en doğru söyler.
		var one=theirs+trip*.5-t
		# Telefonlardan biri uyuduysa eski ölçümler geçmez.
		if absf(one-offset)>trip+.25:trips=[]
		trips.append([trip,one])
		if trips.size()>12:trips.pop_front()
		var best=trips[0]
		for k in trips:
			if k[0]<best[0]:best=k
		# Yarışırken yavaşça kayar, sıçramaz.
		offset=best[1] if absf(best[1]-offset)>.25 or go_at<0. else lerpf(offset,best[1],.1)

func _process(dt):
	if wanted.is_valid() and not game.next.is_valid() and game.circuit!=null:
		var what=wanted
		wanted=Callable()
		game.fade(what)
	match role:
		"seek":
			search(dt)
			return
		"":return
	if role=="host":answer()
	listen()
	if not role in ["host","guest","knock"]:return
	if role=="knock":
		patience-=dt
		if patience<=0.:dropped("Odaya ulaşılamadı")
		return
	if role=="guest":
		ping_in-=dt
		if ping_in<=0. and host_peer!=null:
			ping_in=.12 if trips.size()<10 else 1.
			ping()
	look_in-=dt
	if look_in<=0. and on():
		look_in=.25
		look()
	if role=="guest":follow()
	if not racing:return
	if role=="host" and go_at<0.:
		waited+=dt
		# Yüklenmesi çok süren beklenmez.
		if waited>30.:
			for id in runners.duplicate():
				if not loaded.has(id):out_of_race(id)
		if game.mode=="grid" and runners.all(func(id):return loaded.has(id)):
			go_at=now()+3.5
			tell_all("go",go_at)
			strict(true)
	if game.mode in ["drive","end","grid"]:
		send_in-=dt
		if send_in<=0.:
			send_in=maxf(send_in+1./RATE,0.)
			send_states()
	if role=="host" and game.mode in ["drive","end"]:
		sky_in-=dt
		if sky_in<=0.:
			sky_in=3.
			tell_all("sky",game.sky.state())
		worn_in-=dt
		if worn_in<=0. and not game.skin.calm:
			worn_in=WORN_EVERY
			send_worn()

func listen():
	for i in 256:
		if link==null:return
		var e=link.service(0)
		var what=e[0]
		if what==ENetConnection.EVENT_NONE or what==ENetConnection.EVENT_ERROR:return
		var peer:ENetPacketPeer=e[1]
		match what:
			ENetConnection.EVENT_CONNECT:
				peer.set_timeout(32,20000,30000)
				if role=="knock":
					var d=my_card()
					d.v=version()
					tell(peer,"hello",d)
			ENetConnection.EVENT_DISCONNECT:
				if role=="host":
					if seats.has(peer):
						var id=seats[peer]
						seats.erase(peer)
						var p=person(id)
						people.erase(p)
						game.hud.say(p.name+" ayrıldı")
						out_of_race(id)
				else:
					dropped("Odaya ulaşılamadı" if role=="knock" else "Odayla bağlantı koptu")
					return
			ENetConnection.EVENT_RECEIVE:
				var bytes=peer.get_packet()
				match e[3]:
					0:
						if bytes.size()>6000:continue
						var m=bytes_to_var(bytes)
						if typeof(m)!=TYPE_ARRAY or m.size()!=2 or typeof(m[0])!=TYPE_STRING:continue
						if role=="host":hear_host(m[0],m[1],peer)
						else:hear_guest(m[0],m[1])
					1:
						var from=seats.get(peer,-1) if role=="host" else 0
						# Kuran, konuğun durumunu ötekilere geçirir.
						if hear_states(bytes,from) and role=="host":
							for p in seats:
								if p!=peer and p.get_state()==ENetPacketPeer.STATE_CONNECTED:p.send(1,bytes,0)
					2:hear_clock(bytes,peer)
					3:if role=="guest" and racing and bytes.size()>2:game.skin.patch(bytes.decode_u16(0),bytes.slice(2))

func _notification(what):
	if what==NOTIFICATION_APPLICATION_RESUMED:trips=[]
	# Uygulama kapanırken odadakiler hemen öğrensin.
	elif what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_EXIT_TREE:
		if link!=null:leave()
