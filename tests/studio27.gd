extends "res://tests/startup.gd"
# Exercise the gallery through real title and touch controls before starting
# any farm. An isolated slot stays absent throughout the preview.
var sizes:=[Vector2i(432,768),Vector2i(800,510),Vector2i(728,540),Vector2i(390,850),Vector2i(608,648),Vector2i(898,392),Vector2i(832,832),Vector2i(360,900)]

func gesture(at:Vector2,phase:int,id:=0)->void:
	var event=InputEventScreenDrag.new() if phase==0 else InputEventScreenTouch.new()
	event.position=root.get_final_transform()*at
	event.index=id
	if phase:event.pressed=phase==1
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func geometry(view)->void:
	var bounds:=root.get_visible_rect()
	var rect:Rect2=view.screen.get_global_rect()
	check(bounds.encloses(rect) and rect.size.x>320 and rect.size.y>320,"model area "+str([bounds,rect]))
	var all:=[view.title,view.reset,view.close,view.tip,view.screen]
	for row in view.selectors:
		for key in ["prev","next","subtitle","value"]:
			var child:Control=row[key]
			check(view.controls.get_global_rect().encloses(child.get_global_rect()),"model selector inside card "+str([root.size,key]))
			all.append(child)
	var seen:=[]
	for node in all:
		var r:Rect2=node.get_global_rect()
		check(bounds.encloses(r),"viewport "+str([root.size,node.name,r]))
		for other in seen:
			check(not r.intersects(other.get_global_rect()),"overlap "+str([root.size,node.name,r,other.name,other.get_global_rect()]))
		seen.append(node)

func run()->void:
	root.size=sizes[0]
	change_scene_to_file("res://scenes/title.tscn")
	await settle()
	var title=current_scene
	check(not ResourceLoader.has_cached("res://scripts/studio27.gd"),"model viewer stays unloaded at cold start")
	for size in sizes:
		root.size=size
		await settle()
		var link:Rect2=title.models.get_global_rect()
		check(title.picture.get_global_rect().encloses(link) and not title.control_column.get_global_rect().intersects(link),"gallery button in cover "+str(size))
	root.size=sizes[0]
	await settle()
	await tap(title.models)
	var view=title.popup
	check(is_instance_valid(view),"tap model gallery")
	if not is_instance_valid(view):quit(1);return
	check(view.sheet==1 and view.slot==0 and view.camera.current and is_instance_valid(view.model),"first heroine")
	for size in sizes:
		root.size=size
		await settle()
		geometry(view)
	var center:Vector2=view.screen.get_global_rect().get_center()
	await gesture(center,1)
	await gesture(center+Vector2(173,63),0)
	await gesture(center+Vector2(173,63),-1)
	check(absf(view.yaw)>.2 and view.pitch>deg_to_rad(3.),"finger orbit")
	await gesture(center,1)
	await gesture(center+Vector2(80,0),1,1)
	await gesture(center+Vector2(136,0),0,1)
	await gesture(center+Vector2(136,0),-1,1)
	await gesture(center,-1)
	check(view.zoom>1.3 and view.fingers.is_empty(),"pinch and release")
	await tap(view.reset)
	check(view.zoom==1. and view.yaw==0. and is_equal_approx(view.pitch,deg_to_rad(3.)),"reset")
	var face:=center-Vector2(0,view.screen.size.y*.32)
	view.detail(face)
	check(view.zoom>2. and view.centre_y>.38,"double tap centres face")
	view.focus_at(center,center-Vector2(0,60),1.)
	check(view.centre_y<.56,"pinch pans toward boots")
	view.detail(face)
	check(view.zoom==1. and view.centre_y==0.,"return to full height")
	await tap(view.selectors[1].next)
	check(view.sheet==2 and view.slot==0,"next model across sections")
	await tap(view.selectors[1].next)
	check(view.sheet==2 and view.slot==1,"next costume")
	await tap(view.selectors[0].prev)
	check(view.sheet==1 and view.slot==0,"previous sheet")
	await tap(view.selectors[0].value)
	check(is_instance_valid(view.picker),"open section list")
	if is_instance_valid(view.picker):
		var list=view.pick_list.get_child(0)
		check(list.get_child_count()==28,"all sections")
		await tap(list.get_child(6))
		check(view.sheet==7 and view.slot==0 and view.yaw>.3,"warehouse angle")
	await tap(view.selectors[0].value)
	var last_section:Button=view.pick_list.get_child(0).get_child(27)
	view.pick_list.ensure_control_visible(last_section)
	await settle()
	await tap(last_section)
	check(view.sheet==28,"scroll to the final sheet")
	await tap(view.selectors[1].value)
	await tap(view.pick_list.get_child(0).get_child(5))
	check(view.sheet==28 and view.slot==5,"pick last item")
	await tap(view.selectors[1].value)
	title.back()
	await settle()
	check(not is_instance_valid(view.picker) and view.visible,"system back closes only the picker")
	var first:Vector2i=Vector2i(view.sheet,view.slot)
	var models:=0
	var sections:={}
	while not (models>0 and Vector2i(view.sheet,view.slot)==first) and models<350:
		sections[view.sheet]=true
		check(view.model.get_child_count()>0 and view.model.global_transform.is_finite() and view.rig.get_child_count()==1,"single live model "+str([view.sheet,view.slot]))
		check(not view.selectors[1].value.text.is_empty(),"named model")
		view.step_item(1)
		models+=1
		if models%12==0:await process_frame
	check(sections.size()==28 and models>=180 and models<350,"catalogue wraps once")
	await tap(view.close)
	check(not is_instance_valid(title.popup) and title.ready_farm==null,"close without starting")
	await tap(title.models)
	title.back()
	await settle()
	check(not is_instance_valid(title.popup) and not FileAccess.file_exists(path),"system back and untouched save")
	print("Studio ",models," models, ",checks," checks, ",failures," failures")
	if failures==0:print("PASS: cold gallery, adaptive views, rotation, zoom, choices and return")
	quit(1 if failures else 0)
