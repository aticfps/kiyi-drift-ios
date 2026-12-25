extends RefCounted
# Drift puanı: açı ile hızdan birikir; uzadıkça katsayı büyür. Drift bitince kısa bir süre
# içinde yenisi başlarsa zincir sürer, yoksa puan kasaya girer. Sert çarpma zinciri siler.
const LINK:=1.5
var total:=0
var chain:=0.
var times:=1.
var since:=0.
var on:=false
var length:=0.
var best:=0
# Son olay ekranda: [yazı, renk sırası, kalan süre].
var news:=[]
var wall:=0.
var way:=0.
var bonus:=1.

func clear():
	total=0
	chain=0.
	times=1.
	since=0.
	on=false
	length=0.
	best=0
	news=[]

func say(text:String,tone:=0):news=[text,tone,1.5]

# close: gövdenin duvara uzaklığı, metre. Puan kasaya girdiyse kaç olduğu döner.
func tick(dt:float,sim,close:float)->int:
	if not news.is_empty():
		news[2]-=dt
		if news[2]<=0.:news=[]
	if sim.hit>4.5 and chain>0.:
		if chain*times>250.:say("ZİNCİR KOPTU",2)
		chain=0.
		times=1.
		on=false
		return 0
	var speed=sim.v.length()
	var was=on
	on=sim.slide>.5 and speed>6.
	if on:
		since=0.
		length+=dt
		chain+=dt*speed*rad_to_deg(minf(absf(sim.angle),1.1))*.14*bonus
		times=minf(5.,times+dt*.13)
		var turn=signf(sim.angle)
		if was and turn!=way or not was and chain>60. and turn!=way:
			times=minf(5.,times+.25)
			say("AKTARMA  +0.25x",1)
		way=turn
		wall=maxf(0.,wall-dt)
		if close<.75 and close>0. and speed>9. and wall<=0.:
			wall=1.6
			chain+=120.*bonus
			say("DUVAR DİBİ  +120",1)
	elif chain>0.:
		since+=dt
		if since>LINK:return bank()
	return 0

func bank()->int:
	var got=roundi(chain*times/10.)*10
	chain=0.
	times=1.
	length=0.
	since=0.
	on=false
	if got<=0:return 0
	total+=got
	best=maxi(best,got)
	say(["GÜZEL","HARİKA","MUHTEŞEM","EFSANE"][0 if got<1200 else (1 if got<3000 else (2 if got<6500 else 3))]+"  +%d"%got,0)
	return got
