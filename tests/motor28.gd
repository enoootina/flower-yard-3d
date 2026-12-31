extends SceneTree
const Motor=preload("res://scripts/motor28.gd")
const CATALOG:={12:[0,1,2,3,4,5],13:[0,1,2,3,4,5,6,7],21:[1],22:[2,4,7,8]}
var checks:=0
var failures:=0

func check(passed:bool,what:String)->void:
	checks+=1
	if not passed:
		failures+=1
		push_error(what)

func showroom()->void:
	var stand:=Node3D.new()
	for sheet in CATALOG:
		for slot in CATALOG[sheet]:
			var model:=Motor.model(sheet,slot,2.)
			var b:=model.get_aabb()
			var name_tag:="%d/%d"%[sheet,slot]
			check(b.is_finite() and is_equal_approx(b.size.x,2.) and absf(b.position.y)<.001 and b.size.z>.3,"Footprint "+name_tag)
			check(model.surface_get_array_index_len(0)>3000 and model.surface_get_material(0) is ShaderMaterial,"Indexed body "+name_tag)
			var art:=Motor.display(stand,sheet,slot)
			check(art.mesh==Motor.model(sheet,slot,2.14) and art.scale.is_equal_approx(Vector3.ONE*art.scale.x),"Shared, uniformly scaled model "+name_tag)
	stand.free()

func freight()->void:
	var vessel:=Node3D.new()
	var body:=MeshInstance3D.new()
	vessel.add_child(body)
	vessel.rotation.y=PI/2
	vessel.position=Vector3(-9.72,0,1.4)
	Motor.delivery(vessel)
	Motor.delivery(vessel)
	var wheels:=body.get_node("RoadWheels")
	check(body.get_child_count()==4 and wheels.get_child_count()==10,"Five axles, one wheel rig after refresh")
	var footprint:AABB=vessel.transform*body.transform*body.get_aabb()
	check(footprint.position.x>Motor.RAMP.x+.705 and footprint.end.z<2.27,"Truck clears ramp and loading aisle")
	check((vessel.basis*body.basis).z.normalized().is_equal_approx(Vector3.LEFT),"Cab faces the exit")
	var tray:MeshInstance3D=body.get_node("TailLift")
	var blind:MeshInstance3D=body.get_node("CargoShutter")
	check(blind.visible and blind.scale.z==1.,"Closed empty trailer")
	var loading:=Motor.loading(true,0.,0.)
	Motor.shutter(vessel,loading)
	check(not blind.visible and loading==1.,"Open hatch for active freight")
	var lift:AABB=Transform3D(vessel.basis,Vector3.ZERO)*body.transform*tray.transform*tray.get_aabb()
	var rack_y:=Motor.SILL+tray.position.y*Motor.TRUCK_SCALE
	var roof_y:=Motor.SILL+Motor.HATCH_Y*Motor.TRUCK_SCALE
	check(is_equal_approx(Motor.apron().get_aabb().end.y,Motor.APRON_TOP),"Level loading bay")
	var payload:Array[AABB]=[]
	for i in 8:
		var transform:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*Motor.CRATE_SCALE),Motor.crate_offset(i))
		var box:=transform*Motor.produce_box().get_aabb()
		check(absf(box.position.y-rack_y)<.001 and box.position.x>lift.position.x and box.end.x<lift.end.x and box.position.z>lift.position.z and box.end.z<lift.end.z,"Crate %d supported by rack"%i)
		check(box.position.y<roof_y and box.end.y>roof_y and box.end.y-roof_y<.1,"Box sits inside trailer")
		for placed in payload:check(not placed.intersects(box),"Crate %d overlaps another crate"%i)
		payload.append(box)
	for i in 12:
		var open:=Motor.loading(true,5.-i*.06,i*.06)
		Motor.shutter(vessel,open)
		var tallest:=Motor.crate_offset(0,open).y+(.152+.415*1.082)*Motor.CRATE_SCALE
		var lid:AABB=body.transform*blind.transform*blind.get_aabb()
		check(not blind.visible or tallest<lid.position.y,"Lower goods before closing shutter")
	check(blind.visible and blind.scale.z==1. and tray.position.y<1.5,"Sealed on departure")
	Motor.shutter(vessel,Motor.loading(false,0.,0.))
	check(blind.visible and blind.scale.z==1.,"No open hatch without goods")
	var first:Node3D=wheels.get_child(0)
	var angle:=first.rotation.x
	Motor.drive(vessel,vessel.position.x)
	check(is_equal_approx(vessel.position.y,Motor.APRON_TOP),"Even ground under truck")
	check(is_equal_approx(angle,first.rotation.x),"Wheels stay still at the loading bay")
	for step in 19:
		var previous:=vessel.position.x
		vessel.position.x-=.33
		Motor.drive(vessel,previous)
		check(not is_equal_approx(first.rotation.x,angle),"Wheel turns on departure at step %d"%step)
		angle=first.rotation.x
		for wheel in wheels.get_children():
			var center:Vector3=vessel.transform*body.transform*wheel.position
			var ground:=center.y-Motor.TYRE_RADIUS*Motor.TRUCK_SCALE
			check(absf(ground-Motor.SILL-Motor.deck(center.x))<.001,"Tyre follows ramp at step %d"%step)
	check(is_zero_approx(vessel.position.y),"Chassis settles beyond the bridge")
	vessel.free()

func _init()->void:
	showroom()
	freight()
	if not failures:print("PASS: ",checks," checks, 19 vehicle models, cargo placement, departure and wheel contact")
	quit(0 if not failures else 1)
