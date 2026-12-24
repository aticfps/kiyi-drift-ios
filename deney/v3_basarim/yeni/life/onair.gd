extends RefCounted
# His own hour on the air. Once the relay on the hill runs again he may speak every evening
# from six to nine: one message for a night. Who hears it depends on how far the mast carries,
# and what he says brings somebody: people, goods, news, or the dead. The answers come in the
# days after. PREVIEW: the page and its texts; the consequences are not connected yet.
const PALE:=Color("dcd6c6")
const FAINT:=Color("8b9794")
const AMBER:=Color("f2b45c")
const EMBER:=Color("d9483b")
const TEAL:=Color("7fd8c4")
# id, name, what he says, what it may bring, how risky 0..3, light it needs
const SAYINGS:=[
	["here","Buradayım","'Tepedeki rölenin altındayım. Ateşim yanıyor. Yolunuz düşerse seslenin.'","Birkaç gün içinde biri gelebilir. Kim olduğunu bilemezsin.",2],
	["road","Güvenli yol","'Kuzey yolu açık, köprü ayakta. Şehrin içinden geçmeyin.'","Senin gezdiğin yollara göre. Dinleyen artar, geçenler iz bırakır.",0],
	["trade","Takas","'Fazla unum var, antibiyotik arıyorum. Eski durakta bırakın, alın.'","Yazdığın durakta bir sandık değişir. Biri boş da bırakabilir.",1],
	["warn","Uyarı","'Sürü doğuya yürüyor. Bu gece ışık yakmayın.'","Gördüğün sürüyü bildirirsin. Doğruysa sana güvenirler.",0],
	["names","Kaybolanlar","'Bulduğum isimleri okuyorum. Ellie. Sam. Walter…'","Evlerde bulduğun isimlerden biri dinliyor olabilir.",1],
	["song","Yalnız müzik","Konuşmazsın. Eski bir plak döner, sonra sessizlik.","Moralin düzelir. Ses gece uzağa gider; ölüler de duyar.",3]]
var life
var chosen:=0
var live:=false
# As it might stand after two weeks; the real one will be kept with the game.
var state:={"heard":7,"reach":14,"fuel":.62,"nights":9,"answers":[
	["Dün 19.40","Kadın sesi, zayıf","'Köprüyü söylediğin gibi geçtik. Dört kişiyiz. Sağ ol.'",TEAL],
	["2 gün önce","Yalnız düdük, üç kez","Aynı saatte, aynı aralıkla. Üçüncü gecedir.",AMBER],
	["5 gün önce","Durakta not","'Unu aldık. İlacı bıraktık, yarısı bizde kaldı, affet.'",PALE]]}
var clock:=0.

func setup(to):life=to

func box(hud)->Rect2:return Rect2(hud.size.x*.5-372.,12.,744.,hud.size.y-24.)
func card(hud,i:int)->Rect2:
	var r=box(hud)
	return Rect2(r.position.x+16.+(i%2)*176.,r.position.y+76.+(i/2)*50.,170.,44.)
func go_box(hud)->Rect2:
	var r=box(hud)
	return Rect2(r.position.x+16.,r.end.y-50.,346.,36.)

func touch(p:Vector2)->bool:
	var hud=life.game.hud
	var r=box(hud)
	if not r.has_point(p):return false
	if p.x>r.end.x-46. and p.y<r.position.y+42.:hud.life_screen.close()
	for i in SAYINGS.size():if card(hud,i).has_point(p):chosen=i
	if go_box(hud).has_point(p):live=not live
	return true

func draw(hud):
	clock+=1./30.
	var r=box(hud)
	hud.frame(r,Color(.022,.04,.048,.97),Color(1.,.75,.35,.24),14)
	var x=r.position.x+16.
	hud.label(Vector2(x,r.position.y+26.),"SENİN YAYININ",16,PALE)
	hud.label(Vector2(x,r.position.y+43.),"101,7 MHz  ·  %d. gece  ·  18.00 – 21.00"%(state.nights+1),11,FAINT)
	hud.label(Vector2(x,r.position.y+66.),"BU GECE NE SÖYLEYECEKSİN?",10,AMBER)
	var c=Vector2(r.end.x-24.,r.position.y+22.)
	hud.pen.line(c-Vector2(6,6),c+Vector2(6,6),PALE,2.,true)
	hud.pen.line(c+Vector2(-6,6),c+Vector2(6,-6),PALE,2.,true)
	for i in SAYINGS.size():
		var b=card(hud,i)
		var on=i==chosen
		hud.frame(b,Color(.13,.105,.06,.95) if on else Color(.05,.08,.092,.9),Color(AMBER,.75) if on else Color(1.,1.,1.,.09),8)
		hud.label(b.position+Vector2(12,18),SAYINGS[i][1],13,AMBER if on else PALE)
		hud.label(b.position+Vector2(12,33),"Risk",10,FAINT)
		for k in 3:hud.draw_rect(Rect2(b.position.x+38.+k*10.,b.position.y+26.,7.,6.),(EMBER if SAYINGS[i][4]==3 else AMBER) if k<SAYINGS[i][4] else Color(1.,1.,1.,.13))
	var y=card(hud,5).end.y+18.
	for row in split(hud,SAYINGS[chosen][2],340.,12):
		hud.label(Vector2(x,y),row,12,PALE)
		y+=16.
	y+=2.
	for row in split(hud,SAYINGS[chosen][3],340.,11):
		hud.label(Vector2(x,y),row,11,FAINT)
		y+=14.
	var g=go_box(hud)
	hud.box(g,EMBER if live else AMBER,10)
	hud.label(g.get_center()+Vector2(0,5),"YAYINDASIN" if live else "YAYINA GEÇ",14,Color("fff3e4") if live else hud.INK,true)
	# --- The night outside: the mast, how far it carries, and who listens.
	var m=Rect2(r.position.x+378.,r.position.y+48.,r.size.x-394.,166.)
	hud.box(m,Color("070d11"),8)
	var mid=Vector2(m.get_center().x,m.end.y-34.)
	for k in 5:
		var far=26.+k*26.
		var wave=fposmod(clock*.35+k*.2,1.)
		var pts=PackedVector2Array()
		for i in 41:
			var a=PI+PI*i/40.
			var q=mid+Vector2(cos(a)*far*1.28,sin(a)*far*.9)
			if m.grow(-3.).has_point(q):pts.append(q)
		if pts.size()>1:hud.draw_polyline(pts,Color(AMBER,(.34 if live else .16)*(1.-k*.13)*(1. if not live else .5+wave)),1.2)
	var land=PackedVector2Array([Vector2(m.position.x,m.end.y)])
	for i in 53:
		var u=i/52.
		var hill=22.+7.*sin(u*7.+.6)+5.*sin(u*17.)+16.*exp(-pow((u-.5)*7.,2.))
		land.append(Vector2(m.position.x+u*m.size.x,m.end.y-hill))
	land.append(m.end)
	hud.draw_colored_polygon(land,Color("10191d"))
	var top=Vector2(mid.x,m.end.y-78.)
	var foot=Vector2(mid.x,m.end.y-40.)
	hud.draw_line(foot+Vector2(-6,0),top,Color("3d4a50"),1.5)
	hud.draw_line(foot+Vector2(6,0),top,Color("3d4a50"),1.5)
	for k in 4:hud.draw_line(foot.lerp(top,k*.22)+Vector2(-6.*(1.-k*.22),0),foot.lerp(top,k*.22+.2)+Vector2(6.*(.8-k*.22),0),Color("3d4a50"),1.)
	hud.pen.circle(top,2.6,EMBER if live or fmod(clock,1.6)<.8 else Color(EMBER,.3),true,-1,true)
	# A light for each who listens.
	for k in state.heard:
		var u=[.07,.19,.28,.68,.77,.88,.95][k%7]
		var q=Vector2(m.position.x+u*m.size.x,m.end.y-12.-4.*float((k*5)%3))
		hud.draw_rect(Rect2(q-Vector2(4,4),Vector2(9,9)),Color(1.,.72,.3,.13))
		hud.draw_rect(Rect2(q-Vector2(1,1),Vector2(3,3)),Color("ffcf7a"))
	hud.label(m.position+Vector2(10,18),"%d kişi dinliyor"%state.heard,12,PALE)
	hud.label(m.position+Vector2(10,33),"Direk %d km taşıyor"%state.reach,10,FAINT)
	var tank=Rect2(m.end.x-74.,m.position.y+11.,62.,8.)
	hud.frame(tank,Color(0,0,0,0),FAINT,2)
	hud.draw_rect(Rect2(tank.position+Vector2(2,2),Vector2((tank.size.x-4.)*state.fuel,4)),AMBER)
	hud.label(Vector2(tank.position.x,tank.end.y+14.),"Röle yakıtı",10,FAINT)
	# --- What came back
	var v=m.end.y+20.
	hud.label(Vector2(m.position.x,v),"GELEN CEVAPLAR",10,AMBER)
	v+=16.
	for a in state.answers:
		hud.draw_rect(Rect2(m.position.x,v-9.,2.,34.),Color(a[3],.8))
		hud.label(Vector2(m.position.x+10.,v+2.),a[1],12,PALE)
		var day=hud.font.get_string_size(a[0],HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		hud.label(Vector2(m.end.x-day,v+2.),a[0],10,FAINT)
		hud.label(Vector2(m.position.x+10.,v+19.),a[2],11,Color(PALE,.75))
		v+=47.

func split(hud,text:String,wide:float,size:int)->Array:
	var out=[]
	var row=""
	for w in text.split(" "):
		var longer=w if row=="" else row+" "+w
		if row!="" and hud.font.get_string_size(longer,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>wide:
			out.append(row);row=w
		else:row=longer
	out.append(row)
	return out
