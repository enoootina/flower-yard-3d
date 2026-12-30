extends "res://tests/input16.gd"

func run()->void:
	var phone:=Vector2i(390,850)
	var tablet:=Vector2i(608,648)
	root.size=phone
	await farm()
	current_scene=g
	m.campaign.guild.state.done=1
	m.campaign.guild.remember()
	var fleet=g.edition.cargo.d.fleet
	for mode in ["focus","resize","drag","tap"]:
		ui.close()
		fleet.clear()
		m.money=5000
		root.size=phone
		await settle(9)
		ui.show_page("Автопарк")
		await settle(9)
		var b=find_button("Купить")
		var pos:Vector2=b.get_global_rect().get_center()
		finger(pos,true)
		await settle(4)
		match mode:
			"focus":
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				await settle()
				root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			"resize":
				root.size=tablet
				await settle(10)
				pos=b.get_global_rect().get_center()
			"drag":
				drag(pos,pos+Vector2.RIGHT*185)
				pos+=Vector2.RIGHT*185
		await settle()
		finger(pos,false)
		await settle(4)
		if mode=="tap":
			check(fleet.size()==1 and m.money<5000,"regular purchase")
		else:
			check(fleet.is_empty() and m.money==5000,"cancel purchase after "+mode)
	m.saving=false
	g.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	await settle()
	if failures==0:print("PASS: interrupted purchase, resizing, dragging and ordinary tap")
	quit(1 if failures else 0)
