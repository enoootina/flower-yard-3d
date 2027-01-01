extends Node3D
## Lives on the current district tile only. The district owns all our child
## nodes, including IK handles. The map can be unloaded in a single frame.
const Art=preload("res://scripts/lakeside_art.gd")
const Person=preload("res://scripts/character_visual.gd")
const Animals=preload("res://scripts/wildlife.gd")
const Cycles=preload("res://scripts/living15_road.gd")
const Parasols=preload("res://scripts/living15_cafe.gd")
const SHOPS:=[18,19,20,21,30]
var guests:=[]
var birds:=[]
var bugs:=[]
var bike
var shade
var puddles:=[]
var water:ShaderMaterial
var soaked:=0.
var clock:=0.
var pedal_time:=0.
var wet_floor:Node3D

func build(g,w)->void:
	name="DistrictLife"
	for n in w.SITES[w.zone]:
		if not g.expansion.unlocked(n) or n not in SHOPS:continue
		var b:=Person.new()
		b.name="Patron%d"%n
		add_child(b)
		b.dress("customer",(n*7+1)%12)
		var entry:Vector3=w.entrances[n]
		var side:=1. if entry.x<0. else -1.
		var doorway:Dictionary={}
		for f in w.features:
			if f.base.distance_to(entry)<1.2:doorway=f
		# Use the full automatic doorway where available. Other shops have
		# a street counter, and visitors wait on the plaza for their order.
		var foot:=entry-Vector3.BACK*(.63 if doorway.is_empty() else 1.99)
		var route:=[foot,entry+Vector3(side*.74,0,1.05),entry+Vector3(side*4.4,0,1.05),entry+Vector3(side*5.79,0,1.51),entry+Vector3(side*.04,0,1.91)]
		b.position=route[1 if guests.is_empty() else 2]
		guests.append({"person":b,"door":doorway,"route":route,"target":0 if guests.is_empty() else 3,"wait":0.,"entry":entry})
	# One finch and one butterfly near a plaza, independent of farm crops.
	for i in 2:
		var bird:=Art.instance(self,Animals.model("bird",i))
		Art.instance(bird,Animals.model("beak",i),Vector3(0,.381,.149))
		for s in [-1,1]:
			var wing:=Art.instance(bird,Animals.model("feathers",i),Vector3(s*.121,.26,.008))
			wing.scale.x=s
		birds.append({"body":bird,"at":Vector3((2*i-1)*3.11,.065,3.54-7.13*i),"lift":0.})
	for i in w.SITES[w.zone].size():
		var bug:=Art.instance(self,Animals.model("fly"))
		for j in 2:
			var wing:=Art.instance(bug,Animals.model("wing",(w.zone+i)%4))
			wing.scale.x=1. if j==0 else -1.
			wing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p:Vector3=w.entrances[w.SITES[w.zone][i]]
		bugs.append({"body":bug,"at":p+Vector3((1.-i%2*2)*2.65,.91,-.41)})

func patrons(dt:float,w,detail:int,wet:bool,calm:bool,watch:Vector3)->void:
	var covered:=0
	var hero:Vector3=w.local()
	for ch in guests:
		var b=ch.person
		var door:Dictionary=ch.door
		var near:bool=watch.distance_squared_to(ch.entry)<(164. if detail==0 else 484.)
		var indoors:bool=ch.wait>.0 and ch.target==1 and not door.is_empty() and b.position.distance_to(ch.route[0])<.13
		var active:bool=near and not indoors
		if b.visible!=active:
			b.visible=active
			b.animator.active=active
		if not door.is_empty():door.guest_at_door=active and b.position.distance_to(door.base)<1.49
		if not near:continue
		var previous:Vector3=b.position
		if ch.wait>0.:
			ch.wait=maxf(0.,ch.wait-dt)
		else:
			var dest:Vector3=ch.route[ch.target]
			var delta:Vector3=dest-b.position
			if delta.length()<.04:
				ch.wait=2.89 if ch.target==0 else (1.45 if ch.target==3 else 0.)
				ch.target=(ch.target+1)%ch.route.size()
			else:
				var next:Vector3=b.position.move_toward(dest,dt*1.35)
				# Step aside at the entrance. The player can always reach the pad.
				var d:=next.distance_to(hero)
				if d<1.22:
					var direction:=Vector3(1 if ch.entry.x<0. else -1,0,0)
					next+=direction*minf(1.22-d,dt*1.6)
					if dest.distance_to(hero)<1.16 and d<1.17:
						ch.wait=.68
						ch.target=(ch.target+1)%ch.route.size()
				var step:=next-previous
				if step.length_squared()>.000001:
					b.rotation.y=lerp_angle(b.rotation.y,atan2(step.x,step.z),minf(1.,dt*6.))
				b.position=next
		b.locomotion(previous.distance_to(b.position)/(3.*maxf(dt,.00001)*b.scale.z))
		if wet and active and detail>0:
			if not shade:
				shade=Parasols.new()
				add_child(shade)
			shade.cover(b,covered)
			covered+=1
		if b.moving:b.look_at_point(b.get_parent().to_global(ch.route[ch.target]+Vector3.UP))
	if shade:
		for i in range(covered,shade.rain.size()):shade.rain[i].holder.hide()

func cyclist(dt:float,hero:Vector3,watch:Vector3,enabled:bool)->void:
	if enabled and not bike:
		bike=Cycles.new()
		add_child(bike)
		bike.bicycle()
	if not bike:return
	var x:=fposmod(pedal_time*5.41+21.,66.)-33.
	var visible_here:=enabled and absf(watch.z)<19. and absf(watch.x-x)<22.
	if bike.visible!=visible_here:
		bike.visible=visible_here
		bike.process_mode=Node.PROCESS_MODE_INHERIT if visible_here else Node.PROCESS_MODE_DISABLED
	if not enabled:return
	var yielding:=absf(hero.z-1.42)<.78 and hero.x-x>0. and hero.x-x<1.69
	if not yielding:pedal_time+=dt
	bike.bike.position=Vector3(x,.049,1.42)
	if visible_here:bike.pedal(pedal_time)

func wildlife(dt:float,hero:Vector3,watch:Vector3,detail:int,still:bool,clear:bool,winter:bool)->void:
	for i in bugs.size():
		var insect:Dictionary=bugs[i]
		var b:Node3D=insect.body
		b.visible=clear and not still and not winter and (detail>0 or i%2==0) and watch.distance_squared_to(insect.at)<136.
		if not b.visible:continue
		var t:=clock*.87+i*2.35
		b.position=insect.at+Vector3(cos(t)*.77,sin(t*2.3)*.26,sin(t*1.74)*.51)
		b.rotation.y=atan2(-sin(t),cos(t*1.74))
		for j in 2:b.get_child(j).rotation.z=(1.-j*2)*(.51+.62*sin(t*12.))
	for i in birds.size():
		var f:Dictionary=birds[i]
		var b:Node3D=f.body
		b.visible=clear and (i==0 or detail>0) and watch.distance_squared_to(f.at)<184.
		if not b.visible:continue
		var t:=clock*1.08+i*2.35
		var startled:bool=not still and hero.distance_squared_to(f.at)<(7. if f.lift>0 else 3.2)
		f.lift=move_toward(f.lift,1. if startled else 0.,dt*(1.9 if startled else .75))
		var air:=smoothstep(.0,1.,f.lift)
		var leap:=maxf(0.,sin(t*3.)) if not still else 0.
		b.position=f.at+Vector3(.34*sin(t),leap*.11,.23*cos(t))+Vector3(.72*sin(t*3.),1.81+.22*cos(t*5.),-.68)*air
		b.rotation.y=t*1.14+PI*.5
		b.get_child(0).rotation.x=.74*maxf(0.,sin(t*8.))*(1.-air)
		for j in 2:b.get_child(j+1).rotation.z=(1.-j*2)*(.18+air*(.77+.84*sin(t*24.)))

func rain(g,dt:float,detail:int,wet:bool,calm:bool,dark:bool)->void:
	if not wet and not wet_floor:return
	if not wet_floor:
		wet_floor=Node3D.new()
		wet_floor.name="Reflections"
		add_child(wet_floor)
		water=ShaderMaterial.new()
		water.shader=preload("res://shaders/mirror_pool.gdshader")
		# Share the low-poly surfaces and ripples with the farm plaza.
		var src=g.showers.get_child(0)
		for i in 10:
			var p:=Vector3((i-4.5)*4.27,.064,.7 if i%2 else -.65)
			if i in [3,6]:p=Vector3(.23,.059,(i-4.5)*3.45)
			var patch:=Art.instance(wet_floor,src.mesh,p)
			patch.rotation.y=.27*sin(i*2.35)
			patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var ring:=Art.instance(patch,src.get_child(0).mesh,Vector3(.18,.012,0))
			ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			puddles.append(patch)
	soaked=move_toward(soaked,1. if wet else 0.,dt*(.24 if wet else .084))
	wet_floor.visible=wet or soaked>.035
	if not wet_floor.visible:return
	var fill:=maxf(.41 if wet else 0.,sqrt(soaked))
	if detail>0:
		water.set_shader_parameter("hero",g.player.position+Vector3.UP*.075)
		water.set_shader_parameter("wetness",fill)
		water.set_shader_parameter("water_time",clock)
		water.set_shader_parameter("dusk",float(dark))
		water.set_shader_parameter("drops",1. if wet and not calm else 0.)
	for i in puddles.size():
		var patch:MeshInstance3D=puddles[i]
		var ink:Material=water if detail>0 else null
		if patch.material_override!=ink:patch.material_override=ink
		patch.scale=Vector3(fill,1.,fill)*(.67+.51*absf(sin(i)))
		var ripple:MeshInstance3D=patch.get_child(0)
		var phase:=fposmod(clock*1.32+i*.428,1.)
		ripple.visible=wet and phase<.94 and not calm and detail>0
		if ripple.visible:ripple.scale=Vector3(.031+phase,.19,.031+phase)

func update(dt:float,g,w,detail:int,calm:bool)->void:
	var c=g.market.campaign
	var wet:bool=c.weather=="Дождь" and c.region!=2
	var dark:bool=c.evening()
	var watch:Vector3=g.focus-w.ORIGIN
	if not calm:clock+=dt
	patrons(dt,w,detail,wet,calm,watch)
	cyclist(dt,w.local(),watch,detail>0 and not calm and not wet and not dark and c.region!=2)
	wildlife(dt,w.local(),watch,detail,calm,not wet and not dark,c.region==2 or c.weather=="Снег")
	rain(g,dt,detail,wet,calm,dark)
