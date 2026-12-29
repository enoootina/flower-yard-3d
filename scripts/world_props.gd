extends "res://scripts/procedural_meshes.gd"
const OAK := Color("#965f43")
const CREAM := Color("#ffe4b2")
const TEAL := Color("#359e91")
const TILE := Color("#df795e")
const STONE := Color("#9eaab6")
const BRASS := Color("#edb853")

func board(x: float, y: float, z: float, w: float, h: float, d: float, color: Color) -> void:
	slab(Vector3(x,y+h/2,z),w,d,h,minf(w,d)*.11,color.lightened(.13),color)

func pillar(x: float, z: float, h: float) -> void:
	board(x,h/2,z,.12,h,.12,OAK)

func pitched_roof(w: float, h: float, d: float, stripes: bool) -> void:
	for i in 8:
		var color := (CREAM if i%2 else TEAL) if stripes else TILE.lightened((i%3)*.035)
		var x := (i-3.5)*w/8
		for side in [-1,1]:
			shape("box",Vector3(x,h,side*d*.24),Vector3(w/8+.006,.12,d*.56),color,Vector3(side*.32,0,0))
		if stripes:
			shape("round",Vector3(x,h-.16,d*.50),Vector3(w/8,.30,.15),color)

func build(key: String) -> ArrayMesh:
	match key:
		"stall_base","warehouse":
			var stall := key=="stall_base"
			board(0,.1,0,2.4,.2,1.55,STONE)
			board(0,.58,0,2.18,.88,1.36,OAK if stall else Color("#eacba3"))
			for x in [-1.0,1.0]:
				for z in [-.61,.61]: pillar(x,z,2.05)
			if stall:
				board(0,1.05,0,2.45,.12,1.55,CREAM)
				for i in 3:
					board((i-1)*.68,1.15,.12,.58,.12,.63,OAK)
					for j in 3:
						shape("round",Vector3((i-1)*.68+(j-1)*.14,1.28,.17),Vector3(.22,.21,.23),PETALS[i])
			else:
				board(0,1.18,0,2.16,.65,1.33,CREAM)
				board(0,.78,.70,.70,1.32,.08,TEAL)
				for x in [-.74,.74]:
					board(x,1.07,.69,.36,.48,.08,Color("#577887"))
			pitched_roof(2.7,1.98,1.9,stall)
		"fountain","well":
			for i in 12:
				var a := i*TAU/12
				shape("box",Vector3(cos(a)*.78,.23,sin(a)*.78),Vector3(.24,.43,.45),STONE.lightened((i%3)*.05),Vector3(0,-a,0))
			shape("post",Vector3.UP*.15,Vector3(1.5,.18,1.5),Color("#70c9c4"))
			if key=="well":
				for x in [-.72,.72]: pillar(x,0,1.56)
				pitched_roof(1.94,1.59,1.56,false)
				shape("post",Vector3.UP*1.08,Vector3(.025,.75,.025),OAK)
				shape("post",Vector3.UP*.69,Vector3(.30,.28,.30),BRASS)
			else:
				shape("post",Vector3.UP*.55,Vector3(.32,.85,.32),STONE)
				shape("round",Vector3.UP*.96,Vector3(.96,.24,.96),CREAM)
				shape("round",Vector3.UP*1.2,Vector3(.18,.50,.18),Color("#a1dfda"))
		"apiary_hive":
			for i in 4:
				board(0,.12+i*.26,0,1.12-.04*i,.23,.88,BRASS.lightened(.07*(i%2)))
			board(0,.50,.45,.43,.09,.04,OAK)
			board(0,.42,.49,.59,.07,.24,CREAM)
			pitched_roof(1.29,1.13,1.06,false)
		"delivery_truck":
			board(0,.55,0,1.23,.26,2.72,OAK)
			board(0,.71,-.50,1.30,.09,1.70,CREAM)
			for side in [-1,1]:
				board(side*.62,.85,-.50,.075,.29,1.70,TEAL)
			board(0,.81,-1.34,1.22,.18,.08,TEAL)
			board(0,.91,.85,1.27,.65,.95,TILE)
			board(0,1.41,.84,1.18,.43,.82,Color("#81adae"))
			board(0,1.66,.84,1.32,.11,.92,CREAM)
			for side in [-1,1]:
				for z in [-.88,.85]:
					shape("post",Vector3(side*.64,.35,z),Vector3(.54,.18,.54),Color("#413d47"),Vector3(0,0,PI/2))
			for x in [-.44,.44]:
				shape("round",Vector3(x,.91,1.32),Vector3(.19,.15,.08),CREAM)
	return finish()

static func motes(tint:Color,trail:=false)->GPUParticles3D:
	var effect:=GPUParticles3D.new()
	effect.amount=12 if trail else 7
	effect.lifetime=.85
	effect.local_coords=not trail
	effect.visibility_aabb=AABB(Vector3(-3,-2,-3),Vector3(6,5,6))
	var motion:=ParticleProcessMaterial.new()
	motion.direction=Vector3.UP
	motion.spread=32.
	motion.gravity=Vector3(0,.15,0)
	motion.initial_velocity_min=.22
	motion.initial_velocity_max=.65
	motion.scale_min=.45
	motion.scale_max=1.
	effect.process_material=motion
	var mesh:=SphereMesh.new()
	mesh.radius=.043
	mesh.height=.086
	mesh.radial_segments=6
	mesh.rings=2
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.emission_enabled=true
	mat.emission=tint
	mesh.material=mat
	effect.draw_pass_1=mesh
	return effect

static func workshop_motion(model:Node3D,active:bool,phase:float,height:float,tint:Color)->void:
	if not model:return
	var effect:=model.get_node_or_null("WorkMotes") as GPUParticles3D
	if not effect:
		if not active:return
		effect=motes(tint)
		effect.name="WorkMotes"
		model.add_child(effect)
		effect.position.y=height
	effect.emitting=active
	model.rotation.z=.018*sin(phase*6.) if active else 0.

# Painted market kiosks share their geometry across all customers of a shop.
func market_kiosk(tint:Color)->ArrayMesh:
	slab(Vector3.UP*.13,2.52,1.54,.13,.16,CREAM,OAK)
	slab(Vector3.UP*.73,2.32,1.29,.62,.13,tint,tint.darkened(.24))
	slab(Vector3.UP*.82,2.54,1.55,.09,.13,CREAM,BRASS)
	for x in [-1.04,1.04]:
		board(x,.82,-.48,.10,1.18,.10,OAK)
	for i in 9:
		var x:float=(i-4)*.293
		var cloth:=tint if i%2==0 else CREAM
		shape("box",Vector3(x,1.94,-.17),Vector3(.299,.09,1.23),cloth,Vector3(.18,0,0))
		shape("round",Vector3(x,1.79,.44),Vector3(.325,.26,.12),cloth)
	for x in [-.58,.58]:
		slab(Vector3(x,.87,.24),.96,.50,.05,.06,OAK.lightened(.20),OAK)
	for x in [-.95,.95]:
		shape("round",Vector3(x,.37,.655),Vector3(.105,.105,.05),BRASS)
	return finish()

func plaza_walk()->ArrayMesh:
	# Continuous market floor, with a timber apron and open gaps at every desk.
	for col in 55:
		var x:=-12.25+col*.68
		var rows:=10+(2 if x>2. else 0)+(1 if x>19.6 else 0)
		for row in rows:
			var p:=Vector3(x+(row%2)*.22,.041,4.07+row*.47)
			var tone:=Color("#ae9f89").lightened(.017*((row*7+col*3)%5))
			slab(p,.667,.461,.060,.045,tone,tone.darkened(.14))
	for k in 8:
		var x:float=[-9.,-4.65,-.30,4.35,8.70,13.05,17.4,22.64][k]
		var z:=6.272 if k<3 else (6.99 if k<7 else 7.57)
		for plank in 10:
			slab(Vector3(x+(plank-4.5)*.24,.088,z-.91),.232,1.15,.048,.024,OAK.lightened(.11+.035*(plank%3)),OAK)
		# Low clipped islands flank the public edge, clear of the queues and exit aisles.
		if k>0:
			var center:=Vector3(x-1.95,.11,z+1.01)
			slab(center,.62,.97,.15,.12,STONE,OAK)
			shape("round",center+Vector3.UP*.22,Vector3(.58,.41,.88),Color("#548756"))
	return finish()

static func fountain_spray()->MultiMeshInstance3D:
	var drop:=SphereMesh.new()
	drop.radius=.041
	drop.height=.115
	drop.radial_segments=7
	drop.rings=2
	var water:=ShaderMaterial.new()
	water.shader=preload("res://shaders/fountain_stream.gdshader")
	drop.material=water
	var jets:=MultiMesh.new()
	jets.transform_format=MultiMesh.TRANSFORM_3D
	jets.use_custom_data=true
	jets.mesh=drop
	jets.instance_count=60
	for jet in 6:
		var angle:=TAU*jet/6.
		for i in 10:
			var n:=jet*10+i
			jets.set_instance_transform(n,Transform3D.IDENTITY)
			jets.set_instance_custom_data(n,Color((i+.37*(jet%2))/10.,.5+.5*cos(angle),.5+.5*sin(angle),1.))
	var view:=MultiMeshInstance3D.new()
	view.multimesh=jets
	view.custom_aabb=AABB(Vector3(-.9,.26,-.9),Vector3(1.8,1.42,1.8))
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return view

# Open counters leave the flowers and the customer's hands visible from above.
func flower_counter(accent:Color)->ArrayMesh:
	var lacquer:=Color("#286e83")
	slab(Vector3.UP*.15,2.77,1.56,.14,.18,CREAM,OAK)
	slab(Vector3.UP*.75,2.68,1.48,.61,.16,lacquer.lightened(.10),lacquer)
	slab(Vector3.UP*.80,2.76,1.52,.055,.16,BRASS,BRASS)
	slab(Vector3.UP*.93,2.78,1.55,.13,.16,Color("#fff0cc"),CREAM)
	slab(Vector3(-.25,.965,.18),1.69,.75,.035,.11,accent.lightened(.34),OAK)
	# Two shallow steps expose the back rows of stock from the play camera.
	for tier in [1,2]:
		slab(Vector3(-.29,.98+tier*.15,.22-tier*.25),1.82,.25,.15,.035,OAK.lightened(.18),BRASS)
	for i in 6:
		board(-1.03+i*.41,.30,.736,.27,.25,.037,accent if i%2==0 else CREAM)
	board(.94,.94,-.19,.47,.12,.43,lacquer)
	shape("box",Vector3(.94,1.18,-.21),Vector3(.44,.33,.13),lacquer,Vector3(-.20,0,0))
	shape("box",Vector3(.94,1.18,-.13),Vector3(.32,.20,.035),Color("#a8e8d1"),Vector3(-.20,0,0))
	return finish()

func craft_bench(id:String)->ArrayMesh:
	var tone:Color={"mill":Color("#719d71"),"kettle":Color("#c9824d"),"perfume":Color("#ad8dbb")}[id]
	slab(Vector3(0,.82,0),2.48,1.45,.16,.13,CREAM,OAK)
	for x in [-.94,.94]:
		for z in [-.48,.48]:board(x,.40,z,.14,.80,.14,OAK)
	match id:
		"mill":
			for i in 6:
				var at:=Vector3(-.59+i*.105,1.18,-.21+.045*(i%2))
				shape("post",at,Vector3(.035,.63,.035),TEAL)
				shape("round",at+Vector3.UP*.33,Vector3(.18,.13,.18),tone.lightened(.3) if i%2 else TILE)
			shape("post",Vector3(.63,1.03,.22),Vector3(.28,.65,.28),CREAM,Vector3(0,0,PI/2))
		"kettle":
			shape("round",Vector3(-.3,1.20,0),Vector3(1.03,.87,1.03),tone)
			shape("post",Vector3(-.3,1.52,0),Vector3(.94,.1,.94),BRASS)
			shape("post",Vector3(-.3,1.58,0),Vector3(.77,.03,.77),Color("#e79d32"))
			for z in [-.3,.15]:shape("post",Vector3(.66,1.06,z),Vector3(.27,.36,.27),Color("#e1a042"))
		"perfume":
			shape("round",Vector3(-.44,1.28,0),Vector3(.81,.8,.81),Color("#81bdc7"))
			shape("post",Vector3(-.44,1.78,0),Vector3(.18,.6,.18),BRASS)
			board(-.08,2.03,0,.84,.09,.11,BRASS)
			board(.29,1.79,0,.09,.53,.11,BRASS)
			for i in 3:
				shape("round",Vector3(.3+i*.25,1.11,.22),Vector3(.20,.39,.2),tone)
				shape("post",Vector3(.3+i*.25,1.35,.22),Vector3(.11,.12,.11),BRASS)
	return finish()

func service_walks()->ArrayMesh:
	# Two-metre staff passage behind the shops and a cross aisle between workshops.
	for route in [[Vector2(12.,-7.),Vector2(0.,1.),9]]:
		for i in route[2]:
			var p:Vector2=route[0]+route[1]*i
			var horizontal:bool=route[1].x>0
			slab(Vector3(p.x,.042,p.y),.99 if horizontal else 1.85,1.85 if horizontal else .99,.033,.08,Color("#bfbd96"),STONE)
	return finish()

func fountain_finishing()->ArrayMesh:
	for i in 8:
		var a:=i*TAU/8.
		var at:=Vector3(cos(a)*1.62,0,sin(a)*1.62)
		shape("post",at+Vector3.UP*.38,Vector3(.095,.76,.095),OAK)
		shape("round",at+Vector3.UP*.84,Vector3(.21,.23,.21),BRASS)
		triangle(at+Vector3.UP*.70,at+Vector3.UP*.43,at+Vector3(-sin(a),0,cos(a))*.35+Vector3.UP*.65,TILE if i%2 else TEAL)
	return finish()

func glasshouse(front:bool)->ArrayMesh:
	# Open hoop house keeps the planted rows visible from the overhead camera.
	for z in [-1.4,0.,1.4]:
		for side in [-1,1]:
			if (side==1 or z>=0.)!=front:continue
			board(side*1.17,.63,z,.075,1.26,.085,CREAM)
			shape("box",Vector3(side*.60,1.46,z),Vector3(1.34,.075,.085),CREAM,Vector3(0,0,-side*.37))
	if front:board(0,1.7,0,.1,.1,3.05,TEAL)
	return finish()
