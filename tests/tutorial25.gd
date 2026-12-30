extends "res://tests/first17.gd"
## Play through the first gate on a disposable new farm with actual taps.
## Existing stock, sales, costs and the gate decide when each stage changes.
func layout(q)->void:
	var r:Rect2=q.banner.get_global_rect()
	var button:Button=q.lesson.skip
	check(button.is_visible_in_tree() and r.encloses(button.get_global_rect()),"Skip is visible")
	for item in [q.title,q.purpose,q.detail,q.cta,q.badge]:
		if not item.visible:continue
		check(not item.get_global_rect().intersects(button.get_global_rect()),"Skip and labels are separate")
		if item is Label:
			var face:Font=item.get_theme_font("font")
			var points:int=item.get_theme_font_size("font_size")
			var text_height:=face.get_multiline_string_size(item.text,HORIZONTAL_ALIGNMENT_LEFT,item.size.x,points).y
			check(text_height<=item.size.y+2.,"Visible text "+str([item.text,text_height,item.size.y]))
	check(q.contains(button.get_global_rect().get_center()),"Skip is excluded from joystick")

func preference()->void:
	var g=farm()
	var q=g.first17
	await settle(12)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	for shape in [Vector2i(344,882),Vector2i(608,648),Vector2i(898,392),Vector2i(432,768)]:
		root.size=shape
		await settle()
		for compact in [false,true]:
			g.controls.depot_near=compact
			q.timer=0.
			q.tick(0.)
			await settle()
			layout(q)
			check(q.purpose.text.begins_with("Шаг 1/5"),"New order on every layout")
	check(q.lesson.ring.visible and q.lesson.ring.position.distance_to(q.plan.here)<.16,"First harvest is highlighted")
	q.c.profile.calm=true
	q.tick(.3)
	var before:Vector3=q.lesson.ring.scale
	q.tick(.3)
	check(q.lesson.ring.scale==before,"Reduced motion keeps the landmark still")
	var wallet:int=q.m.money
	await tap(q.lesson.skip)
	check(not q.banner.visible and not q.lesson.ring.visible and not q.enabled(),"Hide both hints on touch")
	check(g.controls.finger==-1 and not q.nav.target.is_finite() and not q.ui.modal.visible,"No navigation or menu on skip")
	check(q.m.money==wallet and q.c.sold[0]==0,"Skip cannot pay or fulfill goals")
	q.m.saving=false
	g.free()
	await settle()
	g=farm()
	await settle(12)
	q=g.first17
	check(not q.enabled() and not q.banner.visible,"Remember skip on restart")
	q.ui.show_page("Настройки")
	await settle()
	var button:Button
	for b in q.ui.body.find_children("*","Button",true,false):
		if b.get_meta("option24","")=="Подсказки":button=b
	check(is_instance_valid(button),"Direct setting for guidance")
	if button:
		await tap(button)
		check(q.enabled() and q.ui.modal.visible and not q.lesson.ring.visible,"Re-enable in place")
		await tap(q.ui.return_button)
		await settle(12)
		check(q.banner.visible and q.lesson.stage==1,"Resume current lesson")
		await tap(q.lesson.skip)
		check(not q.enabled(),"Normal size skip")
	q.m.saving=false
	g.free()
	await settle()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func first_order()->void:
	var g=farm()
	var q=g.first17
	await settle(13)
	check(q.lesson.stage==1 and q.plan.kind=="gather","First task")
	await tap(q.banner)
	for i in 420:
		await physics_frame
		if q.lesson.stage==2 and not q.nav.target.is_finite():break
	check(q.lesson.stage==2 and q.plan.carried(0)>=2 and q.c.sold[0]==0,"One tap collects the first pair and stops before sale")
	check(not q.ui.modal.visible and q.m.money==30,"Gathering did not spend money")
	var seen:=[1,2]
	var modal:=false
	var settle_at:=0
	var actions:=1
	var before_expansion:=-1
	var last:=""
	for t in 3900:
		await physics_frame
		if q.ui.modal.visible:
			modal=true
			break
		if q.c.sector==1:break
		if q.lesson.stage not in seen:
			seen.append(q.lesson.stage)
			layout(q)
		if q.lesson.stage==5:before_expansion=q.m.money
		if q.nav.target.is_finite() or q.approach.is_finite():continue
		var goal:String=q.plan.kind+str(q.plan.here)
		if t<settle_at and goal==last:continue
		if q.plan.kind=="sell" and q.plan.at(q.plan.here,1.08):continue
		settle_at=t+100
		last=goal
		actions+=1
		await tap(q.banner)
	check(seen==[1,2,3,4,5],"Walk through all five steps "+str(seen))
	check(not modal and q.c.sold[0]>0 and q.m.shops[1].open and q.c.sector==1,"Collect proceeds, pay for stall and open gate without menus")
	check(before_expansion>=0 and q.m.money==before_expansion,"No fee at the first gate")
	print("Touches to first expansion ",actions)
	await settle(24)
	check(q.lesson.stage==0 and q.enabled() and not q.purpose.text.begins_with("Шаг"),"Feedback adapts beyond the tutorial")
	q.m.saving=false
	g.free()
	await settle()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func run()->void:
	root.size=Vector2i(390,850)
	await preference()
	await first_order()
	print("Tutorial25 checks ",checks," failures ",failures)
	if not failures:print("PASS: live onboarding, direct first sale, ground marker, five stages and saved skip")
	quit(1 if failures else 0)
