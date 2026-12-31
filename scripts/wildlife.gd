extends Node3D
## Cosmetic actors never enter the navigation map, hitboxes or economy RNG.
const Art=preload("res://scripts/heirloom.gd")
const Family=preload("res://scripts/companions.gd")
const BRASS:=Color("#ce863d")
const INK:=Color("#523734")
const MILK:=Color("#fff6e1")
const GOLD:=Color("#ffbc29")
const TONES:=[Color("#ff687d"),Color("#43d7dc"),Color("#f69839"),Color("#b28cf9")]
const SPOTS:=[Vector3(-8.9,.082,1.66),Vector3(-3.85,.082,3.54),Vector3(2.42,.082,2.38),Vector3(10.,.082,1.95),Vector3(17.25,.082,3.4)]
const HOPS:=[Vector3.ZERO,Vector3(.66,0,-.17),Vector3(.94,0,.4),Vector3(.39,0,.82),Vector3(-.2,0,.39)]
static var meshes:={}
var game
var m
var bugs:Array[Node3D]=[]
var birds:Array[Node3D]=[]
var tabby:=preload("res://scripts/kitten26.gd").new()
var lift:Array[float]=[]
var beds:Array[Vector3]=[]
var lamp_roots:={}
var lamps:=Node3D.new()
var water:=ShaderMaterial.new()
var pool_scales:Array[Vector3]=[]
var people:Array=[]
var sequence:=0
var wind:=-1.
var wet_material:=false
var tick_clock:=0.
var slow_clock:=0.
var elapsed:=0.
var glow:MultiMeshInstance3D

func setup(g)->void:
	game=g
	m=g.market
	game.add_child(self)
	name="Wildlife"
	game.player.body.change_outfit(int(m.campaign.profile.get("outfit",0)))
	add_child(lamps)
	add_child(tabby)
	water.shader=preload("res://shaders/mirror_pool.gdshader")
	for pool in game.showers.get_children():
		pool.position.y=.077
		pool_scales.append(pool.scale)
	for i in 12:
		var bee:=i%2==1
		var bug:=Art.instance(self,model("bee" if bee else "fly"))
		bug.name=("Bee" if bee else "Butterfly")+str(i)
		bug.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in 2:
			var wing:=Art.instance(bug,model("bee_wing" if bee else "wing",i/2%4))
			wing.scale.x=1. if j==0 else -1.
			wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bugs.append(bug)
		beds.append(Vector3.ZERO)
	for i in SPOTS.size():
		var bird:=Art.instance(self,model("bird",i%3))
		bird.name="Finch"+str(i)
		Art.instance(bird,model("beak",i%3),Vector3(0,.381,.149))
		for s in [-1,1]:
			var wing:=Art.instance(bird,model("feathers",i%3),Vector3(s*.121,.26,.008))
			wing.scale.x=s
		birds.append(bird)
		lift.append(0.)
	if not game.get_tree().get_nodes_in_group("yard_lamp26").any(func(n):return game.is_ancestor_of(n) and n.name.begins_with("BarnLamp")):
		Art.instance(lamps,model("windows"),m.room_art.position)
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://shaders/lantern_pool.gdshader")
	var light_pool:=PlaneMesh.new()
	light_pool.size=Vector2(3.21,3.21)
	light_pool.material=glow
	for point in [Vector3(-12.29,0,4.35),Vector3(-12.34,0,-3.96),Vector3(-10.68,0,-15.09),Vector3(.16,0,-15.09),Vector3(10.24,0,-15.09),Vector3(21.33,0,-15.09)]:
		Art.instance(self,model("post"),point)
		Art.instance(lamps,model("lantern"),point)
		var wick:=Node3D.new()
		add_child(wick)
		wick.position=point+Vector3.UP*1.57
		wick.add_to_group("yard_lamp26")
		var spot:=Art.instance(lamps,light_pool,point+Vector3.UP*.083)
		spot.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	update_world(.01)

func _process(dt:float)->void:
	if not is_instance_valid(game) or not is_instance_valid(m) or game.estate.inside:return
	tick_clock+=dt
	var cadence:=.06 if game.living15.quality==0 else .03
	if tick_clock<cadence:return
	update_world(tick_clock)
	tick_clock=0.

func update_world(dt:float)->void:
	var c=m.campaign
	var calm:bool=c.profile.calm
	var tier:=clampi(int(c.profile.get("detail",1)),0,2)
	if game.living15.reduction>0 or c.profile.get("battery",false):tier=mini(tier,game.living15.quality)
	var rain:bool=c.weather=="Дождь" and c.region!=2
	var breeze:=0. if calm else (1.41 if rain else (.58 if c.weather=="Зной" else 1.))
	if breeze!=wind:
		wind=breeze
		game.land.canopy_mat.set_shader_parameter("wind",wind)
		game.land.blade_mat.set_shader_parameter("wind",wind)
	if not calm:elapsed+=dt
	tabby.tick(game,dt,tier,calm)
	slow_clock-=dt
	if slow_clock<=0.:
		slow_clock=.33
		for k in m.shops.size():
			if m.shops[k].open and not lamp_roots.has(k):
				lamp_roots[k]=Art.instance(lamps,model("bulbs"),m.stall(k))
			if lamp_roots.has(k):
				lamp_roots[k].position=m.stall(k)
				lamp_roots[k].visible=m.shops[k].open
		add_families(tier)
		for i in bugs.size():
			var pick:int=[0,5,6,9,13,16,19,23,26,29,30,35][i]
			if pick>=game.bushes.size() or not game.bushes[pick].visible:
				beds[i]=Vector3.INF
				continue
			# Favor flowering bushes within the same six-plant bed.
			var first:=pick/6*6
			for n in 6:
				var candidate:=first+((pick+n)%6)
				if candidate>=game.bushes.size():continue
				var patch=game.bushes[candidate]
				if patch.visible and patch.age>=patch.REGROW:
					pick=candidate
					break
			var target:Vector3=game.bushes[pick].position
			if not beds[i].is_finite() or beds[i]==Vector3.ZERO:beds[i]=target
			else:beds[i]=beds[i].move_toward(target,.282)
	lamps.visible=c.evening() or c.celebration>0.
	wet_plaza(rain,calm,tier)
	fireflies(c.evening() and not rain and not calm and c.region!=2 and tier>0)
	var flying:bool=not rain and not calm and not c.evening() and (c.region!=2 or c.heat>0.)
	for i in bugs.size():
		var bug:=bugs[i]
		bug.visible=flying and beds[i].is_finite() and (tier>0 or i%4 in [0,3]) and beds[i].distance_squared_to(game.focus)<169.
		if not bug.visible:continue
		var t:=elapsed*(.845+.156*(i%3))+i*3.956
		var flap:=sin(t*(15. if i%2 else 11.))
		var pause:=smoothstep(.15,.83,cos(t*1.21+i))
		var axis:=Vector3(cos(t)*.916,0,sin(t*1.69)*.52)
		bug.position=beds[i]+axis*(1.-pause*.8)+Vector3.UP*(1.245+.212*sin(t*2.33)-pause*.356)
		bug.rotation=Vector3(sin(t*3.)*.124,atan2(-sin(t),cos(t*1.69)),-.26*sin(t))
		for j in 2:bug.get_child(j).rotation.z=(1. if j==0 else -1.)*(.54+flap*(.64-pause*.41))
	for i in birds.size():
		var bird:=birds[i]
		bird.visible=i<=c.sector+1 and not rain and (tier>0 or i%2==0) and SPOTS[i].distance_squared_to(game.focus)<180.
		if not bird.visible:continue
		var t:=elapsed*.64+i*3.157
		var j:=int(t)%HOPS.size()
		var p:Vector3=SPOTS[i]+HOPS[j]
		var delta:Vector3=HOPS[(j+1)%HOPS.size()]-HOPS[j]
		var phase:=1. if calm else minf(1.,fmod(t,1.)*3.67)
		var leap:=4.*phase*(1.-phase)
		var perch:=p+delta*phase
		# Rise above an approaching farmer. Hysteresis keeps the bird from
		# rapidly changing direction at the edge of its flight radius.
		var limit:=2.25 if lift[i]>0. else 1.39
		var close:=perch.distance_squared_to(game.player.position)<limit*limit
		if calm:lift[i]=0.
		else:lift[i]=move_toward(lift[i],1. if close else 0.,dt*(1.74 if close else .84))
		var air:=smoothstep(.0,1.,lift[i])
		var wingbeat:=maxf(leap,smoothstep(.0,.37,lift[i]))
		bird.position=perch+Vector3.UP*leap*.23+Vector3(sin(t*3.)*.52,1.72+.14*cos(t*5.),-.8)*air
		bird.rotation.y=atan2(delta.x,delta.z)+.154*sin(t*8.)
		bird.rotation.x=-.19*air
		bird.get_child(0).rotation.x=.94*maxf(0.,sin(t*16.))*(1.-wingbeat)
		for j2 in 2:bird.get_child(j2+1).rotation.z=(1. if j2==0 else -1.)*(.18+wingbeat*(.77+sin(t*36.)*.853))

func fireflies(enabled:bool)->void:
	if not enabled:
		if glow:glow.hide()
		return
	if not glow:
		var texture:=GradientTexture2D.new()
		texture.width=32
		texture.height=32
		texture.fill=GradientTexture2D.FILL_RADIAL
		texture.fill_from=Vector2(.5,.5)
		texture.fill_to=Vector2(1.,.5)
		texture.gradient=Gradient.new()
		texture.gradient.offsets=PackedFloat32Array([0.,.162,.317,1.])
		texture.gradient.colors=PackedColorArray([Color("#fffebc"),Color("#ffe962"),Color("#ffb60063"),Color("#ffa02000")])
		var light:=StandardMaterial3D.new()
		light.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		light.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		light.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		light.billboard_keep_scale=true
		light.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		light.albedo_texture=texture
		var point:=QuadMesh.new()
		point.size=Vector2(.429,.429)
		point.material=light
		glow=MultiMeshInstance3D.new()
		glow.name="Fireflies"
		add_child(glow)
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.multimesh=MultiMesh.new()
		glow.multimesh.transform_format=MultiMesh.TRANSFORM_3D
		glow.multimesh.mesh=point
		glow.multimesh.instance_count=beds.size()*2
	var n:=0
	for i in beds.size():
		if not beds[i].is_finite() or beds[i].distance_squared_to(game.focus)>196.:continue
		for j in 2:
			var phase:=elapsed*.83+i*3.956+j*2.3
			var at:=beds[i]+Vector3(1.09*cos(phase),.95+.424*sin(phase*1.63),.784*sin(phase*1.23))
			var brightness:=.267+.718*smoothstep(-.17,.77,sin(phase*2.63))
			glow.multimesh.set_instance_transform(n,Transform3D(Basis.from_scale(Vector3.ONE*brightness),at))
			n+=1
	glow.multimesh.visible_instance_count=n
	glow.visible=n>0

func add_families(tier:int)->void:
	for i in range(people.size()-1,-1,-1):
		if not is_instance_valid(people[i]):people.remove_at(i)
	for v in m.visitors:
		if v.has_meta("family_checked") or v.leaving:continue
		v.set_meta("family_checked",true)
		var n:=sequence
		sequence+=1
		if n%5 not in [0,2] or people.size()>=[3,6,8][tier]:continue
		if m.shops[v.shop_id].width==3 and v.lane==1:continue
		var companion:=Family.new()
		companion.join_party(v,(n/5*2+int(n%5==2))%3)
		people.append(companion)

func wet_plaza(rain:bool,calm:bool,tier:int)->void:
	var damp:float=m.daylife.dampness if m.campaign.region!=2 else 0.
	game.showers.visible=rain or damp>.035
	if not game.showers.visible:return
	if wet_material!=(tier>0):
		wet_material=tier>0
		for pool in game.showers.get_children():pool.material_override=water if wet_material else null
	var fill:=maxf(.39 if rain else 0.,sqrt(damp))
	if wet_material:
		water.set_shader_parameter("hero",game.player.position+Vector3.UP*.075)
		water.set_shader_parameter("wetness",fill)
		water.set_shader_parameter("water_time",0. if calm else elapsed)
		water.set_shader_parameter("drops",1. if rain and not calm else 0.)
		water.set_shader_parameter("dusk",game.climate.daylight)
	for i in pool_scales.size():
		var patch:MeshInstance3D=game.showers.get_child(i)
		patch.scale=pool_scales[i]*Vector3(fill,1.,fill)
		var ripple:MeshInstance3D=patch.get_child(0)
		var a:=fposmod(elapsed*1.32+i*.428,1.)
		ripple.visible=rain and a<.94 and not calm
		if ripple.visible:ripple.scale=Vector3(.03+a,.19,.03+a)

static func model(id:String,k:=0)->Mesh:
	var key:=id+str(k)
	if meshes.has(key):return meshes[key]
	var a:=Art.new()
	var coat:Color=[Color("#3586be"),Color("#d2884a"),Color("#739651")][k%3]
	match id:
		"bee","fly":
			a.orb(Vector3.ZERO,.121,.113,.254,GOLD if id=="bee" else INK)
			if id=="bee":
				for j in 2:a.orb(Vector3(0,0,-.051+j*.092),.128,.123,.048,INK)
			a.orb(Vector3(0,.012,.118),.118,.111,.138,INK)
			for s in [-1,1]:
				a.rod(Vector3(0,.025,.146),Vector3(.057*s,.127,.193),.012,INK)
				a.orb(Vector3(.027*s,.028,.17),.025,.028,.027,MILK)
		"bee_wing":
			a.orb(Vector3(.095,.038,-.014),.219,.026,.128,Color("#d2edff"))
		"wing":
			for j in 2:
				var p:=Vector3(.17-.053*j,.019,.086-.159*j)
				var w:=.322-.074*j
				a.orb(p,w,.054,w*.784,INK)
				a.orb(p+Vector3.UP*.011,w*.90,.058,w*.713,TONES[k])
				a.orb(p+Vector3(.052,.031,0),.084,.033,.065,MILK)
		"bird":
			a.orb(Vector3(0,.235,0),.394,.402,.512,coat)
			a.orb(Vector3(0,.212,.109),.352,.312,.386,MILK)
			a.orb(Vector3(0,.306,-.242),.246,.112,.317,coat.darkened(.29),Vector3(.38,0,0))
			for s in [-1,1]:
				a.rod(Vector3(.089*s,.143,.016),Vector3(.089*s,.022,0),.038,BRASS)
				a.orb(Vector3(.089*s,.022,.046),.091,.052,.164,BRASS)
		"beak":
			a.orb(Vector3.ZERO,.353,.309,.32,coat.lightened(.11))
			a.orb(Vector3(0,-.043,.164),.161,.081,.178,GOLD)
			a.orb(Vector3(0,-.069,.159),.124,.049,.153,BRASS)
			a.orb(Vector3(0,.105,-.077),.109,.115,.189,coat,Vector3(.61,0,0))
			for s in [-1,1]:
				a.orb(Vector3(.096*s,.012,.119),.061,.079,.075,INK)
				a.orb(Vector3(.094*s,.032,.15),.023,.031,.023,MILK)
				a.orb(Vector3(.126*s,-.035,.092),.083,.062,.047,Color("#e99570"))
		"feathers":
			a.orb(Vector3(.092,0,-.034),.204,.129,.367,coat.darkened(.16),Vector3(.23,0,0))
			a.orb(Vector3(.098,.036,-.077),.201,.067,.162,coat.lightened(.44))
		"windows":
			for s in [-1,1]:
				for j in 4:
					a.shape("box",Vector3(1.493*s,.92+(j%2)*.28,-.203+floori(j/2.)*.305),Vector3(.012,.219,.246),GOLD)
			for i in 13:
				var x:=(i-6)*.213
				a.orb(Vector3(x,2.545-.529*absf(x),1.061),.108,.109,.115,GOLD if i%2 else MILK)
		"post":
			a.rod(Vector3.ZERO,Vector3.UP*1.877,.098,INK)
			a.soft(Vector3.UP*.217,.262,.438,.262,.041,BRASS)
			a.soft(Vector3.UP*1.36,.41,.091,.41,.04,INK)
			a.soft(Vector3.UP*1.789,.433,.095,.43,.042,INK)
			for s in [-1,1]:
				for z in [-1,1]:a.shape("post",Vector3(s*.152,1.571,z*.149),Vector3(.043,.431,.043),BRASS)
			a.orb(Vector3.UP*1.92,.17,.221,.17,GOLD)
			a.soft(Vector3.UP*1.57,.289,.341,.289,.038,Color("#ffe6b4"))
		"lantern":
			a.soft(Vector3.UP*1.57,.299,.348,.299,.032,Color("#ffe485"))
		"bulbs":
			for j in 9:
				var x:=(j-4)*.188
				var p:=Vector3(-.294+x,1.362+.228*x*x,.059)
				if j>0:a.rod(Vector3(-.482+x,1.397+.228*(x-.188)*(x-.188),.059),p+Vector3.UP*.035,.015,INK)
				a.orb(p,.096,.113,.103,[GOLD,MILK,Color("#ffa180")][j%3])
	var mesh:=a.finish()
	if id in ["lantern","windows","bulbs"]:
		var glass:=StandardMaterial3D.new()
		glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glass.vertex_color_use_as_albedo=true
		glass.vertex_color_is_srgb=true
		mesh.surface_set_material(0,glass)
	meshes[key]=mesh
	return mesh
