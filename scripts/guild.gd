extends RefCounted
## The construction tier stays capped at 7 so old prices, stall unlocks and
## expeditions remain compatible. The displayed chapter continues through 30.
const Book=preload("res://scripts/commissions.gd")
var m
var state:={"done":0,"progress":{},"elapsed":0.0,"history":[]}
var c:
	get:return m.campaign
var selected:=-1
func setup(owner)->void:
	m=owner
func prepare()->void:
	if not c.profile.has("guild_best"):c.profile.guild_best=[0,0,0]
	if not c.profile.has("guild_totals"):c.profile.guild_totals={}
	if not c.profile.has("guild_badges"):c.profile.guild_badges=[]
	for i in 3:
		if c.profile.mastered[i]:c.profile.guild_best[i]=maxi(7,c.profile.guild_best[i])
		if i!=c.region:
			var slot:Dictionary=c.slots.get(i,{}).get("campaign",{})
			c.profile.guild_best[i]=maxi(c.profile.guild_best[i],slot.get("level",0) if not slot.get("free",false) else 7+int(slot.get("guild_save",{}).get("done",0)))
	remember()
func remember()->void:
	if not c.profile.has("guild_best"):return
	c.profile.guild_best[c.region]=maxi(c.profile.guild_best[c.region],cleared())
func cleared()->int:return 7+int(state.done) if c.free else c.level
func number()->int:return mini(30,cleared()+1)
func finished()->bool:return c.free and state.done>=23
func active()->bool:return c.free and not finished()
func arc()->int:return Book.ARCS[c.region][clampi(state.done,0,22)]
func name_of(level:int)->String:
	if level<8:return c.district_name(level-1)
	return Book.LOCAL[Book.ARCS[c.region][level-8]][c.region]
func title()->String:return "Легенда края" if finished() else name_of(number())
func score(i:int)->int:
	var n:int=c.profile.get("guild_best",[0,0,0])[i]
	if c.profile.mastered[i]:n=maxi(n,7)
	if c.region==i:return maxi(n,cleared())
	return maxi(n,int(c.slots.get(i,{}).get("campaign",{}).get("level",0)))
func reputation()->int:return Book.stars(score(c.region))
func total()->int:return score(0)+score(1)+score(2)
func stars(n:int)->String:return "★".repeat(n)+"☆".repeat(5-n)
func current(key:String)->int:return state.progress.get(key,0)
func award()->int:return 7 if number()==30 else (4 if number() in Book.THRESHOLDS else 2)
func claimable()->bool:
	if not is_instance_valid(m):return false
	var got:Array=c.profile.get("guild_badges",[])
	var all:Dictionary=c.profile.get("guild_totals",{})
	for row in Book.BADGES:
		if row[0] not in got and int(all.get(row[0],0))>=row[1]:return true
	return false
func collect(id:int)->void:
	if id<0 or id>=Book.BADGES.size():return
	var row:Array=Book.BADGES[id]
	if c.profile.guild_badges.has(row[0]) or int(c.profile.guild_totals.get(row[0],0))<row[1]:return
	c.profile.guild_badges.append(row[0])
	c.change_gems(5)
	m.audio.cue("coin")
	m.save_game()
	m.region_menu.rebuild()
func observe(key:String,n:=1)->void:
	if n<=0 or not m or not m.initialized:return
	if not c.profile.has("guild_totals"):return
	var totals:Dictionary=c.profile.guild_totals
	if key in Book.LABELS:
		totals[key]=int(totals.get(key,0))+n
		m.dirty=true
	if not active():return
	state.progress[key]=current(key)+n
	m.dirty=true
func entry(i:int)->String:
	var row:Array=Book.GOALS[arc()]
	return row[i*2]
func required(i:int)->int:
	var row:Array=Book.GOALS[arc()]
	var base:int=row[i*2+1]
	if base<3 or entry(i) in ["friend","offspring","freight","party"]:return base
	return base+floori(float(base)*(c.region*.13+minf(.30,c.prestige*.05)))
func buyers()->int:
	# Customers, unlike currency, don't get a x4 winter multiplier.
	return roundi((45+state.done*6+floori(state.done*.1)*10)*(1.+.10*c.region))
func income()->int:
	return roundi((4500.+state.done*730.)*[1.,2.5,4.][c.region]*(1.+.20*c.prestige))
func ratio(i:int)->float:return minf(1.,float(current(entry(i)))/required(i))
func seal(n:int)->float:
	if n==2:return minf(1.,maxf(float(current("buyer"))/buyers(),float(current("earn"))/income()))
	return maxf(ratio(n*2),ratio(n*2+1))
func percent()->int:
	if finished():return 100
	if not active():return 0
	var base:=floori(100.*(seal(0)+seal(1)+seal(2))/3.)
	return m.game.edition.story.progress(base) if m.game and m.game.edition.ready else base
func goal_text(i:int)->String:
	var k:=entry(i)
	return "%s   %d/%d"%[Book.LABELS[k],mini(required(i),current(k)),required(i)]
func next_hint()->String:
	if finished():return "Легенда края"
	if m.game and m.game.edition.ready:
		var step:String=m.game.edition.story.next_hint()
		if not step.is_empty():return step
	for pair in 2:
		if seal(pair)<1.:return goal_text(pair*2+(1 if ratio(pair*2+1)>ratio(pair*2) else 0))
	if seal(2)<1.:
		if float(current("earn"))/income()>=float(current("buyer"))/buyers():return "Выручка %d/%d"%[current("earn"),income()]
		return "Покупатели %d/%d"%[current("buyer"),buyers()]
	return "Заберите награду"
func prize_money()->int:
	return (number()*35+100)*(1+c.region)+50*int(c.profile.talents[1])
func resolve()->bool:
	if not active() or percent()!=100:return false
	var prize:=award()
	var coins:=prize_money()
	var stamps:=[]
	for pair in 2:stamps.append(entry(pair*2+(0 if ratio(pair*2)>=1. else 1)))
	stamps.append("buyer" if current("buyer")>=buyers() else "earn")
	state.history.append({"time":roundi(state.elapsed),"stamps":stamps})
	state.done+=1
	selected=-1
	state.elapsed=0.
	state.progress={}
	c.victory_dismissed=false
	remember()
	c.change_gems(prize)
	m.change_money(coins)
	c.celebration=5.
	m.audio.cue("win")
	c.announce(("Легенда края" if finished() else "Открыт уровень "+str(number()))+"   ·   +%d ●   +%d 💎"%[coins,prize])
	m.save_game()
	return true

func aim_nearest_ready(valley,prefix:String,timers:Array)->void:
	var selected:=""
	var wait_time:=INF
	var travel:=INF
	for i in timers.size():
		var id:=prefix+str(i)
		if not valley.outlands.points.has(id):continue
		var remaining:=maxf(0.,float(timers[i]))
		var distance:float=valley.local().distance_squared_to(valley.outlands.points[id])
		if remaining<wait_time or (remaining==wait_time and distance<travel):
			wait_time=remaining
			travel=distance
			selected=id
	if selected=="":return
	valley.aim(valley.outlands.points[selected])
	if wait_time>0.:
		var message:="Фрукты созреют через %d с" if prefix=="tree" else "Домик освободится через %d с"
		valley.e.say(message%ceili(wait_time),2.7)

func go(key:String)->void:
	var ui=m.region_menu
	var valley=m.game.valley
	if m.game.expansion.world.active:m.game.expansion.exit_world()
	if key in Book.LINKS:
		var zone_id:int=Book.LINKS[key]
		if zone_id>=valley.ZONES.size():return
		if valley.zone!=zone_id:valley.start(zone_id)
		else:ui.close()
		if key=="fish":valley.fishing_spot()
		if zone_id>=3 and "outlands" in valley:
			var dest:String={"juice":"press","greenhouse":"glass","lakefish":"fish","boat":"pier","treasure":"pier","drive":"garage"}.get(key,key)
			if key=="fruit":aim_nearest_ready(valley,"tree",valley.outlands.d.trees)
			elif key=="cabin":aim_nearest_ready(valley,"cabin",valley.outlands.d.rent)
			elif valley.outlands.points.has(dest):valley.aim(valley.outlands.points[dest])
		return
	if valley.zone>=0:valley.leave()
	if key in Book.SPECIAL:ui.show_page("Праздники")
	elif key=="freight":ui.show_page("Поставки")
	elif key=="contract":ui.show_page("Заказы 📜")
	elif key=="bloom":ui.mark(m.game.climate.bed.position)
	elif key in ["remote","delivery"]:ui.show_page("Смена на ферме")
	else:ui.show_page("Долина")
func marker(key:String)->String:
	if key in Book.LINKS:
		var id:int=Book.LINKS[key]
		var zones:Array=m.game.valley.ZONES
		if id<zones.size():return zones[id]
	if key in Book.SPECIAL:return "Праздничная площадь"
	return {"remote":"Смена на ферме","delivery":"Смена на ферме","freight":"Погрузка","contract":"Доска заказов","bloom":"Сезонная клумба"}.get(key,"Долина")
func bar(ui)->void:
	var rank:=reputation()
	var line=ui.info("%s   %s   ·   %s"%[stars(rank),Book.RANKS[rank],c.REGIONS[c.region]],26)
	line.add_theme_color_override("font_color",Color("#ffdd8e"))
func option(ui,i:int)->void:
	var k:=entry(i)
	var b=ui.button(ui.body,"",go.bind(k))
	var cb:=func():
		var pair:=int(i/2)
		b.text=("✓ " if ratio(i)>=1. else "")+goal_text(i)+"\n"+marker(k)
		b.disabled=seal(pair)>=1.
		if ratio(i)>=1.:b.add_theme_color_override("font_disabled_color",Color("#b7f4b1"))
	cb.call()
	ui.task_readouts.append(cb)
func panel(ui)->void:
	bar(ui)
	m.game.edition.story.campaign(ui)
	if finished():
		ui.info("Все 30 уровней пройдены",34)
		ui.info("Теперь можно продолжать свободную игру, открыть другую ферму или начать новый сезон.")
	else:
		ui.info("Ур. %d/30   ·   %s"%[number(),title()],32)
		ui.info(Book.BRIEFS[arc()],25)
		m.game.expansion.current_site(ui)
		var status=ui.info("",25)
		var cb:=func():
			status.text="Рынок   ·   "+("✓ " if seal(2)>=1. else "")+"%d/%d покупателей или %d/%d монет"%[mini(buyers(),current("buyer")),buyers(),mini(income(),current("earn")),income()]
		cb.call()
		ui.task_readouts.append(cb)
		for j in 2:
			ui.info(["1. Местный заказ   ·   любой вариант","2. Помощь соседям   ·   любой вариант"][j],26)
			option(ui,j*2)
			option(ui,j*2+1)
		ui.info("Засчитываются действия с начала уровня. Для награды выполните по одному заданию в каждой паре и цель рынка. Срока нет.",24)
		ui.info("Награда   ·   %d монет и %d 💎"%[prize_money(),award()])
	ui.button(ui.body,"Все 30 уровней  ·  Награды",ui.show_page.bind("Путь фермы"))
func route_menu(ui)->void:
	bar(ui)
	ui.info("Путь фермы   ·   %d/30"%cleared(),32)
	ui.info("Звёзды за 7, 12, 18, 24 и 30 уровней дают по 3% к обычным продажам. Лучшая репутация остаётся после смены сезона.",24)
	ui.button(ui.body,"К текущему заданию",ui.show_page.bind("Кампания"))
	ui.button(ui.body,"Новые достижения   ·   %d/8"%c.profile.guild_badges.size(),ui.show_page.bind("Знаки отличия"))
	for ch in Book.CHAPTERS.size():
		var start:=Book.first_level(ch)
		var finish:=Book.last_level(ch)
		var opened:=ch==(Book.chapter(number()) if selected<0 else selected)
		var label:="Глава %d   ·   %s\nУровни %d–%d"%( [ch+1,Book.CHAPTERS[ch],start,finish] )
		ui.button(ui.body,label,fold.bind(ch))
		if not opened:continue
		for k in range(start,finish+1):
			var suffix:=""
			if k<=cleared():
				var seconds:int=c.stage_history.get(k-1,[0,0])[0] if k<=7 else (state.history[k-8].time if state.history.size()>=k-7 else 0)
				if seconds>0:suffix="  ·  %d мин %02d с"%[int(seconds/60),seconds%60]
			var txt:=("✓ " if k<=cleared() else ("→ " if k==number() else ""))+str(k)+"   "+name_of(k)+suffix
			if k>=8:txt+="\n"+m.game.expansion.title(k)
			var l=ui.info(txt,25)
			if k==number() and not finished():l.add_theme_color_override("font_color",Color("#ffda89"))
func fold(n:int)->void:
	selected=n
	m.region_menu.rebuild()
func medal_menu(ui)->void:
	ui.info("Знаки отличия   ·   на всех фермах",29)
	for i in Book.BADGES.size():
		var row:Array=Book.BADGES[i]
		var got:bool=row[0] in c.profile.guild_badges
		var title:String=Book.STAMPS[i]+"   ·   "+("Получено" if got else "+5 💎")+"\n"+Book.LABELS[row[0]]+"   %d/%d"%[mini(row[1],c.profile.guild_totals.get(row[0],0)),row[1]]
		ui.button(ui.body,title,collect.bind(i)).disabled=got or int(c.profile.guild_totals.get(row[0],0))<row[1]
	ui.button(ui.body,"Назад",ui.show_page.bind("Путь фермы"))
