extends RefCounted
## Separate a chassis from its unsprung axles. Decorations stay attached to
## the visible body, while each tyre rolls the distance of its own turn.
const Paint=preload("res://scripts/lakeside_art.gd")
const Motor=preload("res://scripts/motor28.gd")
const Part=preload("res://scripts/machine_art.gd")
static var glow_mesh:PlaneMesh
static var beam_mesh:Mesh
const WHITE:=Color("#fff6c1")
var tyres:Array=[]
var body:MeshInstance3D
var suspension:=0.
var steering:=0.
var previous:=Vector3.INF
var ride_phase:=0.
var headlamps:Node3D
var tractor:=false

static func lamps(parent:Node3D,separation:float,height:float,nose:float)->Node3D:
	if not glow_mesh:
		glow_mesh=PlaneMesh.new()
		glow_mesh.size=Vector2(1.38,3.98)
		var spot:=ShaderMaterial.new()
		spot.shader=preload("res://shaders/lantern_pool.gdshader")
		glow_mesh.material=spot
		var art:=Part.new()
		art.orb(Vector3.ZERO,.219,.209,.104,WHITE)
		var ink:=StandardMaterial3D.new()
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_color=WHITE
		ink.emission_enabled=true
		ink.emission_energy_multiplier=1.44
		ink.emission=Color("#ffdd86")
		beam_mesh=art.finish()
		beam_mesh.surface_set_material(0,ink)
	var pair:=Node3D.new()
	pair.name="Headlamps"
	parent.add_child(pair)
	for s in [-1,1]:
		var spot:=Part.instance(pair,glow_mesh,Vector3(separation*s,.098,nose+1.41))
		spot.rotation.y=.097*s
		spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var lamp:=Part.instance(pair,beam_mesh,Vector3(separation*s,height,nose))
		lamp.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pair.hide()
	return pair

func attach(chassis:MeshInstance3D,kind:int)->void:
	body=chassis
	tractor=kind==1
	tyres.clear()
	previous=Vector3.INF
	steering=0.
	ride_phase=0.
	suspension=0.
	for axle in [-1,1]:
		var r:=.378 if not tractor else (.277 if axle>0 else .414)
		for s in [-1,1]:
			var knuckle:=Node3D.new()
			body.add_child(knuckle)
			knuckle.position=Vector3(.774*s,r,.902*axle)
			if tractor:knuckle.position=Vector3(.49*s,r,.845) if axle>0 else Vector3(.614*s,r,-.23)
			var rim:=Part.instance(knuckle,Motor.part(12,8) if tractor else Motor.rim(false))
			if tractor:rim.scale=Vector3.ONE*2.*r
			tyres.append({"axis":knuckle,"front":axle>0,"wheel":rim,"size":r,"side":s})
	headlamps=lamps(body,.366,.865,1.289) if tractor else lamps(body,.594,.783,1.517)

func update(dt:float,wheel_angle:float,lights:bool,calm:bool)->void:
	if not is_instance_valid(body):return
	var ground:=body.position*Vector3(1.,0.,1.)
	var ds:=0. if not previous.is_finite() else ground.distance_to(previous)/body.scale.x
	previous=ground
	# On a road loop, a wrap to the next lap is not tyre travel.
	if ds>2. or calm:ds=0.
	ride_phase=fmod(ride_phase+ds*1.83,TAU)
	steering=0. if calm else lerpf(steering,wheel_angle,1.-exp(-dt*12.))
	var amplitude:=clampf(ds/maxf(dt,.001)*.17,0.,1.)
	suspension=0. if calm else lerpf(suspension,amplitude*(.044*sin(ride_phase)+.019*sin(ride_phase*3.)),1.-exp(-dt*13.))
	body.position.y+=suspension
	body.rotation.z=steering*-.21
	body.rotation.x=.021*amplitude*cos(ride_phase)
	headlamps.visible=lights
	for wheel in tyres:
		var axle:Node3D=wheel.axis
		var radius:float=wheel.size
		var k:float=wheel.side
		var angle:=steering*1.58
		# Inner wheel steers more and turns a shorter arc.
		axle.rotation.y=atan(tan(angle)/(1.-k*.42*tan(angle))) if wheel.front else 0.
		axle.position.y=radius-suspension+body.rotation.x*axle.position.z-body.rotation.z*axle.position.x
		var rim:MeshInstance3D=wheel.wheel
		rim.rotation.x=fposmod(rim.rotation.x+ds*(1.-k*.42*tan(angle))/radius,TAU)
