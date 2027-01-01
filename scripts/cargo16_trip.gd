extends Node3D
## A visualisation of the persisted route, independent of player collisions
## and tile streaming. Re-entering a district resumes the current leg.
const Fleet=preload("res://scripts/district15_fleet.gd")
const Porter=preload("res://scripts/character_visual.gd")
const LANE:=-1.01
const CRATE:=.55
var car:Node3D
var porter:Node3D
var boxes:=[]
var reaching:=false
var previous_elapsed:=.0

func build(index:int)->void:
	name="DeliveryTruck%d"%(index+1)
	car=Fleet.build_car(self,0)
	car.get_child(0).mesh=Fleet.part("haul",index+1)
	porter=Porter.new()
	add_child(porter)
	porter.dress("porter")
	porter.scale=Vector3.ONE*1.14
	for i in 9:
		var box:=Fleet.instance(self,Fleet.part("box"))
		box.scale=Vector3.ONE*CRATE
		boxes.append(box)
	hide_truck()

func hide_truck()->void:
	if visible:
		hide()
		porter.animator.active=false
		reaching=false

# Ease into and out of the loading bay without slowing the entire route.
func motion(f:float)->float:
	var ease:=.14
	if f<ease:return f*f/(2.*ease*(1.-ease))
	if f>1.-ease:return 1.-(1.-f)*(1.-f)/(2.*ease*(1.-ease))
	return (f-.5*ease)/(1.-ease)

func farm_path(f:float)->void:
	# Round the corner between the warehouse spur and the northern highway.
	var dist:=f*43.64
	position=Vector3(-11.59,.033,-5.45)
	if dist<6.7:
		position.z-=dist
		rotation.y=0.
	elif dist<9.056:
		var angle:=(dist-6.7)/1.50
		position+=Vector3(1.50*(1.-cos(angle)),0,-6.7-1.50*sin(angle))
		rotation.y=-angle
	else:
		position=Vector3(-10.09+dist-9.056,.033,-13.65)
		rotation.y=-PI*.5

func place(world,from:int,to:int,f:float)->bool:
	var first:int=world.region(from)
	var last:int=world.region(to)
	var zone:int=world.zone if world.active else -1
	if first!=last:
		var depart:=f<.5
		if (first if depart else last)!=zone:return false
		f=f*2. if depart else f*2.-1.
		if zone<0:
			farm_path(f)
			return true
	elif zone!=first:return false
	var start:float=world.site_position(from).x if first==zone else -29.
	var end:float=world.site_position(to).x if last==zone else 29.
	if from==to:end=23.4
	position=world.ORIGIN+Vector3(lerpf(start,end,f),.064,LANE)
	rotation.y=PI*.5 if end<start else -PI*.5
	return true

func animate_truck(game,t:Dictionary,from:int,to:int,elapsed:float)->void:
	var world=game.expansion.world
	var fraction:=motion(clampf((elapsed-2.)/(t.duration-4.),0.,1.))
	if not place(world,from,to,fraction):
		hide_truck()
		return
	if game.player.position.distance_squared_to(position)<1.07 and fraction>0. and fraction<1.:
		hide_truck()
		return
	show()
	scale=Vector3.ONE*(.78 if world.active else .74)
	var at_bay:=fraction<=0. or fraction>=1.
	var arm:=clampf(minf(elapsed,t.duration-elapsed)*.5,0.,1.)
	var side:=signf(rotation.y) if world.active else 1.
	if at_bay:
		porter.show()
		porter.animator.active=true
		var step:=smoothstep(.72,1.,arm)
		var before:=porter.position.z
		porter.position=Vector3(side*1.447,0,lerpf(1.52,-.411,step))
		porter.rotation.y=PI if fraction<.5 else 0.
		# Measure in the truck's local frame, so its map scale cancels.
		var dt:=elapsed-previous_elapsed
		var distance:=absf(porter.position.z-before) if reaching and dt>.00001 else 0.
		porter.locomotion(distance/(3.*maxf(dt,.00001)*porter.scale.z))
		previous_elapsed=elapsed
		if not reaching:
			porter.handoff()
			reaching=true
	else:
		reaching=false
		porter.hide()
		porter.animator.active=false
	Fleet.spin(car,0,0.,0.,fraction*t.duration)
	for j in boxes.size():
		var box:MeshInstance3D=boxes[j]
		box.visible=at_bay and j<t.load
		if not box.visible:continue
		# Load through the rear door. Inside the enclosed box body the
		# parcels are hidden until the opposite leg unloads them again.
		var bed:=Vector3((j%2-.5)*.381,.83,.761)
		var k:int=t.load-1-j
		var pile:=Vector3(side*(2.18+.54*(k%2)),.197+floorf(k*.25)*.414,.50+.5*(int(k*.5)%2))
		var lift:=smoothstep(.0,1.,clampf((arm*.98-.035)*1.32*(t.load+1.)*.5-j*.5,0.,1.))
		box.position=pile.lerp(bed,lift)+Vector3.UP*(.79*sin(PI*lift))
		box.visible=lift<1.
