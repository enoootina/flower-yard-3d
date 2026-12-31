extends Node3D
## Draw-only layer. All place references expire with the current district.
## The reusable particle batch is independent of the economic random stream.
const Room=preload("res://scripts/shop_rooms.gd")
const Ink=preload("res://scripts/procedural_meshes.gd")
const Slice=preload("res://shaders/shop_slice.gdshader")
const LIMIT:=144
const WARM:=Color("#fff6bd")
const WATER:=Color("#beeaf1")
const LEAVES:=[Color("#ec9234"),Color("#e46932"),Color("#ffc545")]
var g
var c
var shops:={}
var elapsed:=0.
var age:=0.
var tier:=1
var calm:=false
var rain:=false
var leaves:=false
var used:=0
var batch:=MultiMesh.new()
var light:=OmniLight3D.new()
var pane_material:=StandardMaterial3D.new()
var last_place:=-1
var target:Vector3
var serving:=0.
var activity:=-1

func setup(game)->void:
	g=game
	c=g.market.campaign
	name="Panorama"
	g.add_child(self)
	pane_material.vertex_color_use_as_albedo=true
	pane_material.vertex_color_is_srgb=true
	pane_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var art:=Ink.new()
	art.shape("petal",Vector3.ZERO,Vector3.ONE,Color.WHITE)
	batch.mesh=art.finish()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.instance_count=LIMIT
	batch.visible_instance_count=0
	var display:=MultiMeshInstance3D.new()
	display.multimesh=batch
	display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)
	add_child(light)
	light.light_color=Color("#ffb458")
	light.light_energy=2.28
	light.omni_range=3.09
	light.shadow_enabled=false
	light.hide()

func attach(front:MeshInstance3D,key:int)->void:
	var id:=front.get_instance_id()
	var panes:=Ink.instance(front,Room.asset_for(key,true))
	panes.material_override=pane_material
	panes.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panes.hide()
	shops[id]={"facade":front,"key":key,"glass":panes,"wait":0.,"phase":0.,"inside":null}
	front.tree_exiting.connect(forget.bind(id),CONNECT_ONE_SHOT)

func forget(id:int)->void:
	shops.erase(id)

func slice_material(interior:bool)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=Slice
	mat.set_shader_parameter("interior",interior)
	return mat

func peel(shop:Dictionary,dt:float)->void:
	var facade:MeshInstance3D=shop.facade
	var away:Vector3=g.player.global_position-facade.global_position
	var depth:=2.68 if shop.key<6 else 3.19
	var range_sq:=Vector2(away.x,away.z-depth).length_squared()
	var inside:bool=shop.phase>0.
	var close:bool=range_sq<(4.52 if inside else 2.98) and not g.valley.editor.active
	shop.wait=minf(shop.wait+dt,.265) if close else 0.
	var want:=1. if shop.wait>=.263 else 0.
	if shop.phase==want:return
	if not shop.inside:
		var cutaway:=Ink.instance(facade.get_parent(),Room.asset_for(shop.key,false),facade.position)
		cutaway.name="Interior"+str(shop.key)
		shop.inside=cutaway
		if shop.key>=6:shop.equipment=Room.furnish(cutaway,shop.key)
		shop.outside_shader=slice_material(false)
		shop.inside_shader=slice_material(true)
	shop.phase=want if calm or tier==0 else move_toward(shop.phase,want,dt*2.85)
	var body:MeshInstance3D=shop.inside
	facade.visible=shop.phase<1.
	body.visible=shop.phase>0.
	if shop.has("equipment"):
		var workbench:MeshInstance3D=shop.equipment
		workbench.visible=shop.phase>.50
		# Fade in with the descending roof line. Restore the shared surface
		# once open so the stationary rooms do not own a duplicate material.
		if workbench.visible and shop.phase<1.:
			if not shop.has("reveal"):
				var reveal:=ShaderMaterial.new()
				reveal.shader=preload("res://shaders/district_folio_cut.gdshader")
				reveal.set_shader_parameter("atlas",Room.WorkshopFolio.ink(25).get_shader_parameter("atlas"))
				shop.reveal=reveal
			shop.reveal.set_shader_parameter("cut",1.-smoothstep(.5,.91,shop.phase))
			workbench.material_override=shop.reveal
		else:workbench.material_override=null
	if body.visible and facade.visible:
		var seam:=lerpf(4.5,-.05,smoothstep(0.,1.,shop.phase))
		facade.material_override=shop.outside_shader
		body.material_override=shop.inside_shader
		shop.outside_shader.set_shader_parameter("seam",seam)
		shop.inside_shader.set_shader_parameter("seam",seam)
	else:
		facade.material_override=null
		body.material_override=null

func draw_world(dt:float)->void:
	var zone:int=g.valley.zone
	if zone!=last_place:
		last_place=zone
		serving=0.
		age=1.
	tier=g.graphics_level()
	calm=c.profile.calm
	rain=c.weather=="Дождь"
	leaves=g.climate.index()==2
	if not calm:elapsed+=dt
	# Separate cheap proximity/roof animation from the slower effects cadence.
	var can_glow:bool=c.day>=150.
	var selected:Vector3=Vector3.INF
	var nearest:=81.
	for shop in shops.values():
		var node:MeshInstance3D=shop.facade
		if shop.key not in [0,1,5]:peel(shop,dt)
		shop.glass.visible=can_glow and shop.phase==0.
		if can_glow and tier==3 and not g.valley.editor.active:
			var d:float=node.global_position.distance_squared_to(g.player.global_position)
			if d<nearest:
				nearest=d
				selected=node.global_position+Vector3(0,1.94,.09 if shop.phase>0 else 1.86)
	light.visible=selected.is_finite()
	if light.visible:light.position=selected
	age+=dt
	if tier==0 or calm or g.valley.editor.active or (g.estate.inside and zone<0):
		used=0
		batch.visible_instance_count=0
		serving=0.
		return
	if age<(.051 if tier==1 else .027):return
	serving=maxf(0.,serving-age)
	age=0.
	used=0
	for shop in shops.values():
		var base:Vector3=shop.facade.global_position
		if base.distance_squared_to(g.focus)>300. and g.book.zoom<20.:continue
		building(shop,base)
	if rain and zone<0 and g.showers.visible:
		for puddle in g.showers.get_children():
			if puddle.visible and puddle.global_position.distance_squared_to(g.focus)<130.:
				shower(puddle.global_position+Vector3.UP*.021,puddle.get_index()*.265,1.95)
	if leaves and not rain:autumn()
	if serving>0.:pour()
	batch.visible_instance_count=used

func spot(at:Vector3,shape:Vector3,hue:Color,turn:=Vector3.ZERO)->void:
	if used>=LIMIT:return
	var basis:=Basis.from_euler(turn)*Basis.from_scale(shape)
	batch.set_instance_transform(used,Transform3D(basis,at))
	batch.set_instance_color(used,hue)
	used+=1

func shower(point:Vector3,seed_t:float,height:float)->void:
	# Two trails. A quadratic fall, followed by a low ballistic splash.
	for k in 2:
		var f:=fposmod(elapsed*1.76+seed_t+.47*k,1.)
		var p:=point+Vector3(.32*k-.16,0,.063*k)
		if f<.67:
			var u:=f/.67
			spot(p+Vector3(-.064*(1.-u),height*(1.-u*u),0),Vector3(.051,.073+.194*u,.051),WATER)
		else:
			var u:float=(f-.67)/.33
			for i in [-1,1]:
				spot(p+Vector3(.22*u*i,u*(1.-u)*.696,-.103*u*i),Vector3.ONE*.083*(1.-u*.73),WATER)

func building(shop:Dictionary,base:Vector3)->void:
	var k:int=shop.key
	var village:=k<6
	if shop.phase==0.:
		if rain:shower(base+Vector3(1.71,.105,2.50 if village else 1.79),k*.142,1.93)
		if k in [0,1,2,5,6,9,10,11]:
			var pipe:=base+(Vector3(-1.27,4.40,-.46) if village else Vector3(-1.60,3.257,-1.66))
			for j in (3 if tier==1 else 5):
				var t:=fposmod(elapsed*.473+.205*j+.138*k,1.)
				var drift:=Vector3(t*t*.851+.079*sin(7.*t+k),1.427*t,.114*sin(t*4.))
				var r:float=(.072+.491*t)*sin(t*PI)
				if r>.012:spot(pipe+drift,Vector3(r,r*.78,r),Color("#e6eee6") if not rain else Color("#aec4ba"))
	elif shop.phase==1. and k in [2,6,7,9,10,11]:
		var origin:=base+(Vector3(-.882,1.29,-.71) if k==2 else Vector3(-1.018,1.346,-1.05))
		for j in 3:
			var t:=fposmod(elapsed*.876+.33*j,1.)
			var r:=.03+.132*sin(PI*t)
			spot(origin+Vector3(.13*cos(t*5.),.696*t,.1*sin(t*TAU)),Vector3(r,r*1.58,r),Color("#fff3e1"))

func autumn()->void:
	# World-locked tiles keep leaves on their trajectories while the camera pans.
	var center:Vector3=g.focus+g.book.drag_draw
	var count:int=[0,12,22,36][tier]
	for i in count:
		var v:=elapsed*(.25+.038*(i%3))+i*.645
		var cycle:=floorf(v)
		var t:=v-cycle
		var x:=fposmod(i*2.71+cycle*3.1-center.x+9.,18.)-9.+center.x
		var z:=fposmod(i*3.87+cycle*5.7-center.z+10.,20.)-10.+center.z
		var scale_t:=sin(PI*t)
		if scale_t<.047:continue
		var p:=Vector3(x+1.605*t+.472*sin(t*11.+i),.08+5.73*(1.-t)+.156*sin(i+15.*t),z+.355*sin(t*6.+1.47*i))
		spot(p,Vector3(.25,.048,.128)*scale_t,LEAVES[i%3],Vector3(t*11.+i,t*6.+2.61*i,.34*cos(10.*t)))

func hands(i:int,t:float,local:Vector3)->void:
	if c.profile.calm or g.player.driving!="":return
	var p:Vector3=g.valley.ORIGIN+local
	var aim:Vector3=g.player.global_position.direction_to(p)
	if aim.is_zero_approx():return
	activity=i
	target=g.player.global_position+aim*1.39+Vector3.UP*(.61 if i<6 else .97)
	if t<0. and tier>0:serving=.76
	g.player.work_pose(aim,i,t)

func pour()->void:
	var origin:Vector3=g.player.global_position+Vector3.UP*1.03
	var away:=Vector3.UP*(.73 if activity<6 else .49)
	for j in 11:
		var u:=1.-serving/.76-.029*j
		if u<=0. or u>=.68:continue
		u/=.68
		var tilt:=Vector3(sin(j*2.73)*.144,.035*j/11.,.12*cos(j))
		var p:=origin.lerp(target+tilt,u)+away*(4.*u*(1.-u))
		var food:=Color("#ffc252") if j%2 else Color("#e6de80")
		spot(p,Vector3(.084,.117,.086),food if activity<6 else Color("#fffae8"),Vector3(u*8.,j,0))
