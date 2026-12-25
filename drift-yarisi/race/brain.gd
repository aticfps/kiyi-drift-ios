extends RefCounted
# Bir rakibin sürüşü: ileride bir noktaya bakar, viraja göre hız seçer, keskin virajlara el
# freniyle yan girer ve açıyı direksiyonla tutar. Arabanın aynı kumandalarını kullanır.
const L=preload("res://world/land.gd")
var gas:=0.
var steer:=0.
var brake:=false
var turbo:=false
# Yolun neresinden gitmeyi sever, metre; ne kadar iyi 0..1.
var lane:=0.
var skill:=.5
# Yanındakinden kaçmak için şimdilik kaydığı yer.
var dodge:=0.
var yank:=0.
# Her virajı yan geçmeye çalışır: menüdeki gösteri ve ölçümler için.
var wild:=false
# Hava ne kadar uzağı gösteriyor, 0..1 (race/sky.gd).
var sight:=1.
var rest:=0.
# Yolun sonuna kaç metre kala durur.
var halt:=0.
var stuck:=0.
var backing:=0.
var rng:=RandomNumberGenerator.new()

func setup(seed_:int,level:float,side:float):
	rng.seed=seed_
	skill=level
	lane=side

func think(dt:float,sim):
	var t=L.track
	var road=L.road_at(sim.p)
	var along=road[3]
	var speed=sim.v.length()
	# Yerden tutuş: karda ve toprakta viraja daha yavaş girer.
	var hold=lerpf(1.,.62,sim.frost)*L.GROUND[t.data.kind].x/1.25 if sim.frost<.5 else .62
	# Islak, buzlu ve dolu yolda daha da yavaş; önünü göremeyen de.
	hold*=lerpf(sim.slick,1.,sim.frost)
	var far=6.+speed*.52
	var bend=0.
	for k in 4:bend+=t.bend_at(along+far*(.3+.35*k))*.25
	# İçeriden keser.
	var line=clampf(lane+dodge+clampf(bend*46.,-2.4,2.4),-road[10]+1.5,road[10]-1.5)
	var aim=t.place(along+far,line)
	var to=aim-sim.p
	var f=Vector2.UP.rotated(sim.yaw)
	var travel=sim.v.normalized() if speed>3. else f
	# Önündeki yolun izin verdiği hız.
	var allowed=99.
	for k in 7:
		var d=k*6.
		var b=absf(t.bend_at(along+d))
		if b<.008:continue
		var corner=sqrt((10.8+3.4*skill)*hold/b)
		allowed=minf(allowed,sqrt(corner*corner+2.*(7.5*hold)*maxf(0.,d-3.)))
	allowed*=lerpf(.86,1.,sight)
	# Ucu açık yolda bitişten sonra durur; herkes başka yerde.
	if t.open_:allowed=minf(allowed,sqrt(9.*maxf(0.,t.last-20.-halt-along)))
	gas=1. if speed<allowed else (-.55 if speed>allowed+2.2 and sim.slide<.5 else 0.)
	yank=maxf(0.,yank-dt)
	rest=maxf(0.,rest-dt)
	var sharp=absf(bend)
	if sim.slide>.5:
		var way=signf(sim.angle)
		# Yolun ileriki noktaya varmak için ne kadar bükülmesi gerektiği: o kadar içe kırar.
		var need=2.*speed*speed*sin(travel.angle_to(to))/maxf(to.length(),4.)*way/(14.*hold)
		# Dışa savruluyorsa biraz daha.
		var out=-road[7]*way
		steer=clampf(need*1.1+.08*maxf(0.,out-1.5),-1.,1.)*way
		if gas<0.:gas=0.
		gas=maxf(gas,.35)
		# Viraj bitiyorsa ters kırıp toplar.
		if sharp<.014 and need<.25 or not wild and need<.05:steer=-way if absf(sim.angle)>.2 else 0.
	else:
		steer=clampf(f.angle_to(to)*2.4,-1.,1.)
		if sharp>(.024 if wild else .03) and speed>9.5 and rest<=0. and absf(t.bend_at(along+2.))>.012 and t.bend_at(along+2.)*bend>0. and speed<allowed+1.5:
			# Virajların bir bölümünü yan geçer, gerisini tutunarak.
			if wild or rng.randf()<.45:yank=.3
			rest=1. if wild else 2.6
	if sim.slide>.35:yank=0.
	brake=yank>0.
	if brake:
		steer=signf(bend)
		gas=1.
	turbo=allowed>20. and sharp<.01 and absf(t.bend_at(along+30.))<.01 and speed>12.
	# Duvara dayandıysa geri çekilir.
	if allowed<1.:
		gas=0. if speed<1. else -1.
		turbo=false
		return
	stuck=stuck+dt if speed<1.4 else 0.
	if stuck>1.2:
		backing=1.1
		stuck=0.
	if backing>0.:
		backing-=dt
		gas=-1.
		steer=-clampf(f.angle_to(to)*2.,-1.,1.)
		brake=false
