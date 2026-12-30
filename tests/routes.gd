extends "res://tests/organic_campaign.gd"
# Follow in-world hints on foot, including the well and lights. No inventory setup.
func run()->void:
	seed(781)
	savepath="user://route-%d.cfg"%Time.get_ticks_usec()
	for action in ["ui_left","ui_right","ui_up","ui_down"]:InputMap.action_set_deadzone(action,0.)
	load_farm()
	g.set_process(true)
	var v=g.voyage
	var start:Vector3=p.position
	for id in 5:
		if failed:break
		check(v.unlocked(id),"locked destination")
		ui.show_page("Путешествия")
		v.enter(id)
		check(v.active and v.state.stage==0 and v.state.stock.count(0)==3,"empty expedition")
		ui.show_page("Путешествия")
		ui.close()
		var t:=clock
		while v.state.stage<3 and not failed:
			var dest:Vector3=v.target()
			if dest.is_finite():
				var delta:Vector3=v.ORIGIN+dest-p.position
				delta.y=0.
				steer(delta)
			else:steer(Vector3.ZERO)
			await step()
			check(clock-t<460*HZ,"stuck "+str(v.state)+" goal "+str(dest)+" at "+str(p.position-v.ORIGIN))
		steer(Vector3.ZERO)
		print("Route ",v.NAMES[id]," time ",float(clock-t)/HZ," steps ",v.state.stage," sold ",v.state.sent)
		v.leave()
		check(p.position.is_equal_approx(start),"restored farm location")
		await wait_here(.2)
		start=p.position
	var funds:int=m.money
	m.save_game()
	m.saving=false
	g.free()
	load_farm()
	check(g.voyage.progress()==15 and c.profile.gems==30 and m.money==funds,"passport and awards reload")
	print("FAILED" if failed else "PASS: five destinations, fifteen stages on foot, processing, sales and shared journal")
	m.saving=false
	g.free()
	DirAccess.remove_absolute(savepath)
	quit(1 if failed else 0)
