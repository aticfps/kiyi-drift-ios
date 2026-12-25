extends RefCounted
# Yolun derisi: pist boyunca ince bir ızgara. Her gözde çukurluk (su nerede birikir), aşınma
# (arabalar nereden geçti: kuruyan çizgi, ezilmiş kar), leke (yağ, kum, çamur) ve buza yatkınlık
# durur. Sürüş de görüntü de (world/road.gdshader) aynı ızgaradan okur: gördüğün yer kaydığın yerdir.
# Başı pistten ve havanın tohumundan çıkar, her telefonda aynıdır; aşınmayı odada kuran paylaşır.
const W:=16
const EDGE:=1.12
const LONGEST:=2048
enum {POOL,WORN,STAIN,ICE}
# Lekenin cinsi pistindir.
const CLEAN:=0
const OIL:=1
const SAND:=2
const MUD:=3
# Zemin adları: gösterge (ui/dial.gd) ve sürücüler okur. İlk ikisi tehlike sayılmaz.
enum {DRY,DAMP,SNOW,PACKED,WATER,ICY,OILY,SANDY,MUDDY}
const NAMES:=["KURU","ISLAK","KAR","EZİK KAR","SU","BUZ","YAĞ","KUM","ÇAMUR"]
# Pistin değişmeyen yanı bir kez hesaplanır: kimliği -> [göz sırası, adım, gözler, çizgi].
static var known:={}
var track
var rows:=0
var step:=1.
var cells:=PackedByteArray()
var groove:=PackedFloat32Array()
var image:Image
var texture:ImageTexture
var dirty:=true
var cool:=0.
var stain:=CLEAN
# Sert mi: asfaltta su kızaklatır, toprakta çamur yapar.
var hard:=true
# Kuru ve temiz yol: sormaya gerek yok.
var calm:=false
const CLEAR:=[1.,0.,0.,0.,DRY]
# Şimdiki hava.
var wet:=0.
var glaze:=0.
var rain:=0.
var lying:=0.
# Yağışın örteceği pay ve örtülmekte olan sıra.
var owed:=0.
var veil:=0
var sweep:=0

func lay(t,data:Dictionary,seed_:int,look:Dictionary):
	track=t
	hard=data.kind==3
	stain=SAND if data.get("sands",0.)>.3 or data.place=="desert" else (MUD if not hard else (OIL if data.get("yard",false) or data.place in ["works","harbour"] else CLEAN))
	if not known.has(data.id):
		if known.size()>3:known.clear()
		known[data.id]=base(data)
	var had=known[data.id]
	rows=had[0]
	step=had[1]
	cells=had[2].duplicate()
	groove=had[3]
	owed=0.
	veil=0
	sweep=0
	# Gizli buz: gölgede kalan yerler ve köprüler.
	var m=FastNoiseLite.new()
	m.seed=seed_%9973+data.seed
	m.frequency=.03
	var worn:float=look.get("worn",0.)
	for r in rows:
		var along=track.first+r*step
		var icy=.62*smoothstep(.27,.42,m.get_noise_1d(along*1.1))+(.35 if track.on_deck(along,2.) else 0.)
		var line=groove[r]
		if icy<=0. and worn<=0.:continue
		var half=track.half_at(along)
		for c in W:
			var k=(r*W+c)*4
			var s=side(c)
			if icy>0.:cells[k+ICE]=mini(255,cells[k+ICE]+int(icy*(1.-.5*absf(s-.25))*255.))
			if worn>0.:cells[k+WORN]=int(worn*rut(s*half-line)*255.)
	var dice=RandomNumberGenerator.new()
	dice.seed=data.seed*31+seed_%7919
	if stain==OIL:
		for i in clampi(int(rows*step/170.),2,6):blot(dice.randf()*rows,dice.randf_range(-.55,.55),dice.randf_range(3.,6.),dice.randf_range(.18,.34),dice)
	elif stain==SAND:
		for i in clampi(int(rows*step/90.),4,12):blot(dice.randf()*rows,signf(dice.randf()-.5)*dice.randf_range(.45,1.),dice.randf_range(6.,15.),dice.randf_range(.5,.8),dice)
	image=Image.create_from_data(W,rows,false,Image.FORMAT_RGBA8,cells)
	texture=ImageTexture.create_from_image(image)

func base(data:Dictionary)->Array:
	var long:float=track.last-track.first if track.open_ else track.length
	rows=mini(LONGEST,ceili(long))
	step=long/rows
	var out=PackedByteArray()
	out.resize(W*rows*4)
	var lines=PackedFloat32Array()
	var n=FastNoiseLite.new()
	n.seed=data.seed*13+3
	n.frequency=.055
	for r in rows:
		var along=track.first+r*step
		var bend=track.bend_at(along)
		var half=track.half_at(along)
		var low=basin(along)
		var line=clampf(bend*52.,-2.6,2.6)
		lines.append(line)
		var mid=track.place(along)
		var across=track.place(along,1.)-mid
		for c in W:
			var s=side(c)
			var off=s*half
			var p=mid+across*off
			var hole=.27+.62*n.get_noise_2d(p.x,p.y)+.34*low
			# Virajın içinde ve kıyıda su toplanır.
			hole+=.13*smoothstep(.45,1.,absf(s))+.1*smoothstep(.012,.03,absf(bend))*signf(bend)*s
			# Birikinti yolu boydan boya kesmez: ortada hep bir geçit kalır.
			hole=minf(hole,lerpf(1.,.49,rut((off-line)*.75)))
			var k=(r*W+c)*4
			out[k+POOL]=int(clampf(hole,0.,1.)*255.)
			out[k+ICE]=int(clampf(.34+.3*n.get_noise_2d(p.x*1.7+90.,p.y*1.7),0.,1.)*255.)
	return [rows,step,out,lines]

static func side(c:float)->float:return (c+.5-W*.5)/(W*.5)*EDGE
# Arabaların tuttuğu çizginin çevresi.
static func rut(o:float)->float:return 1.-smoothstep(.9,2.3,absf(o))
# Yolun alçak yerleri: su oraya akar.
func basin(along:float)->float:
	var here=track.height(track.place(along))
	var round=0.
	for d in [-26.,-13.,13.,26.]:round+=track.height(track.place(track.norm(along+d)))*.25
	return clampf(.35+(round-here)*2.2,0.,1.)

# long: metre, wide: yolun yarısının payı.
func blot(r:float,o:float,long:float,wide:float,dice:RandomNumberGenerator):
	long/=step
	for i in range(-ceili(long*1.4),ceili(long*1.4)+1):
		for c in W:
			var d=Vector2(i/long,(side(c)-o-.12*sin(i*step*.6+o*9.))/wide).length()
			var v=1.-smoothstep(.55,1.05,d+.12*dice.randf())
			var k=at(int(r)+i,c)+STAIN
			cells[k]=maxi(cells[k],int(v*255.))

func at(r:int,c:int)->int:return ((clampi(r,0,rows-1) if track.open_ else posmod(r,rows))*W+clampi(c,0,W-1))*4

# Dört gözden yumuşatılmış: [çukur, aşınma, leke, buz]. o: yolun yarısının payı, sağa artı.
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
static func water(c:Color,wet_:float,rain_:float)->float:
	return maxf(0.,wet_*(.36+1.58*c.r*c.r)-.8*c.g*(1.-.75*rain_)*(1.-.4*wet_))
static func sheet(c:Color,glaze_:float)->float:
	return smoothstep(0.,.1,c.a-(.84-.62*glaze_))*minf(1.,glaze_*6.)

# Bir dingilin altında kuru yoldan kalan: [tutuş, karın ezikliği, suyun boyu, sürükleme, zemin].
# rainy, wintry, rough: lastiğin sudan, kardan, topraktan geri aldığı (cars/kit.gd).
func feel(road:PackedFloat32Array,speed:float,rainy:float,wintry:float,rough:=0.)->Array:
	if calm:return CLEAR
	if road[9]>90. or absf(road[7])>road[10]+.8:
		return [1.-wet*.16*(1.-rainy*.6),0.,wet*.5,0.,DRY]
	return touch(read(road[3],road[7]/road[10]),speed,rainy,wintry,rough)

func touch(c:Color,speed:float,rainy:float,wintry:float,rough:=0.)->Array:
	var deep=water(c,wet,rain)
	var grip=1.
	var drag=0.
	var what=DAMP if deep>.22 else DRY
	if hard:
		grip-=.2*smoothstep(.02,.62,deep)*(1.-.72*rainy)
		# Kızaklama: su tekerleğin altından kaçamaz; yağmur lastiği oluklarından atar.
		var from=16.+11.*clampf(rainy,-.5,.8)
		var ride=smoothstep(.62,.95,deep)*smoothstep(from,from+9.,speed)
		grip*=1.-.55*ride*(1.-.35*maxf(0.,rainy))
		if deep>.66:what=WATER
		drag+=smoothstep(.65,1.,deep)*speed*.05
	else:
		# Toprak ıslanınca çamurlaşır.
		var mud=smoothstep(.3,.9,deep)
		grip*=1.-.36*mud*maxf(0.,1.-.4*maxf(0.,rainy)-3.*maxf(0.,rough))
		drag+=mud*(.7+speed*.05)
		if mud>.4:what=MUDDY
	var ice=sheet(c,glaze)*(1.-smoothstep(1.,5.,lying)*.55)
	if ice>.01:
		grip*=1.-.64*ice*(1.-.5*maxf(0.,wintry))
		if ice>.4:what=ICY
	if c.b>.02 and lying<2.:
		grip*=1.-[0.,.46,.27,.2][stain]*smoothstep(.2,.7,c.b)*(maxf(0.,1.-3.*maxf(0.,rough)) if stain>OIL else 1.)
		if stain==SAND:drag+=c.b*(.5+speed*.03)
		if c.b>.35:what=[DRY,OILY,SANDY,MUDDY][stain]
	if what<=DAMP and lying>1.5:what=PACKED if c.g>.45 else SNOW
	return [maxf(grip,.26),c.g if lying>.5 else 0.,deep,drag,what]

# Yolda aranacak bir şey var mı: kuru ve temiz yolda gösterge görünmez.
func plain()->bool:return stain in [CLEAN,MUD] and wet<.03 and glaze<.03 and lying<.5

# Geçen bir tekerlek: suyu atar, karı ezer. off: metre, much: ne kadar.
func press(along:float,off:float,half:float,much:float):
	var x=(off/half/EDGE+1.)*W*.5-.5
	var r=roundi((along-track.first)/step)
	var c=floori(x)
	for k in 2:
		if c+k<0 or c+k>=W:continue
		var q=at(r,c+k)+WORN
		cells[q]=mini(255,cells[q]+maxi(1,int(much*255.*(1.-absf(x-c-k)))))
	dirty=true

# Yağarken su çizgiyi, kar izi yeniden örter; hepsi bir anda değil, yol boyunca dolaşarak.
func tick(dt:float,w,lie:float,air:float):
	wet=w.wetness
	rain=w.rain
	# Ayazda gölgede kalan yer, yol kuruyken de buz tutar.
	glaze=maxf(w.glaze,.2*smoothstep(-1.,-5.,air))
	lying=lie
	calm=plain()
	owed+=dt*(w.rain*.03+w.snowfall*.012)*255.
	if veil>0:
		var till=mini(rows,sweep+ceili(rows/12.))
		for k in range(sweep*W*4+WORN,till*W*4,4):
			if cells[k]>0:cells[k]=maxi(0,cells[k]-veil)
		dirty=true
		sweep=till
		if sweep>=rows:
			sweep=0
			veil=0
	elif owed>=2.:
		veil=int(owed)
		owed-=veil
	cool-=dt
	if dirty and cool<=0.:
		cool=.12
		dirty=false
		image.set_data(W,rows,false,Image.FORMAT_RGBA8,cells)
		texture.update(image)

# Yolun malzemesine bağlar.
func show(m:ShaderMaterial):
	for k in [["skin",texture],["skin_from",track.first],["skin_long",rows*step],["stain",float(stain)]]:m.set_shader_parameter(k[0],k[1])

# Odada aşınmayı kuran sayar: bir dilim gider, ötekiler üstüne yazar.
const SLICE:=72
func slice(from:int)->PackedByteArray:
	var out=PackedByteArray()
	out.resize(SLICE*W)
	for i in SLICE*W:out[i]=cells[((from*W+i)%(rows*W))*4+WORN]
	return out
func patch(from:int,of:PackedByteArray):
	if from<0 or from>=rows or of.size()!=SLICE*W:return
	for i in of.size():cells[((from*W+i)%(rows*W))*4+WORN]=of[i]
	dirty=true
