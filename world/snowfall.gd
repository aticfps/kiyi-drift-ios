extends MultiMeshInstance3D
# Falling snow drawn in the 3D view, so the pixel filter and palette treat it
# like the rest of the scene. Positions are computed in world/snowfall.gdshader.
const FLAKES:=3200
var clock:=0.
var gust:=0.
var drift:=Vector2.ZERO
var material:=ShaderMaterial.new()

func _ready():
	material.shader=preload("res://world/snowfall.gdshader")
	var quad=QuadMesh.new()
	quad.size=Vector2(2.,2.)
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.mesh=quad
	multimesh.instance_count=FLAKES
	for i in FLAKES:multimesh.set_instance_transform(i,Transform3D.IDENTITY)
	multimesh.visible_instance_count=0
	material_override=material
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Flakes are placed by the shader anywhere around the view.
	custom_aabb=AABB(Vector3(-1e5,-1e5,-1e5),Vector3(2e5,2e5,2e5))

# amount: 0 no snow, 1 full snowfall. Wind slowly swings and gusts.
func tick(dt:float,center:Vector3,amount:float,daylight:Vector3,lamp:Vector3,heading:Vector2):
	clock+=dt
	gust=.5+.5*sin(clock*.21)*sin(clock*.053+1.3)
	drift+=Vector2(.6+1.9*gust,.35*sin(clock*.11))*dt
	var count=int(FLAKES*clampf(amount,0.,1.))
	multimesh.visible_instance_count=count
	visible=count>0
	if not visible:return
	material.set_shader_parameter("center",center)
	material.set_shader_parameter("clock",clock)
	material.set_shader_parameter("drift",drift)
	material.set_shader_parameter("daylight",daylight)
	material.set_shader_parameter("lamp",lamp)
	material.set_shader_parameter("heading",heading)
