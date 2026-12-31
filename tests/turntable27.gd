extends "res://tests/startup.gd"
## Capture the shipped gallery controls, lighting, geometry and scale.
## Drive the public orbit/zoom state along a repeatable camera path.
func run()->void:
	change_scene_to_file("res://scenes/title.tscn")
	await settle(12)
	await tap(current_scene.models)
	var view=current_scene.popup
	for sample in [[1,0,124],[7,0,128],[10,0,58],[11,2,54],[20,0,54],[6,1,55],[13,3,58],[4,0,58],[28,5,60]]:
		view.sheet=sample[0]
		view.slot=sample[1]
		view.show_item()
		var start_yaw:float=view.yaw
		var n:int=sample[2]
		print("Shot ",sample[0],"/",sample[1]," frame ",Engine.get_process_frames())
		check(view.model.get_child_count()>0,"Visible model")
		for i in n:
			var u:=float(i)/float(n-1)
			var ease:=smoothstep(.046,.963,u)
			if sample[0] in [1,7]:
				view.yaw=start_yaw+TAU*ease
				view.pitch=deg_to_rad(17.+9.*sin(TAU*u))
				view.zoom=1.+(.069 if sample[0]==1 else -.07)*sin(PI*u)
			else:
				view.yaw=.59*sin(TAU*ease)
				view.pitch=deg_to_rad(17.+5.*sin(TAU*u))
				view.zoom=1.+.046*sin(PI*u)
			view.frame_model()
			await process_frame
	await settle(8)
	if failures==0:print("PASS: live gallery reel")
	quit(1 if failures>0 else 0)
