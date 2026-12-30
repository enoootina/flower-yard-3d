extends SceneTree
# Boundary checks. Input events are deliberately injected here. The station,
# shopping, route, breeding and visitor actions have separate integration tests.
var g
var c
var m
var ui
var file:="user://guild_%d.cfg"%OS.get_process_id()
var checks:=0
var bad:=0
func _initialize():call_deferred("run")
func check(cond:bool,message:String):
	checks+=1
	if not cond:
		bad+=1
		if bad<10:push_error(message)
func spawn():
	g=load("res://scenes/garden.tscn").instantiate()
	g.trade_save_path=file
	root.add_child(g)
	g.set_physics_process(false)
	g.set_process(false)
	g.player.set_physics_process(false)
	m=g.market
	m.audio.set_enabled(false)
	ui=m.region_menu
	c=m.campaign
func reload():
	m.saving=false
	g.free()
	spawn()
func run():
	var cfg:=ConfigFile.new()
	cfg.set_value("farm","campaign",{"free":true,"level":6,"sector":4,"fountain":3,"royal":[0,0,0]})
	cfg.set_value("farm","layout_version",2)
	cfg.set_value("farm","avenues_version",1)
	cfg.set_value("farm","money",11999)
	cfg.set_value("atlas","profile",{"mastered":[true,true,true],"unlocked":[true,true,true],"gems":71})
	check(cfg.save(file)==OK,"fixture")
	spawn()
	check(c.guild.number()==8 and c.guild.total()==21 and c.percent()==0 and c.free and m.money==11999,"legacy festival")
	check(c.profile.gems==71 and c.guild.reputation()==1,"legacy reputation")
	ui.show_page("Кампания")
	check(not ui.next_level_button.visible,"prior victory is not a new task")
	ui.close()
	var fake=c.guild.Book
	var titles:={}
	for region in 3:
		c.region=region
		g.expansion.data.made.clear()
		g.expansion.data.stock.clear()
		g.edition.story.d.loads.clear()
		g.edition.story.d.through=7
		m.TYPES=c.GOODS[region]
		c.guild.state={"done":0,"elapsed":0.,"history":[],"progress":{}}
		var order:=[]
		for level in range(8,31):
			var a=c.guild
			check(a.number()==level and (c.percent()==0 if level%5 else c.percent()>0 and c.percent()<20),"chapter number and reset")
			check(not titles.has(a.title()),"distinct regional title")
			titles[a.title()]=true
			order.append(a.arc())
			check(c.guild.Book.chapter(level) in [1,2,3,4,5],"chapter grouping")
			var prize:int=a.award()
			var gems:int=c.profile.gems
			var stamp:int=c.guild.cleared()
			for i in 4:
				check(a.entry(i) in fake.LABELS and a.required(i)>0,"objective label and amount")
			var one:int=level%2
			var two:int=2+region%2
			c.trail_event(a.entry(one),a.required(one))
			if level%2:c.on_revenue(a.income())
			else:
				for i in a.buyers():c.retail(i%8,1)
			c.trail_event(a.entry(two),a.required(two)-1)
			c.advance()
			check(c.guild.cleared()==stamp and c.percent()<100,"no premature win")
			if level in [8,17,29]:
				var before:int=c.percent()
				m.save_game()
				reload()
				a=c.guild
				check(c.region==region and a.number()==level and c.percent()==before,"partial reload")
			c.trail_event(a.entry(two))
			check(c.percent()<100,"first batch gates progress")
			g.expansion.data.made[level]=1
			g.expansion.data.stock[level]=10
			g.edition.story.deliver(g.edition.story.chapter(),level)
			ui.show_page("Кампания")
			ui.refresh()
			check(c.percent()==100 and ui.next_level_button.visible,"visible advance")
			ui.advance()
			c.advance()
			check(c.guild.cleared()==level and c.profile.gems==gems+prize,"exactly one award")
			check(c.guild.state.history.size()==level-7 and c.guild.reputation()==fake.stars(level),"history or star")
			if level%5==0:
				ui.show_page("Путь фермы")
				for j in 6:c.guild.fold(j)
				ui.close()
				await process_frame
		order.sort()
		check(order==range(23),"all 23 commissions unique")
		check(c.guild.finished() and c.percent()==100 and c.guild.title()=="Легенда края","final")
		m.save_game()
		reload()
		check(c.guild.finished() and c.guild.score(region)==30,"end survives reload")
		print("Region ",region," · ",order.size()," chapters · stars ",c.guild.reputation()," · checks ",checks)
	check(c.guild.total()==90,"full history all three regions")
	ui.show_page("Кампания")
	check(not ui.next_level_button.visible,"no duplicate reward")
	for reward in range(fake.BADGES.size()):
		var item:Array=fake.BADGES[reward]
		c.trail_event(item[0],item[1])
		var before:int=c.profile.gems
		ui.show_page("Знаки отличия")
		c.guild.collect(reward)
		c.guild.collect(reward)
		check(c.profile.gems==before+5,"badge once")
	check(not c.guild.claimable() and c.profile.guild_badges.size()==8,"all badges")
	ui.close()
	# Check the actual city order, including a save between the three steps.
	c.sector=4
	m.goods=[10,10,10,10,10,10,10,10]
	g.fair.launch(0,true)
	check(g.fair.data.id==0 and m.goods[3]==0 and m.goods[1]==2 and m.goods[7]==7,"city shipment")
	g.fair.advance()
	m.save_game()
	reload()
	check(g.fair.data.grand and g.fair.data.step==1,"grand event persists")
	var total:int=c.profile.guild_totals.get("grand",0)
	g.fair.advance()
	g.fair.advance()
	check(c.profile.guild_totals.grand==total+1,"grand order")
	test_reserve()
	test_import()
	m.saving=false
	g.free()
	for suffix in ["",".valley-2.cfg",".valley-4.cfg",".roundtrip"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file+suffix))
	print("Guild checks ",checks," failures ",bad)
	print("PASS: regional tasks, all alternatives mapped, market thresholds, festival upgrade, mobile file transfer format and reload" if bad==0 else "FAILED")
	quit(0 if bad==0 else 1)
func test_import():
	m.save_game()
	var pick=g.valley.portable
	var coins:int=m.money
	var ref=pick.pack(file)
	check(ref.begins_with("YARD13|"),"portable export")
	check(not pick.stage(ref.left(-3),file+".roundtrip"),"truncation rejected")
	check(not pick.stage(ref+"oops",file+".roundtrip"),"trailing data rejected")
	check(not pick.stage("invalid",file+".roundtrip"),"non-save rejected")
	var copy=g.valley.kit
	m.change_money(1122)
	pick.finish(ref)
	check(ui.page=="Восстановление" and copy.pick==4 and m.money==coins+1122,"review before replacing")
	check(copy.restore(),"portable restore")
	reload()
	check(m.money==coins and c.guild.total()==90 and c.profile.guild_badges.size()==8,"restored file")
	g.valley.kit.pick=2
	check(g.valley.kit.restore(),"safety copy")
	reload()
	check(m.money==coins+1122,"undo imported save")
	print("Transfer bytes ",ref.length())

func test_reserve()->void:
	g.fair.effect=0.
	m.storage_tier=0
	m.goods=[0,5,0,3,0,0,0,2]
	c.reserve=false
	c.reserve_order=false
	c.active=-1
	g.fair.reserve(0,true)
	check(g.fair.need(3)==7 and g.fair.need(1)==3 and g.fair.need(7)==1,"bank partial shipment")
	check(m.goods[3]==0 and m.goods[1]==0 and m.goods[7]==0,"park incoming items")
	m.goods[3]=9
	check(m.retail_stock(3)<=2 and c.available(3,true)==2,"protect reserved stock")
	m.save_game()
	reload()
	check(c.delivery_reserve(3)==7,"reservation after reload")
	g.fair.pack()
	check(m.goods[3]==2 and g.fair.need(3)==0,"keep excess free")
	m.goods[3]=10
	g.fair.cancel_reserve()
	check(not g.fair.data.has("packing") and m.goods[3]==10 and c.refunds[3]==10,"refund kept when full")
	m.goods[3]=0
	c.return_goods()
	check(c.refunds.is_empty() and m.goods[3]==10 and m.goods[7]==2,"partial refunds conserved")
	g.fair.reserve(0,false)
	check(g.fair.ready_for(0,false) and not g.fair.ready_for(0,true),"only booked party can launch")
	g.fair.launch(0,false)
	check(m.goods[3]==5 and not g.fair.data.has("packing"),"no double charge")
	m.hire("gatherer")
	var count:=0
	var old:int=c.profile.stats[3]
	for b in g.bushes:
		if b.visible:
			b.infest()
			count+=1
	c.profile.patrol=false
	m.patrol(10.)
	check(g.bushes[0].infested,"off switch")
	c.profile.patrol=true
	for i in count:m.patrol(9.)
	check(count>0 and not g.bushes.any(func(b):return b.visible and b.infested),"reopen infested farm")
	check(c.profile.stats[3]==old,"patrol does not farm rewards")
