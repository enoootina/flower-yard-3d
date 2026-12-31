extends CanvasLayer
## Keep Back local to the current layer. A paused game stays resident with
## the exact position, jobs, orders and cart until Resume is pressed.
var g
var menu
var pause_key:=Button.new()
var used_at:=-300
func setup(game)->void:
	g=game
	layer=96
	process_mode=Node.PROCESS_MODE_ALWAYS
	g.add_child(self)
	if not g.persist_trade and not g.has_meta("test_back"):
		set_process_input(false)
	get_tree().quit_on_go_back=false
	var hud=g.controls
	hud.add_child(pause_key)
	pause_key.tooltip_text="Пауза"
	pause_key.focus_mode=Control.FOCUS_NONE
	pause_key.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var symbol:=Image.new()
	symbol.load_svg_from_string('<svg width="44" height="44" xmlns="http://www.w3.org/2000/svg"><g fill="#285845"><rect x="7" y="5" width="11" height="34" rx="4"/><rect x="26" y="5" width="11" height="34" rx="4"/></g></svg>')
	pause_key.icon=ImageTexture.create_from_image(symbol)
	for state in ["normal","hover","pressed"]:pause_key.add_theme_stylebox_override(state,hud.audio_button.get_theme_stylebox(state))
	pause_key.pressed.connect(pause)
	pause_key.anchor_left=.5
	pause_key.anchor_right=.5
	fit()
	get_viewport().size_changed.connect(fit)
func fit()->void:
	var h=g.controls
	h.audio_button.offset_left=-430
	h.audio_button.offset_right=-342
	pause_key.offset_left=-527
	pause_key.offset_right=-439
	pause_key.offset_top=38+h.inset.y
	pause_key.offset_bottom=118+h.inset.y
	var half:float=get_viewport().get_visible_rect().size.x*.5
	if half-h.inset.x<537. or (h.inset.x>12 and half<580.):
		pause_key.offset_left=-442
		pause_key.offset_right=-342
		pause_key.offset_top=130+h.inset.y
		pause_key.offset_bottom=218+h.inset.y
func paused()->bool:return is_instance_valid(menu) and menu.visible
func pause()->void:
	if paused() or g.controls.modal_open() or g.valley.kit.photo or g.valley.portable.waiting:return
	if g.estate.chosen>=0 or g.valley.editor.active:return
	g.controls.release()
	g.expansion.nav.stop()
	g.book.cancel_pointers()
	g.book.clear_panel()
	g.market.life.stop_help()
	g.player.motion_input=Vector2.ZERO
	menu=preload("res://scripts/welcome_panel.gd").new()
	menu.paused_game=g
	menu.dismissed.connect(resume)
	add_child(menu)
	get_tree().paused=true
func resume()->void:
	get_tree().paused=false
	g.controls.release()
	g.book.cancel_pointers()
func back()->void:
	var ui=g.market.region_menu
	if paused():menu.back()
	elif g.valley.portable.waiting or g.valley.kit.photo:return
	elif ui.modal.visible:ui.back()
	elif g.controls.panel.visible:
		g.controls.panel.hide()
		g.controls.sync_modal()
	elif g.book.open:g.book.clear_panel()
	elif g.valley.editor.active:g.valley.editor.stop()
	elif g.estate.chosen>=0:g.estate.cancel_edit()
	elif g.expansion.world.active:
		if g.expansion.world.riding:pause()
		else:g.expansion.exit_world()
	elif g.estate.rooms.active:g.estate.rooms.leave()
	elif g.valley.outlands.riding:pause()
	elif g.estate.inside:g.estate.leave()
	elif g.book.porch_target.is_finite() or g.book.free or absf(g.book.bearing)>.001:g.book.reset_view()
	else:pause()
func dispatch()->void:
	# Android may emit both a window notification and a key event.
	var now:=Time.get_ticks_msec()
	if now-used_at<200:return
	used_at=now
	back()
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree() and g==get_tree().current_scene:dispatch()
func _input(e:InputEvent)->void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE and g==get_tree().current_scene:
		get_viewport().set_input_as_handled()
		dispatch()
func _exit_tree()->void:
	if paused() and get_tree():get_tree().paused=false
