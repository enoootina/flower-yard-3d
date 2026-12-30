extends RefCounted
## Compact shortcuts to familiar actions in the district and trading pages.
const Paper=preload("res://scripts/paper17.gd")

static func row(parent:Control)->HBoxContainer:
	var line:=HBoxContainer.new()
	line.add_theme_constant_override("separation",10)
	parent.add_child(line)
	return line

static func action(ui,line:Control,title:String,handler:Callable,active:=false)->Button:
	var b:Button=ui.button(line,title,handler)
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y=92.
	b.focus_mode=Control.FOCUS_NONE
	Paper.skin(b,Paper.LEAF if active else Color("#e1efd9"),Paper.PINE if active else Color("#acd2a8"),Paper.PALE if active else Paper.INK,21,5,8)
	Paper.weight(b,29 if ui.c.profile.get("ui15",1)==2 else 26,true)
	return b

static func link(ui,line:Control,title:String,key:String)->Button:
	var b:=action(ui,line,title,ui.show_page.bind(key))
	b.set_meta("target",key)
	return b

static func switch(ui,dest:String,keys:Dictionary)->void:
	# Siblings belong to one destination. Keep the original Back target,
	# even when an individual page was opened through a shortcut.
	if not ui.modal.visible or not keys.has(ui.page) or not keys.has(dest) or ui.page==dest:return
	ui.scroll.scroll_vertical=0
	ui.show_page(dest,true)

static func peer(ui,line:Control,title:String,key:String,keys:Dictionary)->Button:
	var b:=action(ui,line,title,switch.bind(ui,key,keys),key==ui.page)
	b.set_meta("target",key)
	return b

static func peers(ui,pages:Dictionary)->void:
	var line:=row(ui.body)
	for target in pages:peer(ui,line,pages[target],target,pages)
