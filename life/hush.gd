extends RefCounted
# How far he is heard, and what swallows it. Rain, gusts, a stream, an engine and a helicopter
# drown his noise all the time they are there; thunder does for a few seconds, and those are
# the moment to run. On a night without wind the least step carries. Shown as a voice that
# grows and shrinks beside the map.
const L=preload("res://world/land.gd")
# Seconds a clap covers him, after it was heard.
const ROLLS:=4.2
const PALE:=Color("d9d4c6")
const AMBER:=Color("e59b3a")
const EMBER:=Color("d9483b")
const NAMES:={"thunder":"gök gürlüyor","heli":"helikopter","rain":"yağmur","wind":"rüzgâr","brook":"su sesi","still":"çıt yok"}
var life
var game
var clap:=0.
var power:=0.
var brook:=0.
var wait:=0.
# What it shows, following slowly.
var shown:=8.
var alpha:=0.
var clock:=0.
var stir:=0.
var near:=INF

func setup(to):
	life=to
	game=to.game

# A thunder has just been heard. far: metres.
func thunder(far:float):
	power=maxf(power if clap>0. else 0.,lerpf(.78,.35,clampf(far/3500.,0.,1.)))
	clap=ROLLS*lerpf(1.,.7,clampf(far/3500.,0.,1.))

# What covers him now: name -> share, 0..1.
func covers()->Dictionary:
	var w=game.weather
	var out={}
	var walls=.35 if life.house.inside else 1.
	if clap>0.:out.thunder=power*smoothstep(0.,1.3,clap)
	if w.rain>.1:out.rain=.45*w.rain*walls
	if w.gust>.15:out.wind=.38*minf(1.,w.gust)*walls
	if brook>.05:out.brook=brook
	if not life.events.heli.is_empty():out.heli=.8*(1.-smoothstep(40.,160.,life.events.heli.p.distance_to(life.here())))
	return out

# What is left of a noise, and more than all of it when nothing else stirs.
func through()->float:
	var left=1.
	var all=covers()
	for k in all:left*=1.-all[k]
	if all.is_empty() and game.night()>.6:left=1.3
	return left

func reach()->float:return life.wild.loudness()*.8

# The strongest of them, for the word beside it.
func word()->String:
	var all=covers()
	var best=""
	for k in all:if all[k]>.12 and (best=="" or all[k]>all[best]):best=k
	return best if best!="" else ("still" if all.is_empty() and game.night()>.6 else "")

func tick(dt:float):
	clock+=dt
	clap=maxf(0.,clap-dt)
	wait-=dt
	if wait<=0.:
		wait=.6
		var r=L.river(life.here())
		brook=.5*(1.-smoothstep(4.,30.,r))
	near=INF
	for z in life.undead.list:if z.mood!="down":near=minf(near,z.p.distance_to(life.here()))
	var now=reach()
	shown=lerpf(shown,now,1.-exp(-dt*(9. if now<shown else 14.)))
	# Only when it matters: keeping low, being loud, one of them about, or the moment itself.
	if life.low or near<34. or clap>0. or now>40.:stir=2.5
	stir-=dt
	alpha=move_toward(alpha,1. if stir>0. and life.over=="" and not life.body.asleep and not life.driving() else 0.,dt*3.)

func colour()->Color:
	return EMBER if near<shown else (AMBER if near<shown*1.6 else PALE)

const PLACE:=Rect2(150.,98.,126.,40.)
# Counts how often the gauge was drawn (drive/touch.gd).
var asked:=0
func draw(hud):
	if alpha<=.01 or hud.looks.set_.ear==0:return
	asked+=1
	var col=colour()
	var r=PLACE
	hud.frame(r,Color(.018,.038,.048,.62*alpha),Color(1.,1.,1.,.1*alpha),8)
	hud.label(Vector2(r.end.x-40.,r.position.y+19.5),"%d m"%maxi(1,roundi(shown)),12,Color(col,alpha))
	var w=word()
	hud.draw_string(hud.title.thin,Vector2(r.position.x+9.,r.end.y-6.),NAMES.get(w,"duyulma"),HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(Color("8fc4ff") if w=="thunder" else Color("a9b0ac"),alpha))
	if clap>0.:hud.draw_rect(Rect2(r.position.x+6.,r.end.y-2.5,(r.size.x-12.)*clap/ROLLS,1.5),Color(Color("8fc4ff"),alpha))

# The voice itself, one line in one piece.
func wave(on:Control):
	var amp=lerpf(1.,11.,sqrt(clampf(shown/50.,0.,1.)))
	var pts=PackedVector2Array()
	var last:=Vector2.ZERO
	for k in 37:
		var u=k/36.
		var v=sin(k*2.3+clock*9.)*sin(k*.71-clock*5.3)*sin(u*PI)
		var q=PLACE.position+Vector2(9.+u*70.,15.+v*amp)
		if k>0:pts.append_array([last,q])
		last=q
	on.draw_multiline(pts,Color(colour(),alpha),1.5)
