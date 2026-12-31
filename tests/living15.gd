extends SceneTree
var checks:=0
var bad:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(label)

func _initialize()->void:call_deferred("run")
func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	var m=g.market
	var c=m.campaign
	m.audio.set_enabled(false)
	c.profile.detail=2
	c.profile.calm=false
	c.profile.fps=60
	c.profile.battery=false
	c.profile.ultra=false
	c.weather="Ясно"
	c.day=66.
	var life=g.living15
	g.focus=Vector3(0,.64,-10.)
	g.position_camera()
	life.tick(.26)
	check(life.quality==2 and life.road.visible,"country lane")
	check(life.road.vehicles.size()==2 and life.road.bike.visible,"courier")
	check(life.road.find_children("*","CollisionShape3D",true,false).size()==0,"no obstacles")
	var courier=life.road.courier
	var full:Mesh=courier.suit.mesh
	var head:Mesh=courier.face.mesh
	var hair:Mesh=courier.cap.mesh
	courier.distance_detail(true)
	check(courier.distant and courier.suit.mesh==full and courier.face.mesh==head and courier.cap.mesh==hair,"courier keeps original meshes")
	check(courier.suit.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"skip distant shadow")
	courier.distance_detail(false)
	check(not courier.distant and courier.suit.mesh==full and courier.suit.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON,"restore shadow")
	var normal:Mesh=g.player.body.face.mesh
	g.player.body.blink(true)
	check(normal!=g.player.body.face.mesh,"blink")
	g.player.body.blink(false)
	var plant=g.bushes[0]
	plant.cut()
	plant.age=8.46
	plant.advance(.01,g.player,false)
	check(plant.flower_stage<20 and plant.buds.visible and plant.flowers.visible,"petal opening")
	plant.advance(1.,g.player,false)
	check(plant.flower_stage==20 and plant.flowers.material_override==null,"ripe bloom")
	var car=life.road.vehicles[0]
	var pos:Vector3=car.body.position
	life.tick(.095)
	check(pos!=car.body.position and car.tyres[0].wheel.rotation.x!=0.,"rolling tires")
	c.day=197.
	life.tick(.2)
	check(car.headlamps.visible and not life.road.bike.visible,"night traffic")
	g.wildlife.update_world(.35)
	check(g.wildlife.glow!=null,"night fireflies")

	g.machines.activate("tractor")
	life.tick(.018)
	g.player.look.rotation.y+=.32
	g.player.position.x+=.6
	life.tick(.071)
	check(life.tractor.get_node("Headlamps").visible and life.steer.size()==2,"tractor lights")
	check(absf(life.steer[0].rotation.y)>.01 and life.steer[0].rotation.y!=life.steer[1].rotation.y,"independent steering")
	check(not life.stamps.is_empty(),"tread marks")
	c.profile.calm=true
	life.tick(.1)
	check(life.stamps.is_empty() and not car.body.visible,"reduced motion")
	c.profile.calm=false
	g.machines.dismount()
	for j in 169:life.sample(.047)
	check(life.quality==0 and c.profile.detail==2,"adaptive quality keeps preset")
	for j in 1153:life.sample(.016)
	check(life.quality==2 and life.reduction==0 and g.sun.shadow_enabled,"restore quality")
	var v=g.valley
	v.start(4)
	life.tick(.15)
	check(life.lake.visible and life.lake.ducks.size()==4 and not life.road.visible,"duck family")
	var hull:Mesh=v.outlands.moving.boat.mesh
	v.outlands.d.boat=true
	v.outlands.animate(.11)
	check(v.outlands.moving.boat.mesh!=hull and v.outlands.moving.boat.get_meta("motor"),"motor launch")
	var duck:Vector3=life.lake.ducks[0].body.position
	c.weather="Дождь"
	v.outlands.afloat=true
	g.player.velocity=Vector3(3.,0.,0.)
	life.tick(.19)
	check(life.lake.ducks[0].body.position!=duck,"swimming")
	check(v.outlands.stream.get_shader_parameter("lake_wake").z>.01,"wake")
	check(v.outlands.stream.get_shader_parameter("drops")==1.,"rain")
	c.profile.calm=true
	life.tick(.14)
	check(v.outlands.stream.get_shader_parameter("lake_wake").w==0.,"quiet water")
	c.profile.calm=false
	v.start(0)
	g.focus=v.ORIGIN+Vector3(0,0,-6.)
	g.camera.size=36.
	g.position_camera()
	life.tick(.1)
	check(life.cafe.visible and not life.lake.visible,"village")
	check(life.cafe.lights.visible and life.cafe.patrons.size()==3,"cafe lighting and meals")
	check(life.cafe.rain.size()>0,"village rain")
	c.weather="Ясно"
	life.tick(.1)
	for item in life.cafe.rain:check(not item.holder.visible,"umbrella closed")
	v.leave()
	life.tick(.1)
	check(not life.cafe.visible and not life.lake.visible,"left valley")
	g.free()
	if bad==0:print("PASS: ",checks," living-world checks, adaptive detail, traffic, motion, lake and village")
	quit(1 if bad>0 else 0)
