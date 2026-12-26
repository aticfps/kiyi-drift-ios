extends SubViewport
# The light of a whole town on one small sheet: every street lamp and every lit window lays a
# soft pool on it, seen from above, and all lit shaders read it at one place (world/beams.gdshaderinc).
# So a hundred lamps cost the phone one look at a picture each dot. It is drawn anew only when a
# lamp changes, and not at all while the towns are dark, which is nearly always.
const SPAN:=112.
const DOTS:=160
# The sheet holds no more than 1; the shaders multiply by this.
const BRIGHT:=2.

class Sheet extends Node2D:
	# Each: [middle in dots, how wide in dots, colour].
	var pools=[]
	var soft:GradientTexture2D
	func _init():
		var g=Gradient.new()
		g.offsets=PackedFloat32Array([0.,.12,.3,.55,.8,1.])
		g.colors=PackedColorArray([Color(1,1,1),Color(.86,.86,.86),Color(.5,.5,.5),Color(.19,.19,.19),Color(.045,.045,.045),Color(0,0,0)])
		soft=GradientTexture2D.new()
		soft.gradient=g
		soft.fill=GradientTexture2D.FILL_RADIAL
		soft.fill_from=Vector2(.5,.5)
		soft.fill_to=Vector2(1.,.5)
		soft.width=64
		soft.height=64
		material=CanvasItemMaterial.new()
		material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	func _draw():
		for p in pools:draw_texture_rect(soft,Rect2(p[0]-Vector2.ONE*p[1],Vector2.ONE*p[1]*2.),false,p[2])

var sheet=Sheet.new()
var corner:=Vector2.ZERO
# For the shaders: corner, one over the span, and how bright; w is 0 in the dark.
var box:=Vector4.ZERO

func _init():
	size=Vector2i(DOTS,DOTS)
	disable_3d=true
	transparent_bg=false
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	render_target_clear_mode=SubViewport.CLEAR_MODE_ALWAYS
	gui_disable_input=true
	var back=ColorRect.new()
	back.color=Color.BLACK
	back.size=Vector2(DOTS,DOTS)
	add_child(back)
	add_child(sheet)

# pools: [place, radius in metres, colour] around p.
func lay(p:Vector2,pools:Array):
	var cell=SPAN/DOTS
	corner=((p-Vector2.ONE*SPAN*.5)/cell).floor()*cell
	box=Vector4(corner.x,corner.y,1./SPAN,BRIGHT)
	sheet.pools.clear()
	for q in pools:
		var at=(q[0]-corner)/cell
		var r=q[1]/cell
		if at.x>-r and at.y>-r and at.x<DOTS+r and at.y<DOTS+r:sheet.pools.append([at,r,q[2]])
	sheet.queue_redraw()
	render_target_update_mode=SubViewport.UPDATE_ONCE

func out():
	box=Vector4.ZERO
	render_target_update_mode=SubViewport.UPDATE_DISABLED
