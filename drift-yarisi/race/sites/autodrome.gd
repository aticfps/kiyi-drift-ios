extends RefCounted
# Otodrom: pit binası ve yarış kontrol kulesi, damlı ana tribünler, çakıl havuzları, lastik
# markalı üst geçit, padok tırları, işaret kulesi, hakem kulübeleri.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")
const Stadium=preload("res://race/sites/stadium.gd")
const WHITE:=Color("eceae2")
const TEAM:=[Color("c8372d"),Color("2f6fa8"),Color("e8a82c"),Color("2f8f6a"),Color("7a4f9c"),Color("e0702c")]

static func build(c):
	var rng=c.rng
	var track=c.track
	pits(c)
	gravel(c)
	footbridge(c)
	c.beside([34.,14.],14,2.4,func(q,room,k):
		if room<4.:return false
		stand(c,q,room,k)
		return true,.15)
	c.beside([18.,13.],6,2.8,func(q,room,k):
		if room<4.:return false
		Stadium.paddock(c,q,k)
		return true,.5)
	c.beside([9.,9.],2,2.6,func(q,room,k):
		if room<13.:return false
		pylon(c,q,minf(room,19.),k)
		return true,.35)
	c.beside([22.,14.],3,2.6,func(q,room,k):
		if room<3.:return false
		parking(c,q,k)
		return true,.85)
	c.pack([[34.,14.],[22.,14.],[18.,13.],[13.,9.]],2.8,1.6,.7,func(q,room):
		if track.beyond(q.get_center())>40.:return false
		if q.size.x>30.:
			if room<4.:return false
			stand(c,q,room,rng.randi()%6)
		elif q.size.x>20.:parking(c,q,rng.randi()%6)
		elif q.size.x>15.:
			if room<4. or rng.randf()<.5:return false
			Stadium.paddock(c,q,rng.randi()%6)
		elif rng.randf()<.5:return false
		else:tents(c,q,rng.randi()%6)
		return true)
	# Hakem kulübeleri, bayrakçılar, mesafe levhaları.
	c.along_road(62.,1.8,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.3):return
		var b=c.at(q)
		var t=Basis(Vector3.UP.cross(-out),Vector3.UP,-out)
		b.box(p+Vector3.UP*.5,Vector3(2.2,1.,1.6),WHITE*.9,t)
		b.box(p+Vector3.UP*2.3,Vector3(2.6,.16,2.),Color("e0702c"),t)
		for s in [-1.,1.]:b.rod(p+t.x*s*1.1-t.z*.7,p+t.x*s*1.1-t.z*.7+Vector3.UP*2.3,.06,Kit.STEEL,4)
		c.person(p+Vector3.UP*1.,t)
		b.box(p+t*Vector3(.7,2.,.6),Vector3(.9,.6,.05),[Color("f2c832"),Color("3f9a5a"),Color("3f6fc0")][i%3],t)
		Kit.glow(b,p+t*Vector3(0.,1.6,.86),Vector3(.8,.44,.1),[Color("4aff7a"),Color("ffd23f")][i%2],t,.8)
		c.busy.append([q,1.8]),true)
	c.along_road(19.,2.2,func(p,out,i):
		var q=Vector2(p.x,p.z)
		if i%2==0 or not c.empty(q,1.):return
		if c.clear_of(q,9.):
			c.light(Kit.mast(c.at(q),p,-out,9.),Color(1.3,1.26,1.12))
			c.busy.append([q,1.4]))
	c.sponsors(38.,1.6)

# Virajın dışında duvara kadar çakıl.
static func gravel(c):
	var track=c.track
	var m=track.first
	while m<track.last:
		var bend=track.bend_at(m)
		if absf(bend)>.017 and absf(track.bend_at(m+3.))>.012:
			var s=-signf(bend)
			var b=c.at(track.place(m,0.))
			var h=track.half_at(m)
			var w=track.wall_at(m)
			for k in 2:
				var a=lerpf(h+1.5,w-.35,k*.5)
				var e=lerpf(h+1.5,w-.35,k*.5+.5)
				b.quad(L.xyz(track.place(m,s*a),.06),L.xyz(track.place(m+3.,s*a),.06),L.xyz(track.place(m+3.,s*e),.06),L.xyz(track.place(m,s*e),.06),Color("cdb98c")*(1. if (int(m/3.)+k)%2==0 else .95))
		m+=3.

# Pit binası: garajlar, balkon, cam kule; önünde pit duvarı ve takımlar.
static func pits(c):
	var track=c.track
	var rng=c.rng
	var t=c.spot(6.,0.)
	var side=1. if track.place(6.,5.).y<track.place(6.,-5.).y else -1.
	var out=t.basis.z*side
	var frame=Basis(t.basis.x,Vector3.UP,out)
	var away=track.wall_at(6.)
	var n=9
	var each=8.4
	# Kuzeydeki binanın yüzü yola, yani kameraya bakar.
	var turn=Basis(frame.x,Vector3.UP,-frame.z)
	for i in n:
		var o=t.origin+frame*Vector3((i-(n-1)*.5)*each,0.,away+11.)
		o.y=L.y(Vector2(o.x,o.z))
		var b=c.at(Vector2(o.x,o.z))
		var col=TEAM[i%6]
		b.box(o+turn*Vector3(0.,3.4,-1.),Vector3(each,6.8,9.),WHITE,turn)
		b.box(o+turn*Vector3(0.,1.9,3.52),Vector3(each-1.2,3.6,.1),Color("2a2f38"),turn)
		Kit.glow(b,o+turn*Vector3(0.,3.4,3.6),Vector3(each-1.6,.18,.1),Color("f4f8ff"),turn,.8)
		b.box(o+turn*Vector3(0.,4.1,3.7),Vector3(each-.4,.7,.4),col,turn)
		Kit.words(b,["01","07","11","18","24","33","46","52","88"][i],o+turn*Vector3(0.,4.1,3.92),.5,WHITE,turn,.5)
		b.box(o+turn*Vector3(0.,4.8,4.4),Vector3(each,.2,2.2),WHITE*.92,turn)
		for k in 4:b.box(o+turn*Vector3(-each*.4+k*each*.266,5.3,5.4),Vector3(.08,.9,.08),Kit.STEEL,turn)
		b.box(o+turn*Vector3(0.,5.75,5.4),Vector3(each,.08,.1),Kit.STEEL,turn)
		b.box(o+turn*Vector3(0.,5.9,3.55),Vector3(each-.8,1.5,.1),Color("35505e"),turn)
		b.box(o+turn*Vector3(0.,7.,.4),Vector3(each+.02,.3,12.),col if i%2==0 else WHITE,turn)
		# Garajın önünde araba, lastikler, takım.
		var g=o+turn*Vector3(rng.randf_range(-1.,1.),.02,6.)
		if i%2==0:Kit.car(b,g,turn*Basis(Vector3.UP,PI*.5),col,rng)
		else:
			for k in 6:b.rod(g+turn*Vector3(-1.6+(k%3)*.8,.42*int(k/3.),0.),g+turn*Vector3(-1.6+(k%3)*.8,.4+.42*int(k/3.),0.),.36,Color("26252a"),8)
		for k in 3:c.person(o+turn*Vector3(rng.randf_range(-3.,3.),.02,rng.randf_range(4.6,7.6)),turn)
		for k in 4:c.person(o+turn*Vector3(-3.+k*2.,4.9,4.8),turn)
		c.busy.append([Vector2(o.x,o.z),7.6])
		# Pit duvarı ve gölgelikler.
		var p=t.origin+frame*Vector3((i-(n-1)*.5)*each,0.,away+2.)
		b.box(p+Vector3.UP*.5,Vector3(each,.9,.3),WHITE if i%2==0 else TEAM[i%6],turn)
		if i%3==1:
			b.box(p+turn*Vector3(0.,2.3,-.6),Vector3(3.4,.14,2.),col,turn)
			for s in [-1.,1.]:b.box(p+turn*Vector3(s*1.6,1.2,-1.2),Vector3(.1,2.2,.1),Kit.DARK,turn)
			Kit.glow(b,p+turn*Vector3(0.,1.5,-1.2),Vector3(2.4,.7,.08),Color("6fc8ff"),turn,.7)
		c.busy.append([Vector2(p.x,p.z),3.])
	# Yarış kontrol kulesi, uçta.
	var o=t.origin+frame*Vector3((n*.5+.75)*each,0.,away+10.)
	o.y=L.y(Vector2(o.x,o.z))
	var b=c.at(Vector2(o.x,o.z))
	b.box(o+Vector3.UP*5.5,Vector3(4.6,11.,4.6),WHITE*.95,turn)
	for k in 3:
		b.box(o+Vector3.UP*(8.6+k*2.3),Vector3(8.-k*.7,1.7,7.-k*.6),Color("3f6474"),turn)
		b.box(o+Vector3.UP*(9.6+k*2.3),Vector3(8.6-k*.7,.4,7.6-k*.6),WHITE,turn)
	Kit.words(b,"BRIARCREST",o+turn*Vector3(0.,6.4,2.34),.66,TEAM[0],turn,.6)
	b.rod(o+Vector3.UP*14.6,o+Vector3.UP*17.4,.1,Kit.STEEL,5)
	c.busy.append([Vector2(o.x,o.z),5.4])

# Damlı ana tribün; kuzeyde yüzü, güneyde sırtı görünür.
static func stand(c,q:Rect2,room:float,k:int):
	var rng=c.rng
	var track=c.track
	var p=q.get_center()
	var b=c.at(p)
	var o=c.pad(q)
	var near=track.pts[maxi(0,track.nearest(p))]
	var s=1. if near.y>p.y else -1.
	var wide=q.size.x-1.6
	var rows=mini(8,int((room-1.4)/.8))
	var from=s*(q.size.y*.5-1.)
	var seat=TEAM[k%6]
	for r in rows:
		var h=1.+.72*r
		var z=from-s*r*1.25
		b.box(o+Vector3(0.,h*.5-.6,z),Vector3(wide,h+1.2,1.25),Color("b9b6ad")*(1. if r%2==0 else .95))
		for e in 3:b.box(o+Vector3((e-1)*wide/3.,h+.14,z-s*.3),Vector3(wide/3.-1.,.26,.46),seat if e!=1 else WHITE)
		var x=-wide*.5+.6
		while x<wide*.5-.4:
			if absf(fposmod(x+wide*.5,wide/3.)-.2)>.7 and rng.randf()<.56:Stadium.fan(b,o+Vector3(x,h,z+s*.1),rng,Vector3(0.,0.,s))
			x+=rng.randf_range(.8,1.3)
	b.box(o+Vector3(0.,.6,from+s*.75),Vector3(wide,1.2,.2),seat)
	if s>0.:Kit.words(b,["APEX RACING","TURN ONE","SIDEWAYS CUP","GRAND PRIX"][k%4],o+Vector3(0.,.62,from+.88),.7,WHITE,Basis.IDENTITY,.4)
	var back=o+Vector3(0.,0.,from-s*(rows*1.25-.1))
	var high=1.+.72*rows
	b.box(back+Vector3.UP*high*.5,Vector3(wide,high+.8,.3),Color("5d666f"))
	if rows>=5 and room>high+3.6:
		# Dam: direkler, eğik beyaz yelkenler.
		for i in 6:
			var x=-wide*.5+wide*i/5.
			b.rod(back+Vector3(x,0.,-s*.3),back+Vector3(x,high+3.2,-s*.3),.16,Kit.STEEL,6)
			b.rod(back+Vector3(x,high+3.2,-s*.3),back+Vector3(x,high+2.4,s*6.),.09,Kit.STEEL,5)
		for i in 5:
			var x=-wide*.5+wide*(i+.5)/5.
			var a=wide*.1
			b.quad(back+Vector3(x-a,high+2.6,-s*1.),back+Vector3(x,high+3.7,-s*1.),back+Vector3(x,high+3.,s*6.6),back+Vector3(x-a,high+2.2,s*6.6),WHITE)
			b.quad(back+Vector3(x,high+3.7,-s*1.),back+Vector3(x+a,high+2.6,-s*1.),back+Vector3(x+a,high+2.2,s*6.6),back+Vector3(x,high+3.,s*6.6),WHITE*.93)
	for i in 3:c.flag(back+Vector3(-wide*.4+i*wide*.4,0.,-s*.8),minf(room-.4,high+(5.2 if rows>=5 else 2.)),TEAM[(k+i)%6])

# Yolun üstünden geçen reklamlı yaya köprüsü.
static func footbridge(c):
	var track=c.track
	var best=-1.
	var m=track.length*.35
	while m<track.length*.95:
		if absf(track.bend_at(m))<.004 and absf(track.bend_at(m-12.))<.006 and absf(track.bend_at(m+12.))<.006 and absf(track.heading(m).x)>.8:
			best=m
			break
		m+=4.
	if best<0.:return
	var t=c.spot(best,0.)
	var w=track.wall_at(best)+1.6
	var b=c.batch()
	for s in [-1.,1.]:
		var p=t.origin+t.basis.z*s*(w+.6)
		b.box(p+Vector3.UP*2.9,Vector3(3.4,5.8,1.6),WHITE*.94,t.basis)
		for i in 9:b.box(p+t.basis*Vector3(2.4+i*.55,5.4-i*.62,0.),Vector3(.6,.2,1.5),Color("9a9a96"),t.basis)
		c.busy.append([track.place(best,s*(w+.6)),4.])
	b.box(t.origin+Vector3.UP*6.,Vector3(2.8,.4,w*2.+2.),WHITE*.9,t.basis)
	for x in [-1.,1.]:
		b.box(t.origin+t.basis.x*x*1.45+Vector3.UP*6.8,Vector3(.16,1.7,w*2.+2.),TEAM[2],t.basis)
		b.box(t.origin+t.basis.x*x*1.55+Vector3.UP*6.8,Vector3(.06,.5,w*2.+2.),Color("23262c"),t.basis)
	c.light(t.origin+Vector3.UP*5.)
	b.put(c,c.objects)

# Sıralama kulesi: üst üste ışıklı numaralar.
static func pylon(c,q:Rect2,high:float,k:int):
	var b=c.at(q.get_center())
	var o=L.xyz(q.get_center())
	b.box(o+Vector3.UP*.5,Vector3(6.,1.2,4.),Color("8b8b88"))
	b.box(o+Vector3.UP*high*.5,Vector3(3.4,high-1.,1.2),Color("20242b"))
	var n=int((high-4.)/1.3)
	for i in n:
		var y=high-2.8-i*1.3
		b.box(o+Vector3(0.,y,.62),Vector3(3.,1.1,.08),Color("12151a"))
		Kit.words(b,str((i*7+k*3+4)%90+10),o+Vector3(.5,y,.7),.8,Color("ffd23f"),Basis.IDENTITY,.95)
		b.box(o+Vector3(-1.05,y,.7),Vector3(.6,.8,.06),TEAM[(i+k)%6])
	b.box(o+Vector3.UP*(high-.9),Vector3(4.2,1.4,1.5),TEAM[0])
	Kit.words(b,"APEX",o+Vector3(0.,high-.9,.8),.84,WHITE,Basis.IDENTITY,.7)

# Seyirci otoparkı.
static func parking(c,q:Rect2,k:int):
	var rng=c.rng
	var b=c.at(q.get_center())
	b.box(L.xyz(q.get_center(),-.02),Vector3(q.size.x-.8,.1,q.size.y-.8),Color("6d6f74"))
	var n=int((q.size.x-2.)/2.9)
	for r in 2:
		for i in n:
			if rng.randf()<.16:continue
			Kit.car(b,L.xyz(q.position+Vector2(2.2+i*2.9,3.4+r*6.6),.04),Basis(Vector3.UP,PI*(.5 if (i+r+k)%3!=0 else -.5)),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)

static func tents(c,q:Rect2,k:int):
	var b=c.at(q.get_center())
	for i in 2:
		var o=L.xyz(q.position+Vector2(3.4+i*6.,4.))
		Kit.tent(b,o,Basis.IDENTITY,Vector3(4.6,2.4,4.),TEAM[(k+i)%6])
		b.box(o+Vector3(0.,.5,.6),Vector3(3.,1.,.8),WHITE)
		for j in 3:c.person(o+Vector3(-1.2+j*1.2,0.,2.4),Basis.IDENTITY)
