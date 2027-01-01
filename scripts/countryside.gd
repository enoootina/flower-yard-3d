extends Node3D
const Library = preload("res://scripts/model_library.gd")
const Builder = preload("res://scripts/procedural_meshes.gd")
const GROUND = preload("res://shaders/pasture.gdshader")
const WIND = preload("res://shaders/meadow_wind.gdshader")
const Roads=preload("res://scripts/avenues.gd")
const FARM:=Roads.BOUNDS
const TRUCK_Z:=1.40
const GATE_HALF:=2.10
const STATION:=Rect2(-26.,23.45,76.,4.55)
var canopy_mat:=ShaderMaterial.new()
var blade_mat:=ShaderMaterial.new()
var ground_mat:ShaderMaterial
var step_mat:=ShaderMaterial.new()
var woods:Array[MultiMeshInstance3D]=[]
var turfs:Array[MultiMesh]=[]
var rng:=RandomNumberGenerator.new()
var elevation:=FastNoiseLite.new()

func _ready() -> void:
	blade_mat.shader=WIND
	canopy_mat.shader=WIND
	canopy_mat.set_shader_parameter("grove",true)
	rng.seed=34897
	elevation.seed=286
	elevation.frequency=.039
	elevation.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ground()
	woodland()
	fence_line()

func height_at(x: float,z: float) -> float:
	var point:=Vector2(x,z)
	var distance:=point.distance_to(point.clamp(FARM.position,FARM.end))
	# Level both transport corridors before easing into the foothills.
	var shoulder:=Vector2(x,z).distance_to(Vector2(clampf(x,-17.9,41.9),clampf(z,-20.4,-15.8)))
	if z>20.:shoulder=minf(shoulder,point.distance_to(point.clamp(STATION.position,STATION.end)))
	return -.026+smoothstep(0.,3.2,shoulder)*smoothstep(1.,18.,distance)*(2.2+elevation.get_noise_2d(x,z)*5.5)

func ground() -> void:
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const HALF:=116
	for z in range(-HALF,HALF+1,2):
		for x in range(-HALF,HALF+1,2):
			surface.set_normal(Vector3(height_at(x-1,z)-height_at(x+1,z),2,height_at(x,z-1)-height_at(x,z+1)).normalized())
			surface.add_vertex(Vector3(x,height_at(x,z),z))
	for z in HALF:
		for x in HALF:
			var a:=z*(HALF+1)+x
			for i in [a,a+1,a+HALF+2,a,a+HALF+2,a+HALF+1]: surface.add_index(i)
	var noise:=FastNoiseLite.new()
	noise.seed=4197
	noise.frequency=.026
	var texture:=NoiseTexture2D.new()
	texture.seamless=true
	texture.width=256
	texture.height=256
	texture.noise=noise
	var mat:=ShaderMaterial.new()
	ground_mat=mat
	mat.shader=GROUND
	mat.set_shader_parameter("turf_noise",texture)
	surface.set_material(mat)
	Builder.instance(self,surface.commit())

func batch(mesh: Mesh, transforms: Array[Transform3D], shadow: bool, forest:=false) -> void:
	if transforms.is_empty(): return
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=mesh
	group.instance_count=transforms.size()
	for i in transforms.size(): group.set_instance_transform(i,transforms[i])
	var display:=MultiMeshInstance3D.new()
	display.multimesh=group
	if forest:
		woods.append(display)
		display.material_override=canopy_mat
	else:turfs.append(group)
	if not shadow: display.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)

# The distribution was shuffled once by the local, seeded RNG. Reusing the
# first instances avoids rebaking or regenerating the meadow on a detail change.
func grass_quality(level:int)->void:
	var ratio:float=[.37,.82,1.][clampi(level,0,2)]
	for turf in turfs:turf.visible_instance_count=ceili(turf.instance_count*ratio)

func woodland() -> void:
	# Local batches let the renderer cull entire groves beyond the camera.
	var templates: Array[Node3D]=[]
	for key in ["canopy_oak","canopy_birch","tree_oak","tree_fir"]:
		templates.append(Library.place(self,key))
	for cx in range(-3,5):
		for cz in range(-3,3):
			var groups: Array=[[],[],[],[]]
			for i in 12:
				var x:=cx*12+rng.randf_range(.2,11.8)
				var z:=cz*12+rng.randf_range(.2,11.8)
				var edge:=maxf(absf(x),absf(z))
				# Lower foreground vegetation keeps the player's silhouette in view.
				if FARM.grow(5.).has_point(Vector2(x,z)):continue
				if absf(z-2.1)<1.9 and absf(x)<24: continue
				var kind:=rng.randi_range(0,1) if edge<20 else rng.randi_range(2,3)
				var size:=rng.randf_range(.70,1.25)
				var basis:=Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size)
				if STATION.grow(.42).has_point(Vector2(x,z)):continue
				groups[kind].append(Transform3D(basis,Vector3(x,height_at(x,z)-.06,z)))
			for k in templates.size():
				for leaf in templates[k].find_children("*","MeshInstance3D",true,false):
					var relative:=templates[k].global_transform.affine_inverse()*(leaf as MeshInstance3D).global_transform
					var poses: Array[Transform3D]=[]
					for tree in groups[k]: poses.append(tree*relative)
					batch(leaf.mesh,poses,maxi(absi(cx),absi(cz))<3,true)
	for template in templates: template.free()

func meadow_mesh(flowers: bool) -> Mesh:
	var b:=Builder.new()
	Builder.Flora26.meadow(b,flowers)
	var mesh:=b.finish()
	mesh.surface_set_material(0,blade_mat)
	return mesh

# Keep the approach clear even on a fully staffed, three-lane farm. The
# margin accounts for the extent of flowers and the animated blade tips.
func on_paving(x:float,z:float,steps:Array[Rect2])->bool:
	var p:=Vector2(x,z)
	if STATION.grow(.08).has_point(p):return true
	if z>=FARM.end.y:
		for gate_x in Roads.GATES:
			if absf(x-gate_x)<2.:return true
	if not FARM.has_point(p):return false
	if z< -10.58 or z>1.0 or x< -10.10:return true
	if Roads.TOWN_SQUARE.grow(.5).has_point(p):return true
	# Cross aisle to the workshops in sectors 3 and 4.
	if absf(x-12.)<1.45 and z> -8.:return true
	if z> -7.:
		for rect in steps:
			if rect.has_point(p):return true
	return false

func meadow(steps:Array[Rect2]) -> void:
	var grass:=meadow_mesh(false)
	var daisies:=meadow_mesh(true)
	for xcell in range(-2,6):
		for zcell in range(-3,4):
			var blades: Array[Transform3D]=[]
			var stems: Array[Transform3D]=[]
			for i in 140:
				var x: float=xcell*7+rng.randf()*7
				var z: float=zcell*7+rng.randf()*7
				if z< -16.12 and z> -20. and x> -17.5 and x<41.5:continue
				if on_paving(x,z,steps):continue
				if x>-11. and x<9. and z> -3.8 and z<.5:
					if z< -1.02 and z> -2.96:continue
					if x< -8.97 or i%2==0:continue
				if absf(z-2.95-.23*sin(x*.62))<2.1: continue
				if Vector2(x,z).distance_to(Vector2(1.15,-.20))<1.1: continue
				var pose:=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*rng.randf_range(.58,1.32)),Vector3(x,height_at(x,z),z))
				# Reserve the apron and the walk to the loading stop, including
				# the tips of windblown grass. Preserve the seed for other beds.
				if x< -7.09 and x> -14. and absf(z-TRUCK_Z)<1.22:continue
				if absf(x+9.85)<.77 and absf(z+.42)<.91:continue
				if i%8==1: stems.append(pose)
				else: blades.append(pose)
			batch(grass,blades,false)
			batch(daisies,stems,false)

func fence_line() -> void:
	for segment in [[FARM.position.y,TRUCK_Z-GATE_HALF],[TRUCK_Z+GATE_HALF,FARM.end.y]]:
		var length:float=segment[1]-segment[0]
		var count:=ceili(length/2.1)
		var step:=length/count
		for i in count:
			var fence:=Library.place(self,"fence",Vector3(FARM.position.x,0,segment[0]+(i+.5)*step))
			fence.scale.z=step/2.1
	var steps:=ceili(FARM.size.y/2.1)
	for i in steps:
		var z:float=FARM.position.y+(i+.5)*FARM.size.y/steps
		var fence:=Library.place(self,"fence",Vector3(FARM.end.x,0,z))
		fence.scale.z=FARM.size.y/steps/2.1
	for segment in [[FARM.position.x,FARM.end.x,FARM.position.y],[FARM.position.x,-1.7,FARM.end.y],[1.7,Roads.GATES[1]-1.7,FARM.end.y],[Roads.GATES[1]+1.7,FARM.end.x,FARM.end.y]]:
		var width:float=segment[1]-segment[0]
		var count:=ceili(width/2.1)
		for i in count:
			var x:float=segment[0]+(i+.5)*width/count
			var board:=Library.place(self,"fence",Vector3(x,0,segment[2]))
			board.rotation.y=PI/2
			board.scale.z=width/count/2.1

# A fork of stepping stones joins the warehouse porch and the well to the
# market promenade. These low surfaces never participate in navigation.
func garden_walks(depot:Vector3,well:Vector3)->void:
	var path:=preload("res://scripts/heirloom.gd").new()
	var steps:Array[Rect2]=[]
	var rows:Array[PackedVector2Array]=[]
	for end in [depot,well+Vector3.BACK*1.05]:
		rows.append(PackedVector2Array())
		var start:=Vector3(end.x+(-1.75 if end.x<0 else .30),0,1.2)
		var count:=maxi(3,roundi(end.distance_to(start)/.648))
		for i in count:
			var t:float=(i+.52)/float(count)
			var at:=start.lerp(end,t)
			at.x-=.40*sin(t*PI)
			rows[-1].append(Vector2(at.x,at.z))
			steps.append(Rect2(at.x-1.10,at.z-.77,2.2,1.54))
			var tilt:float=atan2(start.x-end.x-.40*PI*cos(t*PI),start.z-end.z)
			for side in [-1,1]:
				var angle:=tilt+.083*sin(1.71*i+side)
				var facing:=Basis(Vector3.UP,tilt)
				var tint:=Color("#c79f7e").lerp(Color("#edd7ba"),.54+.37*cos(i*2.+side))
				var location:=at+facing*Vector3(side*.314,-.015,side*.069)
				path.soft(location,.538+.036*cos(i*3.+side),.103,.471+.034*sin(2.1*i),.134,tint,Vector3(0,angle,0))
	var walk:=Builder.instance(self,path.finish())
	step_mat.shader=preload("res://shaders/steps26.gdshader")
	walk.material_override=step_mat
	walk.name="GardenSteps"
	walk.set_meta(&"rows",rows)
	meadow(steps)

func snowy_woods()->void:
	canopy_mat.set_shader_parameter("snow",true)
