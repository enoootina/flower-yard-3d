extends "res://tests/startup.gd"
## Capture the actual interactive controls and 3D viewport in the shipped menu.
func shot(key:String)->void:
	await settle(4)
	if DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	check(pic and pic.save_png("res://build/yard26-studio-"+key+".png")==OK,key)

func run()->void:
	DirAccess.make_dir_recursive_absolute("res://build")
	change_scene_to_file("res://scenes/title.tscn")
	await settle()
	await shot("title")
	var host:=current_scene
	host.open_studio()
	await settle()
	var studio=host.popup
	for sample in [[1,0,"hero"],[7,0,"warehouse"],[10,0,"peonies"],[25,1,"dairy"],[4,0,"visitor"],[20,0,"greenhouse"],[28,5,"flower"],[13,7,"lorry"],[13,3,"bike"],[6,1,"lamb"],[11,0,"florist"],[23,0,"palace"],[27,1,"mill"],[18,0,"teahouse"],[13,2,"jeep"]]:
		studio.sheet=sample[0]
		studio.slot=sample[1]
		studio.show_item()
		await shot(sample[2])
	studio.back()
	await settle()
	if failures==0:print("PASS: live gallery controls")
	quit(1 if failures>0 else 0)
