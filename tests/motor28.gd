extends SceneTree
const Motor=preload("res://scripts/motor28.gd")

func _init()->void:
	var catalog:={12:[0,1,2,3,4,5],13:[0,1,2,3,4,5,6,7],21:[1],22:[2,4,7,8]}
	var success:=true
	for sheet in catalog:
		for slot in catalog[sheet]:
			var model:=Motor.model(sheet,slot,2.)
			var b:=model.get_aabb()
			print("model ",sheet,"/",slot," ",b," tris=",model.surface_get_array_index_len(0)/3)
			if not b.is_finite() or not is_equal_approx(b.size.x,2.) or absf(b.position.y)>.001 or b.size.z<.3:success=false
	var vessel:=Node3D.new()
	vessel.add_child(MeshInstance3D.new())
	vessel.rotation.y=PI/2
	vessel.position=Vector3(-9.72,0,1.4)
	Motor.delivery(vessel)
	Motor.drive(vessel,-9.72)
	var body:MeshInstance3D=vessel.get_child(0)
	var bounds:AABB=vessel.transform*body.transform*body.get_aabb()
	print("parked truck ",bounds)
	if bounds.position.x< -12.02 or bounds.end.z>2.27 or body.get_node("RoadWheels").get_child_count()!=10:success=false
	for i in 8:
		var pos:=vessel.position+Motor.crate_offset(i)
		if absf(vessel.position.y+.013+2.5265*Motor.TRUCK_SCALE-pos.y)>.014:success=false
	vessel.free()
	quit(0 if success else 1)
