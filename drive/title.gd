extends RefCounted
# The menu: five plain lines over the living scene of drive/stage.gd, and the pages behind
# them. No boxes and no colours; what a finger lies on grows bright. Drawn on drive/touch.gd.
const Tale=preload("res://life/tale.gd")
const LEFT:=64.
const STEP:=40.
const HIGH:=38.
const WIDE:=300.
const LOGO:=preload("res://art/logo.png")
const PALE:=Color("d8d3c6")
const FAINT:=Color("8d9696")
const EMBER:=Color("c8553c")
var hud
var thin:Font
# "" the menu itself, "modes", "tune", "names"
var page:=""
var held:=-1
# Comes out of the dark.
var shown:=0.
var turned:=0.
var scroll:=0.

func setup(to):
	hud=to
	var f=FontVariation.new()
	f.base_font=ThemeDB.fallback_font
	f.variation_embolden=-.35
	f.spacing_glyph=0
	thin=f

func open():
	page=""
	held=-1
	turned=0.

func go(to:String):
	page=to
	held=-1
	turned=0.
	scroll=0.
	hud.queue_redraw()

# [what, words]
func lines()->Array:
	var g=hud.game
	match page:
		"modes":return [["free",Tale.say("menu.free")],["snow",Tale.say("menu.snow")],["creative",Tale.say("menu.creative")],["worlds",Tale.say("menu.worlds")]]
		"tune":return [["sound",Tale.say("menu.sound")],["music",Tale.say("menu.music")],["gore",Tale.say("menu.gore")],["film",Tale.say("menu.film")],["names",Tale.say("menu.names")]]
		"names":return []
	var out=[]
	if hud.waiting!="":out.append(["life",Tale.say("menu.go_on")])
	return out+[["new",Tale.say("menu.new")],["before",Tale.say("menu.before")],["modes",Tale.say("menu.modes")],["feats",Tale.say("menu.feats")],["tune",Tale.say("menu.tune")]]

func is_on(what:String)->bool:
	var g=hud.game
	return {"sound":g.sound,"music":g.score.wanted}.get(what,false)

func first()->float:
	return hud.size.y-26.-STEP*(lines().size()+(1. if page!="" else 0.))

func rect(i:int)->Rect2:
	return Rect2(LEFT-14.,first()+i*STEP,WIDE,HIGH)

func back_box()->Rect2:
	return Rect2(LEFT-14.,hud.size.y-26.-STEP,WIDE*.6,HIGH)

func over(p:Vector2)->int:
	for i in lines().size():if rect(i).has_point(p):return i
	return 100 if page!="" and back_box().has_point(p) else -1

# What a finger that comes down does: a word for the game, or "" when it stays in here.
func at(p:Vector2)->String:
	var i=over(p)
	if i==100:
		back()
		return ""
	if i<0:return ""
	var what=lines()[i][0]
	match what:
		"new":return "maker_new"
		"modes","tune","names":
			go(what)
			return ""
	return what

# The credits are reached from the settings, and lead back there.
func back():go("tune" if page=="names" else "")

func strike(e:InputEventKey):
	if e.keycode==KEY_ESCAPE and page!="":back()
	elif e.keycode in [KEY_ENTER,KEY_KP_ENTER] and page=="":hud.action.emit("life" if hud.waiting!="" else "maker_new")

func tick(dt:float):
	shown=minf(1.,shown+dt*.8)
	turned=minf(1.,turned+dt*4.)
	if page=="names":scroll+=dt*14.

# --- Drawing ----------------------------------------------------------------------------

func draw():
	shade()
	lamp()
	var k=smoothstep(0.,1.,shown)
	if page=="names":
		names(k)
	else:
		hud.draw_texture_rect(LOGO,Rect2(LEFT-6.,26.,322.,112.7),false,Color(1.,1.,1.,k))
	var t=smoothstep(0.,1.,turned)
	var all=lines()
	for i in all.size():
		var r=rect(i)
		var what=all[i][0]
		var col=PALE if i>0 or page!="" else Color.WHITE
		var x=r.position.x+14.
		var y=r.position.y+26.
		spaced(Vector2(x,y),all[i][1],17,Color(col,k*t))
		if what=="gore":
			quiet(Vector2(LEFT+224.,y-1.),Tale.say(["menu.off","menu.little","menu.full"][hud.game.gore]),13,Color(PALE if hud.game.gore>0 else FAINT,k*t))
			hud.draw_rect(Rect2(LEFT+208.,y-9.,7.,7.),Color(EMBER if hud.game.gore>0 else FAINT,[.4,.65,1.][hud.game.gore]*k*t))
		elif what=="life":
			quiet(Vector2(x+width(all[i][1],17)+16.,y-1.),hud.waiting,12,Color(FAINT,k*t))
		elif what=="before":
			quiet(Vector2(x+width(all[i][1],17)+16.,y-1.),hud.game.once.waiting(),12,Color(FAINT,k*t))
		elif what=="feats":
			quiet(Vector2(x+width(all[i][1],17)+16.,y-1.),"%d / %d"%[hud.feats.count(),hud.feats.ALL.size()],12,Color(FAINT,k*t))
		elif what in ["sound","music"]:
			var yes=is_on(what)
			quiet(Vector2(LEFT+224.,y-1.),Tale.say("menu.on" if yes else "menu.off"),13,Color(PALE if yes else FAINT,k*t))
			hud.draw_rect(Rect2(LEFT+208.,y-9.,7.,7.),Color(EMBER if yes else FAINT,(1. if yes else .4)*k*t))
	if page!="":
		var r=back_box()
		var c=r.position+Vector2(18.,20.)
		hud.pen.path(PackedVector2Array([c+Vector2(3.,-5.5),c+Vector2(-3.,0.),c+Vector2(3.,5.5)]),Color(FAINT,k*t),1.8,true)
		spaced(r.position+Vector2(32.,25.),Tale.say("menu.back"),14,Color(FAINT,k*t))
	if shown<1.:hud.draw_rect(hud.whole(),Color(0.,0.,0.,1.-k))

# Dark enough on the left for the words, and a little all around.
func shade():
	var h=hud.size.y
	var view=hud.whole()
	var x0=view.position.x
	for i in 16:
		var a=.80*(1.-smoothstep(0.,1.,i/16.))
		var b=.80*(1.-smoothstep(0.,1.,(i+1)/16.))
		var w=30.
		hud.draw_polygon(PackedVector2Array([Vector2(x0+i*w,0),Vector2(x0+(i+1)*w,0),Vector2(x0+(i+1)*w,h),Vector2(x0+i*w,h)]),PackedColorArray([Color(.012,.02,.026,a),Color(.012,.02,.026,b),Color(.012,.02,.026,b),Color(.012,.02,.026,a)]))
	var x1=view.end.x
	hud.draw_polygon(PackedVector2Array([Vector2(x0,h-90.),Vector2(x1,h-90.),Vector2(x1,h),Vector2(x0,h)]),PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,.5),Color(0,0,0,.5)]))
	hud.draw_polygon(PackedVector2Array([Vector2(x0,0),Vector2(x1,0),Vector2(x1,70.),Vector2(x0,70.)]),PackedColorArray([Color(0,0,0,.42),Color(0,0,0,.42),Color(0,0,0,0),Color(0,0,0,0)]))

# The red lamp on the mast and its light in the mist.
func lamp():
	var s=hud.game.stage
	if not s.on:return
	var p=hud.spot(s.top)
	var a=s.beacon()
	for q in [[74.,.10],[30.,.22],[9.,.65]]:
		hud.draw_texture_rect(hud.FLAKE,Rect2(p-Vector2(q[0],q[0]),Vector2(q[0],q[0])*2.),false,Color(1.,.17,.1,q[1]*a))
	var d=hud.size.y/300.
	hud.draw_rect(Rect2(p-Vector2(d,d),Vector2(d,d)*2.),Color(1.,.45+.3*a,.35+.25*a,.35+.65*a))

func quiet(p:Vector2,t:String,px:int,col:Color):
	hud.draw_string(thin,p,t,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func width(t:String,px:int)->float:
	var all=-2.2
	for c in t:all+=thin.get_string_size(c,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+2.2
	return all

# Set a little apart, as on the title.
func spaced(p:Vector2,t:String,px:int,col:Color):
	for k in t.length():
		hud.draw_string(thin,p,t[k],HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)
		p.x+=thin.get_string_size(t[k],HORIZONTAL_ALIGNMENT_LEFT,-1,px).x+2.2

func names(k:float):
	var rows=Tale.get_("credits")
	var top=34.
	var floor_=hud.size.y-92.
	var total=0.
	for r in rows:total+=26. if r[0]=="head" else 20.
	var y=floor_-10.-fposmod(scroll+floor_-top-60.,total+floor_-top)
	for r in rows:
		var head=r[0]=="head"
		y+=26. if head else 20.
		var a=smoothstep(top-6.,top+26.,y)*(1.-smoothstep(floor_-26.,floor_,y))
		if a>0. and r[1]!="":quiet(Vector2(LEFT,y),r[1],12 if head else 15,Color(EMBER.lerp(PALE,.25) if head else PALE,a*k))
