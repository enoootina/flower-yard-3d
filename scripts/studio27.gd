extends Control
## Cold-start gallery. Its World3D, light rig and single model belong to this
## popup. Nothing here needs a game instance or reads a save slot.
const Collection=preload("res://scripts/showcase27.gd")
const UI=preload("res://scripts/welcome_panel.gd")
const SHEETS:=28
const PAPER:=Color("#fff5db")
const OCHRE:=Color("#ffd377")
var sheet:=1
var slot:=0
var yaw:=0.
var pitch:=0.
var zoom:=1.
var centre_y:=.0
const FIGURE_PITCH:=3.0
var fingers:={}
var dragging:=false
var last:=Vector2.ZERO
var stage:=SubViewport.new()
var screen:=TextureRect.new()
var camera:=Camera3D.new()
var sweep:=MeshInstance3D.new()
var key_light:DirectionalLight3D
var fill_light:DirectionalLight3D
var rim_light:DirectionalLight3D
var rig:=Node3D.new()
var model:Node3D
var podium:=Node3D.new()
var controls:=Panel.new()
var title:Label
var tip:Label
var close:Button
var reset:Button
var selectors:=[]
var picker:ColorRect
var pick_list:ScrollContainer
var unit:=1.

func _ready()->void:
	name="Studio"
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage.name="ModelView"
	stage.own_world_3d=true
	stage.transparent_bg=true
	stage.msaa_3d=Viewport.MSAA_4X
	stage.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	add_child(stage)
	stage.add_child(rig)
	stage.add_child(podium)
	stage.add_child(camera)
	# A physical backdrop behind the model avoids canvas-order differences
	# between the OpenGL and Vulkan renderers.
	camera.add_child(sweep)
	sweep.mesh=QuadMesh.new()
	sweep.position.z=-10.
	sweep.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var studio_mat:=ShaderMaterial.new()
	studio_mat.shader=preload("res://shaders/studio_sweep.gdshader")
	sweep.material_override=studio_mat
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	camera.environment=env
	key_light=sun(Vector3(-43,-32,0),Color("#fff1da"))
	key_light.shadow_enabled=true
	key_light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance=9.
	key_light.shadow_bias=.046
	key_light.shadow_normal_bias=.93
	key_light.shadow_blur=1.6
	camera.far=11.
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_white=4.5
	env.tonemap_exposure=1.046
	fill_light=sun(Vector3(-24,43,0),Color("#eaf5ff"))
	rim_light=sun(Vector3(-35,162,0),Color("#ffe9c4"))
	plinth(1.154,-.165,.108,Color("#174c47"))
	plinth(1.18,-.099,.044,Color("#efb657"))
	plinth(1.153,-.055,.052,Color("#216952"))
	plinth(1.135,-.025,.022,Color("#e3a650"))
	plinth(1.087,-.008,.016,Color("#447e6c"))
	screen.texture=stage.get_texture()
	screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	screen.mouse_filter=Control.MOUSE_FILTER_STOP
	screen.mouse_default_cursor_shape=Control.CURSOR_DRAG
	add_child(screen)
	title=UI.caption("3D-модели",48,OCHRE)
	add_child(title)
	close=UI.make_button("Назад",back,false,36)
	reset=UI.make_button("Сбросить",reset_view,false,36)
	add_child(close)
	add_child(reset)
	tip=UI.caption("Вращайте одним пальцем, меняйте масштаб двумя",32,PAPER)
	add_child(tip)
	var frame:=UI.face(PAPER,Color("#e1ac66"),48)
	frame.shadow_size=16
	controls.add_theme_stylebox_override("panel",frame)
	add_child(controls)
	var caret:=Image.new()
	caret.load_svg_from_string('<svg width="26" height="20" xmlns="http://www.w3.org/2000/svg"><path d="M3 5L13 15L23 5" fill="none" stroke="#286451" stroke-linecap="round" stroke-linejoin="round" stroke-width="5"/></svg>')
	var arrow_down:=ImageTexture.create_from_image(caret)
	for row in 2:
		var action:=step_sheet if row==0 else step_item
		var prev:=UI.make_button("‹",action.bind(-1),row==1,73)
		var next:=UI.make_button("›",action.bind(1),row==1,73)
		var value:=UI.make_button("",choose.bind(row),false,39)
		UI.paper(value)
		value.icon=arrow_down
		value.icon_alignment=HORIZONTAL_ALIGNMENT_RIGHT
		var subtitle:=UI.caption("",27,Color("#476752"))
		for child in [prev,next,value,subtitle]:controls.add_child(child)
		selectors.append({"prev":prev,"next":next,"value":value,"subtitle":subtitle})
	resized.connect(reflow)
	show_item()

func reflow()->void:
	layout()
	# Font overrides invalidate cached text heights at the end of the frame.
	if not get_tree().process_frame.is_connected(layout):
		get_tree().process_frame.connect(layout,CONNECT_ONE_SHOT)

func sun(angles:Vector3,color:Color)->DirectionalLight3D:
	var light:=DirectionalLight3D.new()
	stage.add_child(light)
	light.rotation_degrees=angles
	light.light_color=color
	return light

func light_model()->void:
	# Skin, straw and the white linen already carry soft painted highlights.
	# Keep some headroom on those materials while preserving the rim light.
	var portrait:=sheet<=4
	camera.environment.ambient_light_color=Color("#e4e6f4") if portrait else Color("#ceddf6")
	camera.environment.ambient_light_energy=.492 if portrait else .349
	key_light.light_energy=1.151 if portrait else 1.243
	fill_light.light_energy=.278 if portrait else .203
	rim_light.light_energy=.69 if portrait else .57
	# Keep the eyes clear of the brim shadow in the wardrobe.
	key_light.rotation_degrees=Vector3(-19,-29,0) if sheet<=4 else Vector3(-43,-32,0)
	key_light.shadow_opacity=.46 if sheet<=4 else 1.
	podium.visible=sheet>4
	sweep.visible=sheet<=4
	stage.transparent_bg=sheet>4
	camera.environment.tonemap_exposure=1.046
	rim_light.rotation_degrees=Vector3(-35,162,0)
	if sheet<=4:
		var linear:=RenderingServer.get_current_rendering_method()!="gl_compatibility"
		# Warm grazing light like the study, with a large cool fill.
		# Reduce the exposure of the linen, skin and polished buckles.
		camera.environment.ambient_light_color=Color("#f7e8ee")
		camera.environment.ambient_light_energy=.411 if linear else .369
		camera.environment.tonemap_exposure=.961
		key_light.rotation_degrees=Vector3(-27,18,0)
		key_light.light_energy=.75 if linear else .457
		fill_light.rotation_degrees=Vector3(-13,-47,0)
		fill_light.light_energy=.264 if linear else .142
		rim_light.rotation_degrees=Vector3(-26,-127,0)
		rim_light.light_energy=1.24 if linear else .942
		if sheet>=2:
			# A grazing bounce lifts dark hair and models the folds of pale linen.
			camera.environment.ambient_light_energy=.389 if linear else .316
			key_light.rotation_degrees=Vector3(-27,26,0)
			key_light.shadow_opacity=.276
			key_light.shadow_bias=.027
			key_light.shadow_normal_bias=.78
			key_light.light_energy=.977 if linear else .574
			fill_light.light_energy=.22 if linear else .13
			rim_light.light_energy=1.25 if linear else .872
		else:
			key_light.shadow_bias=.046
			key_light.shadow_normal_bias=.93
	else:
		fill_light.rotation_degrees=Vector3(-24,43,0)

func plinth(radius:float,y:float,h:float,paint:Color)->void:
	var disk:=MeshInstance3D.new()
	var shape:=CylinderMesh.new()
	shape.top_radius=radius
	shape.bottom_radius=radius
	shape.height=h
	shape.radial_segments=72
	shape.rings=1
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=paint
	mat.roughness=.66
	shape.material=mat
	disk.mesh=shape
	disk.position.y=y
	disk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	podium.add_child(disk)

func _draw()->void:
	if sheet<=4:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#263449"))
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#103c35"))
	var centre:=screen.get_rect().get_center()
	var radius:=minf(screen.size.x,screen.size.y)*.65
	for i in 38:
		var u:=float(i)/37.
		draw_circle(centre,radius*(1.41-u),Color("#103c35").lerp(Color("#297868"),smoothstep(.0,1.,u)))
	for i in 24:
		var theta:=TAU*i/24.
		var pos:=centre+Vector2(cos(theta),sin(theta))*radius*(.79+.18*sin(3.1*i))
		var glow:=3.+4.*absf(sin(i*2.7))
		draw_circle(pos,glow*unit,Color("#ffde932d"))
		if i%4==0:
			for j in 4:
				var ray:=Vector2.RIGHT.rotated(j*PI*.5)
				draw_line(pos,pos+ray*glow*2.1*unit,Color("#ffe5a361"),2.8*unit,true)

func put(child:Control,x:float,y:float,w:float,h:float)->void:
	child.position=Vector2(x,y).round()
	child.size=Vector2(w,h).floor()

func fit_text(child:Control,points:int,width:float)->void:
	var font:Font=child.get_theme_font("font")
	var pt:=roundi(points*unit)
	var msg:String=child.get("text")
	var used:float=font.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
	if used>width:pt=maxi(20,floori(pt*width/used))
	child.add_theme_font_size_override("font_size",pt)

func layout()->void:
	if selectors.is_empty() or size.x<=0 or size.y<=0:return
	clear_drag()
	var wide:=size.x/size.y>1.54
	unit=minf(1.69,minf(size.x/1080.,size.y/(1090. if wide else 1520.)))
	var u:=unit
	var pad:=43.*u
	var header:=117.*u
	var bw:=249.*u
	for b in [close,reset]:
		b.custom_minimum_size.y=0.
		fit_text(b,36,bw-23.*u)
	put(close,pad,pad,bw,header)
	put(reset,size.x-pad-bw,pad,bw,header)
	fit_text(title,50,size.x-2.*(pad+bw+18.*u))
	put(title,pad+bw,pad,size.x-2.*(pad+bw),header)
	var height:=399.*u
	var width:=minf(size.x*.412,971.*u) if wide else minf(size.x-2.*pad,1101.*u)
	var top:=pad+header+20.*u
	var by:=(size.y+top-height)*.5 if wide else size.y-height-1.42*pad
	var bx:=size.x-pad-width if wide else (size.x-width)*.5
	put(controls,bx,by,width,height)
	var sw:=bx-2.*pad if wide else size.x-2.*pad
	var sh:=(size.y-pad if wide else by)-top-85.*u
	put(screen,pad,top,sw,sh)
	fit_text(tip,31,sw-14.*u)
	put(tip,pad,top+sh,sw,57.*u)
	for i in 2:
		var row:Dictionary=selectors[i]
		var y:float=(31.+178.*i)*u
		var margin:=27.*u
		var edge:=121.*u
		var first:=margin+edge+14.*u
		var free:=width-2.*first
		for b in [row.prev,row.next,row.value]:b.custom_minimum_size.y=0.
		for arrow in [row.prev,row.next]:arrow.add_theme_font_size_override("font_size",roundi(76.*u))
		put(row.prev,margin,y+27.*u,edge,edge)
		put(row.next,width-margin-edge,y+27.*u,edge,edge)
		fit_text(row.subtitle,28,free-12.*u)
		put(row.subtitle,first,y,free,41.*u)
		fit_text(row.value,39,free-87.*u)
		put(row.value,first,y+47.*u,free,105.*u)
	var pixels:=screen.size*get_viewport().get_final_transform().get_scale()
	var cap:=1490. if sheet<=4 else 1060.
	stage.size=Vector2i((pixels*minf(1.55,cap/maxf(pixels.x,pixels.y))).ceil().max(Vector2(32.,32.)))
	frame_model()
	queue_redraw()
	if is_instance_valid(picker):fit_picker()

func show_item()->void:
	if model:model.free()
	model=Collection.build(rig,sheet,slot)
	if sheet in [2,3,4]:preload("res://scripts/cast_pose.gd").stage(model,sheet,slot)
	if sheet in [2,3,4]:preload("res://scripts/portrait_surface.gd").light_wrap(model,sheet,slot)
	if sheet<=4:
		# The gallery has its own lens and rim. Do not tint the cached
		# material used by the live player or by the title preview.
		var actor=model.get_child(0)
		var materials:={}
		for piece in [actor.suit,actor.face,actor.cap]:
			var source:ShaderMaterial=piece.material_override
			if not materials.has(source):
				var copy:=source.duplicate() as ShaderMaterial
				copy.set_shader_parameter("portrait_studio",true)
				if sheet>=2:copy.set_shader_parameter("tailored_study",true)
				materials[source]=copy
			piece.material_override=materials[source]
	light_model()
	tip.text="Поворот пальцем  •  Двойное касание для приближения" if sheet<=4 else "Вращайте одним пальцем, меняйте масштаб двумя"
	selectors[0].subtitle.text="Раздел %d из %d"%[sheet,SHEETS]
	selectors[0].value.text=Collection.title(sheet)
	selectors[1].subtitle.text="Модель %d из %d"%[slot+1,Collection.count(sheet)]
	selectors[1].value.text=Collection.item_name(sheet,slot)
	reset_view()
	layout()

func step_sheet(delta:int)->void:
	sheet=wrapi(sheet-1+delta,0,SHEETS)+1
	slot=0
	show_item()

func step_item(delta:int)->void:
	slot+=delta
	if slot>=Collection.count(sheet):
		sheet=sheet%SHEETS+1
		slot=0
	elif slot<0:
		sheet=wrapi(sheet-2,0,SHEETS)+1
		slot=Collection.count(sheet)-1
	show_item()

func reset_view()->void:
	clear_drag()
	yaw=deg_to_rad(22.) if sheet==7 else 0.
	pitch=deg_to_rad(FIGURE_PITCH if sheet<=4 else 17.)
	centre_y=.0
	zoom=1.
	frame_model()

func frame_model()->void:
	var target:=Vector3(0,.88,0)
	var aspect:=float(stage.size.y)/maxf(1.,stage.size.x)
	var height:=2.73*maxf(1.,aspect)
	if sheet<=4:
		# Frame upright figures by height and leave enough room for turning
		# the backpack and full brim through a side view on narrow phones.
		target.y=.895 if sheet<=2 else .902
		height=maxf(2.123,1.29*aspect) if sheet<=2 else maxf(2.156,1.29*aspect)
		podium.scale=Vector3(.736,.85,.736)
	else:
		podium.scale=Vector3.ONE
	# Pan along camera up. At steep pitch the centre of a tall figure
	# moves less in screen space, so compensate when changing the angle.
	if sheet<=4:target.y+=centre_y
	camera.position=target+Vector3(0,sin(pitch),cos(pitch)).rotated(Vector3.UP,yaw)*6.
	camera.look_at(target)
	camera.size=height/zoom
	if sheet<=4:
		# Project the shadow onto the same studio floor at every zoom.
		var floor_y:=.5+target.y*cos(pitch)/camera.size
		var ratio:=float(stage.size.x)/maxf(1.,stage.size.y)
		sweep.scale=Vector3(camera.size*ratio,camera.size,1.)*1.003
		sweep.material_override.set_shader_parameter("floor_y",floor_y)
		sweep.material_override.set_shader_parameter("world_height",camera.size)

func clear_drag()->void:
	fingers.clear()
	dragging=false

func focus_at(previous:Vector2,current:Vector2,factor:float)->void:
	var old_zoom:=zoom
	zoom=clampf(zoom*factor,.72,2.4 if sheet<=4 else 1.91)
	if sheet<=4:
		var middle:=screen.get_global_rect().get_center().y
		var units:=camera.size/maxf(1.,screen.size.y)/maxf(.48,cos(pitch))
		var limit:=maxf(.0,1.04-1.04/zoom)
		centre_y=clampf(centre_y+units*((middle-previous.y)-(middle-current.y)*old_zoom/zoom),-limit,limit)
	frame_model()

func detail(at:Vector2)->void:
	if zoom>1.1:
		reset_view()
	else:
		focus_at(at,screen.get_global_rect().get_center(),2.23)

func orbit(delta:Vector2)->void:
	var factor:=TAU/maxf(1.,minf(screen.size.x,screen.size.y))
	yaw=wrapf(yaw-delta.x*factor,-PI,PI)
	pitch=clampf(pitch+delta.y*factor*.49,deg_to_rad(.0 if sheet<=4 else 4.),deg_to_rad(69.))
	frame_model()

func _input(e:InputEvent)->void:
	if not visible or is_instance_valid(picker):return
	var area:=screen.get_global_rect()
	if e is InputEventScreenTouch:
		if e.pressed:
			if not area.has_point(e.position):return
			if e.double_tap and sheet<=4:
				clear_drag()
				detail(e.position)
				get_viewport().set_input_as_handled()
				return
			fingers[e.index]=e.position
		elif fingers.has(e.index):fingers.erase(e.index)
		else:return
		dragging=false
	elif e is InputEventScreenDrag and fingers.has(e.index):
		var old:Vector2=fingers[e.index]
		fingers[e.index]=e.position
		if fingers.size()==1:orbit(e.position-old)
		elif fingers.size()==2:
			for id in fingers:
				if id==e.index:continue
				var previous:=old.distance_to(fingers[id])
				if previous>6.:
					focus_at((old+fingers[id])*.5,(e.position+fingers[id])*.5,e.position.distance_to(fingers[id])/previous)
	elif e is InputEventMouseButton and fingers.is_empty():
		if e.button_index==MOUSE_BUTTON_LEFT:
			if not dragging and not area.has_point(e.position):return
			if e.double_click and e.pressed and sheet<=4:detail(e.position)
			dragging=e.pressed
			last=e.position
		elif area.has_point(e.position) and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed:
				focus_at(e.position,e.position,1.113 if e.button_index==MOUSE_BUTTON_WHEEL_UP else .898)
		else:return
	elif e is InputEventMouseMotion and dragging:
		orbit(e.position-last)
		last=e.position
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.keycode:
			KEY_LEFT:step_item(-1)
			KEY_RIGHT:step_item(1)
			KEY_UP:step_sheet(-1)
			KEY_DOWN:step_sheet(1)
			KEY_HOME:reset_view()
			_:return
	else:return
	get_viewport().set_input_as_handled()

func choose(row:int)->void:
	if picker:return
	clear_drag()
	picker=ColorRect.new()
	picker.color=Color("#102c29db")
	add_child(picker)
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var frame:=Panel.new()
	frame.add_theme_stylebox_override("panel",UI.face(PAPER,Color("#e2ae61"),45))
	picker.add_child(frame)
	frame.add_child(UI.caption("Разделы" if row==0 else Collection.title(sheet),43,UI.GREEN))
	var cancel:=UI.make_button("Готово",back,false,34)
	frame.add_child(cancel)
	pick_list=ScrollContainer.new()
	pick_list.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(pick_list)
	var list:=VBoxContainer.new()
	list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",10)
	pick_list.add_child(list)
	var selected:Button
	for i in (SHEETS if row==0 else Collection.count(sheet)):
		var label:=Collection.title(i+1) if row==0 else Collection.item_name(sheet,i)
		var active:=i==(sheet-1 if row==0 else slot)
		var b:=UI.make_button("%02d    %s"%[i+1,label],select.bind(row,i),active,36)
		if active:selected=b
		else:UI.paper(b)
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		list.add_child(b)
	fit_picker()
	pick_list.ensure_control_visible.call_deferred(selected)

func fit_picker()->void:
	var w:=minf(size.x-84.*unit,896.*unit)
	var h:=minf(size.y-126.*unit,1441.*unit)
	var frame:Panel=picker.get_child(0)
	put(frame,(size.x-w)*.5,(size.y-h)*.5,w,h)
	var bw:=217.*unit
	var margin:=29.*unit
	var top:=112.*unit
	fit_text(frame.get_child(0),42,w-bw-4.*margin)
	put(frame.get_child(0),margin,margin,w-bw-3.*margin,top)
	fit_text(frame.get_child(1),34,bw-28.*unit)
	put(frame.get_child(1),w-bw-margin,margin,bw,top)
	put(pick_list,margin,top+2.*margin,w-2.*margin,h-top-3.25*margin)
	for b in pick_list.get_child(0).get_children():
		b.custom_minimum_size.y=108.*unit
		fit_text(b,36,w-5.*margin)

func select(row:int,index:int)->void:
	if not is_instance_valid(picker):return
	if row==0:
		sheet=index+1
		slot=0
	else:slot=index
	back()
	show_item()

func back()->void:
	if picker:
		picker.hide()
		picker.queue_free()
		picker=null
		return
	hide()
	queue_free()
