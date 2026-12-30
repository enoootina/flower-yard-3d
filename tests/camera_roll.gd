extends SceneTree
# Run with a real renderer. Use an isolated, temporary album.
func _initialize()->void:call_deferred("run")
func run()->void:
	var g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	g.trade_save_path="user://camera-%d"%OS.get_process_id()
	root.add_child(g)
	g.valley.start(0)
	var kit=g.valley.kit
	var out:String=kit.file(0)
	kit.pose=1
	await kit.snap()
	if kit.photo or kit.picture==null or not g.controls.get_parent().visible or not FileAccess.file_exists(out):
		push_error("Missing photo or HUD")
		quit(1)
		return
	var pic:=Image.load_from_file(out)
	if pic.is_empty() or pic.get_width()<=1 or pic.get_height()<=1 or pic.get_pixel(4,4)==pic.get_pixel(pic.get_width()/2,pic.get_height()/2):
		push_error("Blank image")
		quit(1)
		return
	print("PASS: saved in-game photo, decoded and returned controls, pixels ",pic.get_size())
	DirAccess.remove_absolute(out)
	g.free()
	quit()
