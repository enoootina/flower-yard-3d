extends "res://tests/startup.gd"
## Verify the actual GPU input for every live face. Reconstruct the
## vertex positions at both ends of a smile and a blink without a GPU.
const Visual=preload("res://scripts/character_visual.gd")

class Worker:
	extends Node3D
	var rest:=""

func geometry(actor:Visual,label:String)->void:
	var head:Mesh=actor.face.mesh
	var arrays:=head.surface_get_arrays(0)
	var xyz:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ink:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var changes:PackedByteArray=arrays[Mesh.ARRAY_CUSTOM0]
	check(changes.size()==xyz.size()*8 and head.get_surface_count()==1,label+" packed face")
	if changes.size()!=xyz.size()*8:return
	var lenses:=0
	var left:=0
	var lo:=Vector2(INF,INF)
	var hi:=Vector2(-INF,-INF)
	var lips:=0
	var brows:=0
	var cheeks:=0
	var valid:=true
	for i in xyz.size():
		var p:=xyz[i]
		var delta:=Vector3(changes.decode_half(i*8),changes.decode_half(i*8+2),changes.decode_half(i*8+4))
		valid=valid and delta.is_finite() and delta.length()<.068
		if ink[i].y>2.85:
			lenses+=1
			if p.x<0.:left+=1
			if absf(absf(p.x)-.056)<.005:
				hi.x=maxf(hi.x,p.y)
				lo.x=minf(lo.x,p.y)
				hi.y=maxf(hi.y,p.y+delta.y)
				lo.y=minf(lo.y,p.y+delta.y)
		elif ink[i].y>1. and absf(delta.y)>.002:lips+=1
		elif p.y>.175 and p.z>.04 and absf(delta.y)>.0001:brows+=1
		elif p.y>.087 and p.y<.119 and absf(p.x)>.044 and absf(delta.y)>.0001:cheeks+=1
	check(valid,label+" bounded morph")
	check(lenses==202 and left==101,label+" both eyes open in joy")
	check(hi.x-lo.x>.019 and hi.y-lo.y<.009,label+" lid closes over iris")
	check(lips>20 and cheeks>0,label+" mouth and cheeks move together")
	if actor.role!="farmer":check(brows>0,label+" brows move")

func inspect(job:String,index:int)->void:
	var holder:=Worker.new()
	root.add_child(holder)
	var actor:=Visual.new()
	holder.add_child(actor)
	actor.dress(job,index)
	if job=="customer":actor.greet()
	var label:=job+str(index)
	actor.play_face(.01)
	for i in 18:actor.play_face(1./60.)
	actor.expression("joy")
	actor.play_face(.085)
	check(actor._face_drive.w>.05 and actor._face_drive.w<.95,label+" in-between smile")
	check(actor.face.material_override.get_shader_parameter("face_motion")==actor._face_drive,label+" live shader")
	for i in 16:actor.play_face(1./60.)
	check(actor._pose=="joy" and actor._weight==1.,label+" reaches full joy")
	geometry(actor,label)
	var held:Mesh=actor.face.mesh
	actor._next_blink=.011
	var low:=false
	var mid:=false
	for i in 21:
		actor.play_face(1./60.)
		low=low or actor._lid>.97
		mid=mid or (actor._lid>.22 and actor._lid<.84)
	check(low and mid and actor._lid<.17 and actor.face.mesh==held,label+" independent blink")
	actor.look_at_point(actor.face.global_transform*Vector3(1.,.148,1.),.36)
	for i in 9:actor.play_face(1./60.)
	check(actor._gaze.x>.15,label+" follows right")
	actor.look_at_point(actor.face.global_transform*Vector3(-1.,.148,1.),.36)
	for i in 9:actor.play_face(1./60.)
	check(actor._gaze.x<-.15,label+" follows left")
	actor.expression("sad")
	for i in 46:actor.play_face(1./60.)
	check(actor._pose=="sad" and actor._weight==1.,label+" disappointment")
	actor.expression("sip")
	for i in 27:actor.play_face(1./60.)
	check(actor._pose=="sip" and actor._weight==1. and actor._lid>=.35,label+" sip")
	actor.expression("smile")
	for i in 33:actor.play_face(1./60.)
	check(actor._pose==("welcome" if job=="customer" else "smile"),label+" recovers")
	if job in ["seller","gatherer","porter"]:
		actor._next_blink=3.
		holder.rest="sleep"
		for i in 29:actor.play_face(1./60.)
		check(actor.blinking and actor._lid==1. and actor._pose=="smile",label+" asleep")
		holder.rest=""
		for i in 29:actor.play_face(1./60.)
		check(not actor.blinking and actor._lid<.2,label+" awake")
	actor.play_face(.12,true)
	check(actor._gaze==Vector2.ZERO and actor._lid==.0,label+" calm")
	holder.free()

func live_world()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_process(false)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	var m=g.market
	m.audio.set_enabled(false)
	m.campaign.profile.calm=false
	m.campaign.profile.detail=2
	var worker=m.hire("gatherer")
	worker.actions=m.crew.limit(worker)-1
	m.crew.record(worker)
	g.edition.town.refresh_staff()
	m.campaign.hired_artisans["mill"]=true
	m.staff_workshop("mill",worker)
	g.focus=worker.position
	for i in 45:g.living15.tick(1./60.)
	check(g.player.body._animated_face,"live farmer")
	check(worker.skin.blinking and worker.rest=="sleep","sleep persists during visibility refreshes")
	check(m.artisans.mill._animated_face,"workshop artisan")
	m.crew.wake(worker)
	for i in 40:g.living15.tick(1./60.)
	check(not worker.skin.blinking,"wake after rest")
	g.free()

func run()->void:
	for job in ["farmer","gatherer","seller","porter","driver","mill","kettle","jam","perfume"]:
		inspect(job,-1)
	for index in 12:inspect("customer",index)
	live_world()
	print("PASS" if failures==0 else "FAIL",": ",checks," expression checks, 21 faces, ",failures," failures")
	quit(1 if failures>0 else 0)
