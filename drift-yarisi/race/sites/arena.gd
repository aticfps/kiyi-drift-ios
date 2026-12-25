extends RefCounted
# Drift pisti: boyalı lastik duvarlar, projektörler, pit alanı, yarış kamyonları, büyük ekran.
const Kit=preload("res://world/kit.gd")
const L=preload("res://world/land.gd")

static func build(c):
	var rng=c.rng
	var track=c.track
	c.sponsors(15.,1.5,true,1.3)
	# Projektörler: ışık yola düşer.
	c.along_road(46.,3.,func(p,out,_i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,1.2):return
		c.light(Kit.mast(c.at(q),p,-out),Color(1.,.94,.8))
		c.busy.append([q,1.2]))
	# Pit: asfalt sahalar, çadırlar, arabalar, kamyonlar.
	var kind=[0]
	c.pack([[30.,18.],[20.,13.]],3.,2.,.8,func(q,room):
		var p=q.get_center()
		if track.beyond(p)>38. or room<2.2:return false
		var b=c.at(p)
		var o=c.pad(q)
		var s=q.size
		b.box(o-Vector3.UP*.9,Vector3(s.x,2.,s.y),Color("4a4d54"))
		b.box(o+Vector3(0.,.05,s.y*.5),Vector3(s.x+.3,.18,.3),Color("d8d3c4"))
		kind[0]+=1
		if room>5.6 and kind[0]%3!=0:
			var n=int(s.x/6.4)
			for i in n:
				var x=-s.x*.5+3.6+i*6.4
				var m=Kit.MAKERS[(kind[0]+i)%Kit.MAKERS.size()]
				Kit.tent(b,o+Vector3(x,.1,-s.y*.22),Basis.IDENTITY,Vector3(5.6,2.9,5.),m[1])
				Kit.car(b,o+Vector3(x,.1,-s.y*.2+(4.6 if i%2==0 else 0.)),Basis(Vector3.UP,-PI*.5+rng.randf_range(-.25,.25)),[Color("d9483b"),Color("e8b23a"),Color("2f8f8a"),Color("e6e2d8"),Color("5a4b9c"),Color("3f7fb0")][(kind[0]+i)%6],rng)
				# Lastik yığınları, takım dolabı.
				for k in 2:
					var w=o+Vector3(x+2.4,.1,-s.y*.4+k*.9)
					b.rod(w,w+Vector3.UP*1.1,.36,Color("28272b"),7)
				b.box(o+Vector3(x-2.3,.65,-s.y*.4),Vector3(.7,1.1,1.4),Color("b8322a"))
		else:
			for i in int(s.y/4.6):
				var m=Kit.MAKERS[(kind[0]*2+i)%Kit.MAKERS.size()]
				if room>4.4:Kit.truck(b,o+Vector3(rng.randf_range(-2.,2.),.1,-s.y*.5+2.6+i*4.6),Basis(Vector3.UP,PI if i%2==0 else 0.),m[2],m[1],m)
				else:
					for x in int(s.x/3.2):
						if rng.randf()<.7:Kit.car(b,o+Vector3(-s.x*.5+1.8+x*3.2,.1,-s.y*.5+2.6+i*4.9),Basis(Vector3.UP,PI*.5),Kit.COATS[rng.randi()%Kit.COATS.size()],rng)
		return true)
	# Dev ekran: başlangıç düzlüğünün karşısında.
	screen(c)
	# Yol kenarında bayrak direkleri.
	c.along_road(19.,1.9,func(p,_out,i):
		var q=Vector2(p.x,p.z)
		if not c.empty(q,.4) or not c.clear_of(q,4.):return
		var b=c.at(q)
		b.rod(p,p+Vector3.UP*4.4,.05,Color("c9ccce"),5)
		var had=b.tag
		b.tag=Vector2.ZERO
		b.quad(p+Vector3(.05,4.3,0.),p+Vector3(1.05,4.05,.2),p+Vector3(.95,1.5,.2),p+Vector3(.05,1.3,0.),[Color("1f8f8a"),Color("ff7a3a"),Color("f1ece0")][i%3])
		b.tag=had
		c.busy.append([q,.4]))

static func screen(c):
	for q in [Rect2(-70.,-20.,18.,5.),Rect2(20.,24.,18.,5.),Rect2(60.,-10.,18.,5.),Rect2(-110.,-34.,18.,5.),Rect2(-20.,26.,18.,5.)]:
		if not c.room(q,3.) or c.headroom(q)<8.5:continue
		c.take(q)
		var p=q.get_center()
		var o=L.xyz(p)
		var b=c.at(p)
		for s in [-1.,1.]:Kit.lattice(b,o+Vector3(s*7.,0.,0.),o+Vector3(s*7.,8.,0.),.8,Color("59626b"))
		var tip=Basis(Vector3.RIGHT,-.35)
		b.box(o+Vector3.UP*5.2,Vector3(15.,6.4,.5),Color("1c1f25"),tip)
		var n=Vector3(0.,5.2,0.)+tip.z*.3
		Kit.glow(b,o+n,Vector3(14.2,5.6,.04),Color("173b46"),tip,1.)
		Kit.words(b,"APEX",o+n+tip*Vector3(0.,.9,.05),2.2,Color("ffb33f"),tip,1.)
		Kit.words(b,"DRIFT SERIES",o+n+tip*Vector3(0.,-1.5,.05),1.1,Color("eafcff"),tip,1.)
		return
