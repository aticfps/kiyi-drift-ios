extends SubViewport
# Draws the round and slanted shapes of the HUD. Every such shape that is drawn directly is
# a mesh of its own, and on Apple's graphics chips some fifty of them took longer than a whole
# forest (tests/cost.gd). So whatever is drawn a third time in the same place is put on one
# sheet, white and in the very pixels it covers on the screen, and from then on only that
# piece of the sheet is laid down in its colour. What moves is drawn as before.
const SIDE:=2048
# Larger shapes are not worth their place on the sheet, in pixels.
const LARGEST:=470.
const GAP:=1
enum {CIRCLE,RING,ARC,LINE,PATH,FACE,SHADOW,FILL,RIM}
var hud
# Shape -> [where on the HUD, where on the sheet]; false for one that is too large.
var known:={}
# How often the others were seen.
var met:={}
# From the units of the HUD to pixels, and what pen.move() put in between.
var fine:=Transform2D.IDENTITY
var moved:=Transform2D.IDENTITY
var plain:=true
var tilted:=false
var board:RID
var wiper:RID
var wipe:ShaderMaterial
var cutting:=-1
var spot:=Vector2i.ZERO
var high:=0
var full:=false
var restarts:=0
# Draws everything directly, to compare.
var direct:=false

func setup(to):
	hud=to
	size=Vector2i(SIDE,SIDE)
	transparent_bg=true
	disable_3d=true
	gui_disable_input=true
	render_target_clear_mode=SubViewport.CLEAR_MODE_NEVER
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	hud.add_child(self)
	var canvas=find_world_2d().canvas
	wipe=ShaderMaterial.new()
	wipe.shader=preload("res://drive/wipe.gdshader")
	wiper=RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(wiper,canvas)
	RenderingServer.canvas_item_set_material(wiper,wipe.get_rid())
	board=RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(board,canvas)
	RenderingServer.canvas_item_set_draw_index(board,1)
	restart()

func _exit_tree():
	if wiper.is_valid():RenderingServer.free_rid(wiper)
	if board.is_valid():RenderingServer.free_rid(board)
	wiper=RID()
	board=RID()

# Before the HUD draws itself.
func begin():
	var now=hud.get_viewport().get_final_transform()*hud.get_global_transform_with_canvas()
	if full or not now.is_equal_approx(fine):
		fine=now
		restart()
	moved=Transform2D.IDENTITY
	plain=true
	tilted=false

func restart():
	known.clear()
	met.clear()
	spot=Vector2i.ZERO
	high=0
	full=false
	restarts+=1
	open(true)
	RenderingServer.canvas_item_add_rect(wiper,Rect2(0,0,SIDE,SIDE),Color.WHITE)

# The sheet keeps what is on it: each time only the new shapes are drawn. A frame can pass
# without being drawn (the app goes to the back, something else covers it), so what waits for
# the sheet is let go only once a picture has really been made since.
func open(anew:=false):
	render_target_update_mode=SubViewport.UPDATE_ONCE
	var shown=Engine.get_frames_drawn()
	if shown==cutting and not anew:return
	cutting=shown
	RenderingServer.canvas_item_clear(wiper)
	RenderingServer.canvas_item_clear(board)

# Whatever the graphics chip was given while the app went to the back may be lost.
func renew():
	full=true
	hud.queue_redraw()

# In place of draw_set_transform.
func move(at:=Vector2.ZERO,turn:=0.,size_:=Vector2.ONE):
	hud.draw_set_transform(at,turn,size_)
	moved=Transform2D(turn,size_,0.,at)
	plain=moved==Transform2D.IDENTITY
	tilted=turn!=0.

# --- Shapes -----------------------------------------------------------------------------

func circle(c:Vector2,r:float,col:Color,filled:=true,wide:=-1.,smooth:=true):
	if smooth and lay([CIRCLE if filled else RING,c,r,wide],Rect2(c,Vector2.ZERO).grow(r+maxf(wide,0.)),col):return
	hud.draw_circle(c,r,col,filled,wide,smooth)

func arc(c:Vector2,r:float,from:float,to:float,points:int,col:Color,wide:=-1.,smooth:=false):
	if smooth and lay([ARC,c,r,from,to,points,wide],Rect2(c,Vector2.ZERO).grow(r+maxf(wide,1.)),col):return
	hud.draw_arc(c,r,from,to,points,col,wide,smooth)

func line(a:Vector2,b:Vector2,col:Color,wide:=-1.,smooth:=false):
	if smooth:
		if lay([LINE,a,b,wide],Rect2(a,Vector2.ZERO).expand(b).grow(maxf(wide,1.)),col):return
	elif wide>0. and (a.x==b.x or a.y==b.y):
		# A level or upright one is just a box.
		var side=(b-a).normalized().orthogonal().abs()*wide*.5
		hud.draw_rect(Rect2(a.min(b)-side,(b-a).abs()+side*2.),col)
		return
	hud.draw_line(a,b,col,wide,smooth)

func path(pts:PackedVector2Array,col:Color,wide:=-1.,smooth:=false):
	if smooth and lay([PATH,pts,wide],around(pts).grow(maxf(wide,1.)*2.),col):return
	hud.draw_polyline(pts,col,wide,smooth)

func face(pts:PackedVector2Array,col:Color):
	if lay([FACE,pts],around(pts),col):return
	hud.draw_colored_polygon(pts,col)

# A box with round corners, a rim and a soft shadow, each in a colour of its own. `real`
# makes the style it is copied from.
func pane(rect:Rect2,col:Color,rim:Color,r:int,wide:int,real:Callable):
	var room=rect.grow(8.)
	var a=find([SHADOW,rect,r,wide],room)
	var b=find([FILL,rect,r,wide],room)
	var c=find([RIM,rect,r,wide],room)
	if a and b and c:
		put(a,Color(0.,.02,.04,.2*col.a))
		put(b,col)
		if rim.a>0.:put(c,rim)
		return
	hud.draw_style_box(real.call(),rect)

static func around(pts:PackedVector2Array)->Rect2:
	if pts.is_empty():return Rect2()
	var low=pts[0]
	var top=low
	for p in pts:
		low=low.min(p)
		top=top.max(p)
	return Rect2(low,top-low)

# --- The sheet --------------------------------------------------------------------------

func lay(key:Array,box:Rect2,col:Color)->bool:
	var e=find(key,box)
	if not e:return false
	put(e,col)
	return true

func put(e:Array,col:Color):
	hud.draw_texture_rect_region(get_texture(),e[0],e[1],col)

# Where it lies on the sheet, or something false.
func find(key:Array,box:Rect2):
	if tilted or direct:return false
	if not plain:key.append(moved)
	var e=known.get(key)
	if e!=null:return e
	var often=met.get(key,0)+1
	if often<3:
		if met.size()>900:met.clear()
		met[key]=often
		return false
	met.erase(key)
	return cut(key,box)

func cut(key:Array,box:Rect2):
	if full:return false
	var way=fine*moved
	var there=(way*box).grow(2.)
	var from=there.position.floor()
	var wide=(there.end.ceil()-from).max(Vector2.ONE)
	if wide.x>LARGEST or wide.y>LARGEST:
		known[key]=false
		return false
	var need=Vector2i(wide)
	if spot.x+need.x>SIDE:
		spot=Vector2i(0,spot.y+high+GAP)
		high=0
	if spot.y+need.y>SIDE:
		# Begin a new sheet with the next picture.
		full=true
		return false
	open()
	# Its own place is emptied first, whatever may be left there.
	RenderingServer.canvas_item_add_rect(wiper,Rect2(Vector2(spot),wide).grow(GAP),Color.WHITE)
	RenderingServer.canvas_item_add_set_transform(board,Transform2D(0.,Vector2(spot)-from)*way)
	trace(key)
	var e=[way.affine_inverse()*Rect2(from,wide),Rect2(Vector2(spot),wide)]
	spot.x+=need.x+GAP
	high=maxi(high,need.y)
	known[key]=e
	return e

# Draws a shape in white onto the sheet, the way the HUD itself would.
func trace(key:Array):
	var white=PackedColorArray([Color.WHITE])
	match key[0]:
		CIRCLE:RenderingServer.canvas_item_add_circle(board,key[1],key[2],Color.WHITE,true)
		RING:RenderingServer.canvas_item_add_polyline(board,bow(key[1],key[2],0.,TAU,64),white,key[3],true)
		ARC:RenderingServer.canvas_item_add_polyline(board,bow(key[1],key[2],key[3],key[4],key[5]),white,key[6],true)
		LINE:RenderingServer.canvas_item_add_line(board,key[1],key[2],Color.WHITE,key[3],true)
		PATH:RenderingServer.canvas_item_add_polyline(board,key[1],white,key[2],true)
		FACE:RenderingServer.canvas_item_add_polygon(board,key[1],white)
		_:
			var s=StyleBoxFlat.new()
			s.set_corner_radius_all(key[2])
			s.set_border_width_all(key[3])
			s.anti_aliasing_size=.6
			s.bg_color=Color(Color.WHITE,float(key[0]==FILL))
			s.border_color=Color(Color.WHITE,float(key[0]==RIM))
			if key[0]==SHADOW:
				s.shadow_color=Color.WHITE
				s.shadow_size=5
			s.draw(board,key[1])

static func bow(c:Vector2,r:float,from:float,to:float,points:int)->PackedVector2Array:
	var out=PackedVector2Array()
	for i in points:out.append(c+Vector2.from_angle(lerpf(from,to,i/float(points-1)))*r)
	return out
