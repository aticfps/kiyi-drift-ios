extends RefCounted
# Yolun derisi: pist boyunca ince bir ızgara. Her gözde çukurluk (su nerede birikir), aşınma
# (arabalar nereden geçti: kuruyan çizgi, ezilmiş kar), leke (yağ, kum, çamur) ve buza yatkınlık
# durur. Sürüş de görüntü de (world/road.gdshader) aynı ızgaradan okur: gördüğün yer kaydığın yerdir.
# Başı pistin tohumundan çıkar, her cihazda aynıdır; sonrası arabaların geçişinden.
const W:=16
const EDGE:=1.12
enum {POOL,WORN,STAIN,ICE}
var track
var rows:=0
var step:=1.
var cells:=PackedByteArray()
var image:Image
var texture:ImageTexture
var dirty:=true
var cool:=0.
# Leke neyin lekesi: 1 yağ, 2 kum, 3 çamur.
var stain:=1
# Şimdiki hava.
var wet:=0.
var glaze:=0.
var rain:=0.
var lying:=0.
var owed:=0.
var air:=9.

func build(t,data:Dictionary,seed_:int,look:Dictionary):
	track=t
	var long:float=track.last-track.first if track.open_ else track.length
	rows=ceili(long/maxf(1.,long/4000.))
	step=long/rows
	cells.resize(W*rows*4)
	stain=2 if data.get("sands",0.)>.3 or data.place=="desert" else (3 if data.kind!=3 else 1)
	var n=FastNoiseLite.new()
	n.seed=data.seed*13+3
	n.frequency=.055
	var m=FastNoiseLite.new()
	m.seed=seed_%9973+data.seed
	m.frequency=.03
	var worn0:float=look.get("worn",0.)
	for r in rows:
		var along=track.first+r*step
		var bend=track.bend_at(along)
		var half=track.half_at(along)
		var low=basin(along)
		var icy=shade(along,m)
		var line=groove(bend)
		for c in W:
			var off=side(c)*half
			var p=track.place(along,off)
			var hole=.27+.62*n.get_noise_2d(p.x,p.y)+.34*low
			# Virajın içinde ve kıyıda su toplanır.
			hole+=.13*smoothstep(.45,1.,absf(off/half))+.1*smoothstep(.012,.03,absf(bend))*signf(bend)*off/half
			# Birikinti yolu boydan boya kesmez: ortada hep bir geçit kalır.
			hole=minf(hole,lerpf(1.,.56,track_of((off-line)*.75)))
			var ice=.34+.3*n.get_noise_2d(p.x*1.7+90.,p.y*1.7)+icy*(1.-.5*absf(off/half-.25))
			put(r,c,POOL,hole)
			put(r,c,WORN,worn0*track_of(off-line))
			put(r,c,STAIN,0.)
			put(r,c,ICE,ice)
	var dice=RandomNumberGenerator.new()
	dice.seed=data.seed*31+seed_%7919
	if stain==1 and (data.get("yard",false) or data.place in ["works","harbour","city","motorway"]) or look.get("oil",false):
		for i in clampi(int(long/170.),2,6):blot(dice.randf()*rows,dice.randf_range(-.55,.55),dice.randf_range(3.,6.),dice.randf_range(.18,.34),dice)
	elif stain==2:
		for i in clampi(int(long/90.),4,12):blot(dice.randf()*rows,signf(dice.randf()-.5)*dice.randf_range(.45,1.),dice.randf_range(6.,15.),dice.randf_range(.5,.8),dice)
	image=Image.create_from_data(W,rows,false,Image.FORMAT_RGBA8,cells)
	texture=ImageTexture.create_from_image(image)

static func side(c:float)->float:return (c+.5-W*.5)/(W*.5)*EDGE
# Arabaların tuttuğu çizgi ve iki tekerlek yolu.
static func groove(bend:float)->float:return clampf(bend*52.,-2.6,2.6)
static func track_of(o:float)->float:return 1.-smoothstep(.9,2.3,absf(o))
# Yolun alçak yerleri: su oraya akar.
func basin(along:float)->float:
	var here=track.height(track.place(along))
	var round=0.
	for d in [-26.,-13.,13.,26.]:round+=track.height(track.place(track.norm(along+d)))*.25
	return clampf(.35+(round-here)*2.2,0.,1.)
# Gölgede kalan, güneş görmeyen yerler: gizli buz.
func shade(along:float,m:FastNoiseLite)->float:
	var bridge=.35 if track.on_deck(along,2.) else 0.
	return .62*smoothstep(.27,.42,m.get_noise_1d(along*1.1))+bridge

func blot(r:float,o:float,long:float,wide:float,dice:RandomNumberGenerator):
	for i in range(-ceili(long*1.4),ceili(long*1.4)+1):
		for c in W:
			var d=Vector2(i/long,(side(c)-o-.12*sin(i*.6+o*9.))/wide).length()
			var v=1.-smoothstep(.55,1.05,d+.12*dice.randf())
			var k=at(int(r)+i,c)+STAIN
			cells[k]=maxi(cells[k],int(v*255.))

func at(r:int,c:int)->int:return ((clampi(r,0,rows-1) if track.open_ else posmod(r,rows))*W+clampi(c,0,W-1))*4
func put(r:int,c:int,what:int,v:float):cells[at(r,c)+what]=int(clampf(v,0.,1.)*255.)

# Dört gözden yumuşatılmış: [çukur, aşınma, leke, buz].
func read(along:float,o:float)->Color:
	var y=(along-track.first)/step
	var x=(o/EDGE+1.)*W*.5-.5
	var r=floori(y)
	var c=floori(x)
	var t=y-r
	var u=clampf(x-c,0.,1.)
	return pick(at(r,c)).lerp(pick(at(r,c+1)),u).lerp(pick(at(r+1,c)).lerp(pick(at(r+1,c+1)),u),t)
func pick(k:int)->Color:return Color(cells[k]/255.,cells[k+1]/255.,cells[k+2]/255.,cells[k+3]/255.)

# Bir gözdeki suyun boyu: 0 kuru, .5 ıslak, 1 ve üstü birikinti. Aynı sayılar gölgelendiricide.
static func water(c:Color,wet:float,rain:float)->float:
	return maxf(0.,wet*(.36+1.02*c.r*c.r*1.55)-.8*c.g*(1.-.75*rain)*(1.-.4*wet))
static func sheet(c:Color,glaze:float)->float:
	return smoothstep(0.,.1,c.a-(.84-.62*glaze))*minf(1.,glaze*6.)

# Bir dingilin altında kuru yoldan kalan tutuş. rainy, wintry: lastiğin aldığı (cars/kit.gd).
# Döndürdüğü: [tutuş, karın ezikliği, suyun boyu, sürükleme, zemin adı].
func feel(road:PackedFloat32Array,speed:float,rainy:float,wintry:float,hard:bool,rough:=0.)->Array:
	if road[9]>90. or absf(road[7])>road[10]+.8:
		return [1.-wet*.16*(1.-rainy*.6),0.,wet*.5,0.,""]
	var c=read(road[3],road[7]/road[10])
	var deep=water(c,wet,rain)
	var grip=1.
	var drag=0.
	var name="ISLAK" if deep>.22 else ""
	if hard:
		grip-=.2*smoothstep(.02,.62,deep)*(1.-.72*rainy)
		# Kızaklama: su tekerleğin altından kaçamaz; yağmur lastiği oluklarından atar.
		var from=16.+11.*clampf(rainy,-.5,.8)
		var ride=smoothstep(.62,.95,deep)*smoothstep(from,from+9.,speed)
		grip*=1.-.55*ride*(1.-.35*maxf(0.,rainy))
		if deep>.66:name="SU"
		drag+=smoothstep(.65,1.,deep)*speed*.05
	else:
		# Toprak ıslanınca çamurlaşır.
		var mud=smoothstep(.3,.9,deep)
		grip*=1.-.36*mud*(1.-.4*maxf(0.,rainy)-3.*maxf(0.,rough))
		drag+=mud*(.7+speed*.05)
		if mud>.4:name="ÇAMUR"
	var ice=sheet(c,glaze)*(1.-smoothstep(1.,5.,lying)*.55)
	if ice>.01:
		grip*=1.-.64*ice*(1.-.5*maxf(0.,wintry))
		if ice>.4:name="BUZ"
	if c.b>.02 and lying<2.:
		grip*=1.-[0.,.46,.27,.2][stain]*smoothstep(.2,.7,c.b)*(1.-(3.*maxf(0.,rough) if stain>1 else 0.))
		if stain==2:drag+=c.b*(.5+speed*.03)
		if c.b>.35:name=["","YAĞ","KUM","ÇAMUR"][stain]
	if name in ["","ISLAK"] and lying>1.5:name="EZİK KAR" if c.g>.45 else "KAR"
	return [maxf(grip,.26),c.g if lying>.5 else 0.,deep,drag,name]

# Geçen bir tekerlek: suyu atar, karı ezer. much: ne kadar.
func press(road:PackedFloat32Array,much:float):
	if road[9]>90.:return
	var y=(road[3]-track.first)/step
	var x=(road[7]/road[10]/EDGE+1.)*W*.5-.5
	var r=roundi(y)
	for c in range(floori(x),floori(x)+2):
		if c<0 or c>=W:continue
		var k=at(r,c)+WORN
		cells[k]=mini(255,cells[k]+maxi(1,int(much*255.*(1.-absf(x-c)))))
	dirty=true

# Yağarken su çizgiyi, kar izi yeniden örter.
func tick(dt:float,w,lie:float):
	wet=w.wetness
	rain=w.rain
	glaze=maxf(w.glaze,.2*smoothstep(-1.,-5.,air))
	lying=lie
	owed+=dt*(w.rain*.03+w.snowfall*.012)
	cool-=dt
	if owed>.012:
		var by=int(owed*255.)
		owed-=by/255.
		for k in range(WORN,cells.size(),4):cells[k]=maxi(0,cells[k]-by)
		dirty=true
	if dirty and cool<=0.:
		cool=.12
		dirty=false
		image.set_data(W,rows,false,Image.FORMAT_RGBA8,cells)
		texture.update(image)
