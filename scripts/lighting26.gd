extends RefCounted
## Low-resolution world-space occlusion and light footprints. One atlas covers
## the largest yard, and is shared by the lawn, the stepping stones and paving.
const SIZE:=Vector2i(256,192)
const ORIGIN:=Vector2(-16,-18)
const SCALE:=Vector2(4,4)
var image:Image
var atlas:ImageTexture
var signature:=-1
var bake_count:=0
var lamps:Array[OmniLight3D]=[]
var light_spots:Array[Vector3]=[]
var last_detail:=-1
var halo_mesh:QuadMesh

func stamp(at:Vector3,w:float,d:float,ao:float,light:=0.,bounce:=0.)->void:
	var q:=((Vector2(at.x,at.z)-ORIGIN)*SCALE)-Vector2(.5,.5)
	var r:=Vector2(w,d)*SCALE
	for y in range(maxi(0,floori(q.y-r.y)),mini(SIZE.y,ceili(q.y+r.y)+1)):
		var h:=pow((y-q.y)/r.y,2.)
		for x in range(maxi(0,floori(q.x-r.x)),mini(SIZE.x,ceili(q.x+r.x)+1)):
			var f:float=1.-h-pow((x-q.x)/r.x,2.)
			if f<=0.:continue
			var old:=image.get_pixel(x,y)
			var v:=f*f
			image.set_pixel(x,y,Color(maxf(old.r,v*ao),maxf(old.g,v*light),maxf(old.b,f*bounce)))

func rebuild(g)->void:
	var m=g.market
	var id:int=0
	for k in m.shops.size():
		if m.shops[k].open:id|=1<<k
	for k in 5:
		if m.workshop_built(["mill","jam","hive","kettle","perfume"][k]):id|=1<<(k+8)
	id+=m.campaign.sector*16384+g.bushes.size()*131072
	if id==signature:return
	signature=id
	bake_count+=1
	image=Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_RGBA8)
	for b in g.bushes:
		if is_instance_valid(b) and b.visible:stamp(b.position,1.28,1.11,.774)
	stamp(m.DOCK+Vector3.FORWARD*1.52,2.93,2.38,1.)
	stamp(m.TREASURY,1.46,1.04,.88)
	stamp(m.DOCK+Vector3(1.83,0,-.27),.41,.4,.92)
	stamp(m.DOCK+Vector3(-2.365,0,-1.91),1.91,2.11,.29,.69,.79)
	stamp(m.DOCK+Vector3(-.77,0,2.37),1.34,2.24,0.,.083,.98)
	stamp(m.DOCK+Vector3(-1.49,0,.4),1.32,.68,.91)
	stamp(m.DOCK+Vector3(1.87,0,-1.45),.97,1.66,.86)
	stamp(m.DOCK+Vector3(0,0,-.225),1.7,.78,.85)
	stamp(m.WELL,1.45,1.47,.94)
	stamp(m.DOCK+Vector3.BACK*.14,2.55,2.72,0.,.86,.52)
	stamp(m.DOCK+Vector3.BACK*1.87,1.06,2.04,0.,.10,.96)
	for at in light_spots:
		stamp(at,1.86,1.82,.33,.87,.91)
	for k in m.shops.size():
		if m.shops[k].open:
			var at:Vector3=m.stall(k)
			stamp(at,2.22,1.58,1.)
			stamp(at+Vector3.BACK*.95,2.72,2.33,0.,.72,.84)
	for key in ["mill","jam","hive","kettle","perfume"]:
		if not m.workshop_built(key):continue
		var at:Vector3=m.workshop_location(key)
		stamp(at,2.,1.61,.94)
		stamp(at+Vector3.BACK*.95,1.87,1.85,0.,.65,.78)
	if not atlas:atlas=ImageTexture.create_from_image(image)
	else:atlas.update(image)
	for mat in [g.land.ground_mat,g.paving.material_override,g.land.step_mat]:
		if mat:
			mat.set_shader_parameter("yard_atlas",atlas)
			mat.set_shader_parameter("turf_noise",g.land.ground_mat.get_shader_parameter("turf_noise"))
	image=null

func setup(g)->void:
	halo_mesh=QuadMesh.new()
	halo_mesh.size=Vector2(1.46,1.46)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/lantern26.gdshader")
	halo_mesh.material=mat
	for node in g.get_tree().get_nodes_in_group("yard_lamp26"):
		if not g.is_ancestor_of(node):continue
		var h:=MeshInstance3D.new()
		h.mesh=halo_mesh
		h.name="WarmHalo"
		h.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(h)
		if node.name.begins_with("BarnLamp"):
			var light:=OmniLight3D.new()
			light.light_color=Color("#ffb458")
			light.shadow_enabled=false
			light.omni_range=3.52
			light.omni_attenuation=.934
			light.position=Vector3(0,-.035,.276)
			light.hide()
			node.add_child(light)
			lamps.append(light)
		else:light_spots.append(node.global_position)
	rebuild(g)

func update(a)->void:
	var g=a.g
	var c=a.c
	var detail:int=g.graphics_level()
	if g.living15 and g.living15.reduction>0:
		detail=mini(detail,g.living15.quality)
	var warm:float=a.daylight
	var night:float=a.night
	var damp:float=c.stone_wet26(a.m.daylife.dampness)
	RenderingServer.global_shader_parameter_set("yard_wet26",damp)
	RenderingServer.global_shader_parameter_set("yard_dusk26",warm)
	RenderingServer.global_shader_parameter_set("yard_calm26",1. if c.profile.calm else 0.)
	var t:float=c.light_time26()
	var phase:=TAU*t/240.
	# Cyclic sun path, slowly changing even during short days. The cool key
	# fills the roof silhouette when the last sunlight leaves the garden.
	g.sun.rotation_degrees=Vector3(-44.+9.*cos(phase+.76),-40.+29.*sin(phase-1.6),0.)
	g.fill.rotation_degrees=Vector3(-46.,g.sun.rotation_degrees.y+169.,0.)
	g.fill.light_color=Color("#c1dbff").lerp(Color("#91aeff"),night)
	g.fill.light_energy=lerpf(.125,.216,night)
	# Keep the two small facade lamps and the amber key in a close shot.
	# Overall resolution, MSAA, shadow quality and other effects still adapt.
	var local_walk:bool=c.porch_light and g.graphics_level()>0
	g.porch27.refresh(g,detail,warm)
	for lamp in lamps:
		if not is_instance_valid(lamp):continue
		lamp.visible=warm>.035 and (detail>0 or local_walk) and g.focus.distance_squared_to(lamp.global_position)<121. and not g.estate.inside
		lamp.light_energy=(.92+.149*night)*warm
	if detail!=last_detail:
		last_detail=detail
		RenderingServer.global_shader_parameter_set("yard_quality26",float(detail))
		var env:Environment=g.get_world_3d().environment
		if env:env.glow_enabled=detail>=2
	rebuild(g)
