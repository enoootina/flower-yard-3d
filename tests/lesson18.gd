extends "res://tests/menu17.gd"
## Real viewport taps. All fixtures and balances are private to the test.
func read_card(node:Node,b:Control=null)->void:
	# Collapsed goal rows have no layout until expanded.
	if node is Control and not node.is_visible_in_tree():return
	super.read_card(node,b)

func hud_layout()->void:
	var guide=g.first17
	var hud=g.controls
	for dims in [Vector2i(390,850),Vector2i(432,768),Vector2i(608,648),Vector2i(898,392)]:
		root.size=dims
		await settle()
		hud.inset.y=52.
		g.estate.mini.arrange()
		for state in 5:
			hud.depot_near=state==1
			hud.pad_title="Выдача заполнена" if state in [2,4] else ""
			c.boost=8. if state>=3 else 0.
			guide.timer=0.
			guide.tick(0.)
			await settle()
			var r:Rect2=guide.banner.get_global_rect()
			check(guide.banner.is_visible_in_tree() and root.get_visible_rect().encloses(r),"Visible "+str([state,dims]))
			check(not r.intersects(g.estate.mini.get_global_rect()),"Map clear")
			check(not r.intersects(g.book.launch.get_global_rect()),"Drawer clear")
			check(hud.boost_in_heading()==(state==4),"Bonus can coexist with station status")
			if state:check(r.position.y>=282+hud.inset.y,"Stock strip clear")
			check("Заказ" in guide.purpose.text,"Reason for current trip")
			var shown:=[]
			for item in [guide.title,guide.purpose,guide.detail,guide.badge,guide.cta]:
				if not item.visible:continue
				var child:Rect2=item.get_global_rect()
				check(r.encloses(child),"Within guide "+str([item.name,child,r]))
				for other in shown:check(not child.intersects(other),"Guide overlap "+str([child,other]))
				shown.append(child)
		c.boost=0.
		hud.pad_title=""
		hud.update_insets()
		g.estate.mini.arrange()

func shortcuts()->void:
	var guide=g.first17
	ui.home()
	await settle()
	var b:Button=ui.body.find_child("DirectAction",true,false)
	check(b and b.text.begins_with("Идти"),"Immediate walk in home menu")
	await tap(b)
	check(not ui.modal.visible and g.expansion.nav.target.is_finite(),"One tap to peonies")
	g.expansion.nav.stop()
	c.profile.auto15=false
	ui.home()
	await settle()
	b=ui.body.find_child("DirectAction",true,false)
	check("Метка" in b.text,"Manual route labelled")
	await tap(b)
	check(not ui.modal.visible and c.focus.is_finite() and not g.expansion.nav.target.is_finite(),"Manual marker without movement")
	c.focus=Vector3.INF
	c.profile.auto15=true
	ui.home()
	await settle()
	b=ui.body.find_child("DirectAction",true,false)
	c.sold[0]=2
	m.money=m.pads.open1.remaining
	b.pressed.emit()
	check(ui.modal.visible and not g.expansion.nav.target.is_finite(),"A late tap cannot buy a stall")
	c.sold[0]=0
	m.money=30
	ui.show_page("Первые шаги")
	await settle()
	layout()
	check("После продажи" in words(ui.body),"Purchase checklist before the first sale")
	c.sold[0]=2
	m.money=42
	ui.refresh()
	check("не хватает 8 мон." in words(ui.body) and not "Заберите монеты" in words(ui.body),"No instruction to collect an empty till")
	m.treasury.set_amount(13)
	ui.refresh()
	check("Заберите монеты" in words(ui.body),"Collect real proceeds")
	m.treasury.set_amount(0)
	c.sold[0]=0
	m.money=30
	c.record_collection(0,2)
	ui.refresh()
	check("✓" in words(ui.body),"Actions checked from actual inventory")
	ui.close()

func levels()->void:
	for region in 3:
		c.region=region
		m.TYPES=c.GOODS[region]
		c.profile.ui15=2
		root.size=[Vector2i(390,850),Vector2i(608,648),Vector2i(898,392)][region]
		c.free=false
		ui.all_goals=region==1
		m.earned=36
		c.guild.state.done=0
		for i in 7:
			c.level=i
			m.refresh_pads()
			ui.show_page("Кампания")
			await settle()
			layout()
			var content:=words(ui.body)
			check("Задачи" in content and "Выручка" in content and str(c.challenge(c.GOALS[i])) in content,"True regional target")
			check(ui.body.get_node("NextAction").visible,"Level action")
			ui.close()
		c.free=true
		m.earned=0
		for n in range(8,31):
			c.guild.state.done=n-8
			c.guild.state.progress={}
			g.expansion.data.made.clear()
			ui.show_page("Кампания")
			await settle()
			layout()
			var b:Button=ui.body.get_node("DistrictAction")
			check(g.expansion.title(n) in b.text,"First enterprise "+str(n))
			g.expansion.data.made[n]=1
			ui.refresh()
			if n%5==0:check("К заказу" in b.text,"Chapter order "+str(n))
			else:
				var a=c.guild
				check(a.goal_text(0) in b.text,"First local choice")
				a.observe(a.entry(1),a.required(1))
				ui.refresh()
				check(a.goal_text(2) in b.text,"Alternative closes whole first pair")
				a.observe(a.entry(2),a.required(2))
				ui.refresh()
				check("Вернуться к продажам" in b.text,"Market still needed")
				a.observe("earn",a.income())
				ui.refresh()
				check(ui.next_level_button.visible and not ui.body.get_node("DistrictAction").visible,"Claim via either market goal")
			ui.close()

func run()->void:
	g=load("res://scenes/garden.tscn").instantiate()
	g.persist_trade=false
	root.add_child(g)
	g.set_physics_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	c=m.campaign
	await settle()
	await hud_layout()
	await shortcuts()
	await levels()
	g.free()
	print("Lesson18 checks ",checks," taps ",taps," failures ",bad)
	if not bad:print("PASS: guide insets, direct and manual routes, stale taps, live checklists, all 90 regional level panels")
	quit(1 if bad else 0)
