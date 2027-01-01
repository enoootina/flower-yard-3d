extends RefCounted
const District=preload("res://scripts/district_art.gd")
var market
const NAMES:=["Ася","Лев","Ира","Мирон","Соня","Марк","Тома","Федя","Вера","Макс","Зоя","Тимур","Лиза","Пётр","Яна","Глеб","Аня","Стас","Варя","Коля"]
const ROLES:={"gatherer":"Сборщик","porter":"Грузчик","seller":"Продавец"}
const SKILLS:=["Скороход · шаг +15%","Проворство · пауза −25%","Выносливость · +15 дел"]
const PERSONALITY:=["Общительный","Терпеливый","Любознательный","Энергичный"]
const GRADES:=["Ученик","Помощник","Специалист","Мастер","Наставник"]
const MILESTONES:=[12,36,80,150]
func introduce(w,index:int,data:Dictionary={})->void:
	w.set_meta("assignment",clampi(data.get("assignment",0),0,3))
	w.set_meta("personality",clampi(data.get("personality",index%4),0,3))
	w.set_meta("xp",maxi(0,data.get("xp",0)))
	w.set_meta("grade",clampi(data.get("grade",0),0,4))
	var label:String=NAMES[index%NAMES.size()]
	w.set_meta("worker_name",data.get("worker_name",label))
	var options:Array=[1,2] if w.role=="seller" else [0,1,2]
	var choice:int=data.get("skill",options[index%options.size()])
	w.set_meta("skill",choice if choice in options else options[0])
	w.set_meta("cargo_id","worker%d"%index)
	w.set_meta("to_mill",data.get("to_mill",false)==true and w.role=="porter")

func worker_info(w)->String:
	var skill:int=w.get_meta("skill",0)
	var job:String=ROLES.get(w.role,"Мастер")
	if w.role=="seller":job+=" · "+str(market.TYPES[w.shop_id])
	return "%s · %s\n%s"%[w.get_meta("worker_name",""),job,SKILLS[skill]]

func promotion(w,ui)->void:
	if not market.workers.has(w):return
	var rank:int=w.get_meta("grade",0)
	if rank==4 or w.get_meta("xp",0)<MILESTONES[rank]:return
	w.set_meta("grade",rank+1)
	market.audio.cue("win")
	market.save_game()
	ui.rebuild()
func career(w,ui)->void:
	var rank:int=w.get_meta("grade",0)
	var xp:int=w.get_meta("xp",0)
	var trait_id:int=w.get_meta("personality",0)
	var title:String=PERSONALITY[trait_id]+" · "+GRADES[rank]
	var info:String=["Быстрее восстанавливается за кофе","На 5 дел больше до отдыха","Каждое пятое дело даёт ещё 1 опыт","Быстрее ходит"][trait_id]
	ui.info(title+" · "+str(xp)+" опыта\n"+info,24)
	if rank<4:
		var b:Button=ui.button(ui.body,"Повысить · "+GRADES[rank+1]+" · %d/%d"%[xp,MILESTONES[rank]],promotion.bind(w,ui))
		ui.task_readouts.append(func():
			if is_instance_valid(w):
				b.text="Повысить · "+GRADES[rank+1]+" · %d/%d"%[w.get_meta("xp",0),MILESTONES[rank]]
				b.disabled=w.get_meta("xp",0)<MILESTONES[rank])
func rotate_skill(w)->void:
	if not market.workers.has(w):return
	var next:int=(int(w.get_meta("skill",0))+1)%3
	if w.role=="seller" and next==0:next=1
	w.set_meta("skill",next)
	market.dirty=true
	market.save_game()

func walk_rate(w)->float:
	return w.staff_speed()*float(w.get_meta("team_rate",1.))*(1.+.045*w.get_meta("grade",0)+(.05 if w.get_meta("personality",0)==3 and w.get_meta("grade",0)>0 else 0.))*(1.+.15*market.stride)*(1.5 if market.campaign.exhibition(2) else 1.)*(1.15 if w.get_meta("skill",0)==0 else 1.)
func delay(w,seconds:float)->float:
	return seconds/(float(w.get_meta("team_rate",1.)) if w else 1.)*(1.-.065*w.get_meta("grade",0) if w else 1.)*(.75 if w and w.get_meta("skill",0)==1 else 1.)

func job(verb:String,kind:int,at:Vector3,index:=-1)->Dictionary:
	return {"verb":verb,"k":kind,"at":at,"index":index}
func pending(w,verb:String,k:int)->int:
	var count:=0
	for other in market.workers:
		if other!=w and other.job.get("verb","")==verb and other.job.get("k",-1)==k:count+=1
	return count
func room(k:int)->int:return market.LIMIT[market.storage_tier]-market.goods[k]
func shelf(k:int)->int:return market.display_capacity(k)-market.shops[k].stock if market.shops[k].open and market.stocks[k].restock_pause<=0. else 0
func booked(w,k:int)->int:
	var count:=pending(w,"pick",k)
	for other in market.workers:
		if other.role=="gatherer":count+=other.bag.count(k)
	return count
func gather(w)->Dictionary:
	if w.bag.is_empty():w.delivering=false
	var best:Dictionary={}
	var low:=INF
	var closest:=INF
	if not w.delivering and w.bag.size()<w.CAPACITY:
		for i in market.game.bushes.size():
			var bush=market.game.bushes[i]
			var k:int=bush.kind
			var zone:int=w.get_meta("assignment",0)
			if zone and zone!=(1 if bush.position.x<-.5 else 2 if bush.position.x<4.6 else 3):continue
			if market.protected_patch(bush) or not bush.visible or bush.infested or bush.age<bush.REGROW:continue
			var occupied:=false
			for other in market.workers:
				if other!=w and other.job.get("verb","")=="pick" and other.job.index==i:
					occupied=true
					break
			if occupied:continue
			var demand:=booked(w,k)
			var to_shelf:=room(k)<=demand
			if to_shelf and room(k)+shelf(k)<=demand:continue
			var load_count:int=(market.LIMIT[market.storage_tier]+market.shops[k].stock if to_shelf else market.goods[k])+demand
			load_count-=mini(3,market.stock_need(k))*2
			var distance:float=w.position.distance_squared_to(bush.position)
			if load_count<low or (load_count==low and distance<closest):
				best=job("pick",k,bush.position,i)
				low=load_count
				closest=distance
	if not best.is_empty():return best
	w.delivering=not w.bag.is_empty()
	for k in w.bag:
		if room(k)>0:return job("store",k,market.DOCK)
	for k in w.bag:
		if shelf(k)>0:return job("sell",k,market.desk(k))
	return {}
func freight(k:int)->bool:
	return market.freight_open() and market.truck_pause<=0 and market.freight_room(k)>0
func mill(k:int)->bool:
	return (market.jam and market.jam_input<3) if k==2 else (k<2 and market.florist and market.inputs[k]<2)
func machine_at(k:int)->Vector3:return market.KITCHEN if k in [2,4] else market.MILL
func ready(k:int)->int:return market.jam_output if k==4 else market.output
func committed(w,task:String,k:int)->int:
	var units:=0
	for other in market.workers:
		if other==w or other.role!="porter":continue
		if other.job.get("verb","")=="take" and other.job.get("dest","")==task and other.job.k==k:
			units+=other.job.units
		elif other.job.get("verb","")==task or other.job.is_empty():
			units+=other.bag.count(k)
	return units

func outbound_stock(w,k:int,task:String)->int:
	var available:int=market.campaign.available(k,true) if task=="mill" else market.retail_stock(k)
	for other in market.workers:
		if other!=w and other.job.get("verb","")=="take" and other.job.k==k:
			available-=other.job.units
	return maxi(0,available)
func porter(w)->Dictionary:
	var tasks:=["truck","mill","sell"] if market.mode==1 else ["mill","sell","truck"]
	if market.mode==0:
		tasks=["sell","mill","truck"]
		for i in w.turn%3:tasks.push_back(tasks.pop_front())
	var area:int=w.get_meta("assignment",0)
	if area>0:
		var first:String=["","truck","mill","sell"][area]
		tasks.erase(first)
		tasks.push_front(first)
	if market.mode==2 and w.bag.is_empty() and market.campaign.structures.has("perfume") and market.campaign.contract_stock(3)<2 and ready(3)>pending(w,"output",3) and room(3)>0:return job("output",3,market.MILL)
	if w.bag.is_empty():
		w.delivering=false
		w.set_meta("to_mill",false)
	if not w.bag.is_empty():
		# A production pickup can include reserved flowers. Never reassign
		# them to retail just because a customer arrived during the walk.
		if w.get_meta("to_mill",false):
			var ingredient:int=w.bag[0]
			if mill(ingredient):return job("mill",ingredient,machine_at(ingredient))
			if room(ingredient)>0:return job("store",ingredient,market.DOCK)
			return {}
		if w.delivering:
			for k in w.bag:
				if freight(k):return job("truck",k,market.loading_point())
			w.delivering=false
		for k in w.bag:
			if room(k)<=0:continue
			if market.goods[k]<market.campaign.delivery_reserve(k):return job("store",k,market.DOCK)
			if (market.mode==2 or market.campaign.reserve) and k in [3,market.perfume_honey()] and market.campaign.structures.has("perfume") and market.campaign.contract_stock(k)<2:return job("store",k,market.DOCK)
		for task in tasks:
			for k in w.bag:
				if task=="truck" and freight(k):return job(task,k,market.loading_point())
				if task=="mill" and mill(k):return job(task,k,machine_at(k))
				if task=="sell" and shelf(k)>0:return job(task,k,market.desk(k))
		for k in w.bag:
			if room(k)>0:return job("store",k,market.DOCK)
		return {}
	for task in tasks:
		if task=="sell":
			for k in [3,4]:
				if ready(k)>pending(w,"output",k) and shelf(k)>0:return job("output",k,machine_at(k))
		for k in market.TYPES.size():
			var available:=outbound_stock(w,k,task)
			if available<=0:continue
			var needed:int=0
			if task=="truck" and freight(k):needed=market.freight_remaining(k,w)
			if task=="mill" and mill(k):needed=(3-market.jam_input) if k==2 else (2-market.inputs[k])
			if task=="sell":needed=shelf(k)
			if task!="truck":needed-=committed(w,task,k)
			if needed>0:
				if task=="truck" and w.cart:return job("load_cart",k,market.DOCK)
				var take:=job("take",k,market.DOCK)
				take.units=mini(8,mini(needed,available))
				take.dest=task
				return take
	for k in [3,4]:
		if ready(k)>pending(w,"output",k) and room(k)>0:return job("output",k,machine_at(k))
	return {}
func rest_tick(w,dt:float)->bool:
	if w.rest=="":return false
	w.job={}
	if market.coffee:
		w.rest="coffee"
		w.tag("Обед" if market.campaign.day>=70. and market.campaign.day<125. else "Кофе",Color("#ffe3a2"))
		if w.walk(market.CAFE,dt,2.1*(1+.15*market.stride)):
			w.cooldown+=dt*market.growth.bonus("coffee")*(1.22 if w.get_meta("personality",0)==0 and w.get_meta("grade",0)>0 else 1.)
			if w.cooldown>.85:wake(w)
	else:
		w.skin.locomotion(0)
		w.badge.scale=Vector3.ONE*(1.+.08*sin(Time.get_ticks_msec()*.004))
		w.bubble.scale=w.badge.scale
		w.tag("Zzz!",Color("#bdacff"))
		if w.position.distance_to(market.game.player.position)<1.02:
			market.campaign.record_stat(4)
			wake(w)
	return true
func wake(w)->void:
	w.rest=""
	w.actions=0
	w.cooldown=0
	w.badge.scale=Vector3.ONE
	w.bubble.scale=Vector3.ONE
	w.tag("",Color.WHITE)
	market.dirty=true
func limit(w)->int:return 55+(5 if w.get_meta("grade",0)>0 and w.get_meta("personality",0)==1 else 0)+market.stride*15+(15 if w.get_meta("skill",0)==2 else 0)
func record(w)->void:
	w.actions+=1
	var xp:int=w.get_meta("xp",0)+1
	if w.get_meta("personality",0)==2 and xp%6==5:xp+=1
	w.set_meta("xp",xp)
	if not w.cart:w.skin.action(&"Interact")
	if w.actions>=limit(w):
		w.rest="coffee" if market.coffee else "sleep"
		w.cooldown=0
		w.job={}
	market.dirty=true
func tick(w,dt:float)->void:
	if rest_tick(w,dt):return
	var speed:float=walk_rate(w)
	if w.cart:speed*=1.15
	if w.role=="seller":
		w.walk(market.desk(w.shop_id),dt,speed)
		return
	if w.cooldown>0:
		w.cooldown-=dt
		return
	if w.role=="gatherer" and w.job.get("verb","")=="store" and room(w.job.k)<=0:
		w.delivering=true
		w.job={}
	if w.job.is_empty():
		w.job=gather(w) if w.role=="gatherer" else porter(w)
		if w.job.is_empty():
			w.skin.locomotion(0)
			w.cooldown=.35
			return
	var task:Dictionary=w.job
	# Deliver from the rear across the service strip. Local restocks can stay
	# at the till. Cache both waypoints instead of recalculating every frame.
	if task.verb=="sell":
		if not task.has("aisle"):
			task["aisle"]=[]
			if absf(w.position.x-task.at.x)>4.:
				if w.position.z>4.25:task.aisle.append(Vector3(w.position.x,0,market.Roads.STAFF_Z))
				task.aisle.append(Vector3(task.at.x,0,market.Roads.STAFF_Z))
		if not task.aisle.is_empty():
			if w.walk(task.aisle[0],dt,speed):task.aisle.pop_front()
			return
	if not w.walk(task.at,dt,speed):return
	var k:int=task.k
	var moved:=false
	match task.verb:
		"pick":
			var bush=market.game.bushes[task.index]
			if not bush.infested and bush.age>=bush.REGROW and w.bag.size()<w.CAPACITY:
				bush.cut()
				w.harvest_pose()
				var harvest:=mini(2,mini(w.CAPACITY-w.bag.size(),maxi(1,room(k)+shelf(k)-w.bag.count(k))))
				for unit in harvest:w.bag.append(k)
				market.campaign.record_collection(k,harvest)
				moved=true
		"store","sell","mill","truck":
			if w.bag.has(k):
				match task.verb:
					"store":
						if w.role=="gatherer":
							for flower in w.bag.duplicate():
								if room(flower)>0:
									market.goods[flower]+=1
									w.bag.erase(flower)
									moved=true
						elif room(k)>0:
							market.goods[k]+=1
							moved=true
					"sell":
						if shelf(k)>0:
							market.shops[k].stock+=1
							market.update_stock(k)
							moved=true
					"mill":
						if mill(k):
							if k==2:market.jam_input+=1
							else:market.inputs[k]+=1
							moved=true
					"truck":
						if freight(k):
							market.loaded[k]+=1
							moved=true
				if moved:
					if k==7:market.daylife.move_jars(1,w.get_meta("cargo_id"),task.verb)
					if task.verb!="store" or w.role!="gatherer":w.bag.erase(k)
					if w.bag.is_empty():w.set_meta("to_mill",false)
					w.turn+=1
		"load_cart":
			# Round-robin across missing goods, so one manifest travels in one cart.
			while w.bag.size()<16:
				var previous:int=w.bag.size()
				for kind in market.TYPES.size():
					if w.bag.size()>=16:break
					if not freight(kind) or outbound_stock(w,kind,"truck")<=0:continue
					var left:int=market.freight_remaining(kind,w)-w.bag.count(kind)
					if left<=0:continue
					market.goods[kind]-=1
					if kind==7:market.daylife.move_jars(1,"store",w.get_meta("cargo_id"))
					market.record_use(kind,"поставка")
					w.bag.append(kind)
					moved=true
				if previous==w.bag.size():break
			if moved:w.delivering=true
		"take":
			if market.goods[k]>0:
				var units:=mini(task.units,mini(outbound_stock(w,k,task.dest),8-w.bag.size()))
				if task.dest=="truck":units=mini(units,market.freight_remaining(k,w))
				if units<=0:
					w.job={}
					return
				market.goods[k]-=units
				if k==7:market.daylife.move_jars(units,"store",w.get_meta("cargo_id"))
				w.delivering=task.dest=="truck"
				w.set_meta("to_mill",task.dest=="mill")
				market.record_use(k,"поставка" if task.dest=="truck" else ("мастерская" if task.dest=="mill" else "витрина"))
				for i in units:w.bag.append(k)
				moved=true
		"output":
			if ready(k)>0:
				var units:=mini(ready(k),8-w.bag.size())
				if k==4:market.jam_output-=units
				else:market.output-=units
				for i in units:w.bag.append(k)
				moved=true
	w.job={}
	w.cooldown=delay(w,.20)
	if moved:
		record(w)
		show_pack(w)
		market.refresh_status()
func show_pack(w)->void:
	if w.cart and not w.cart_view:
		w.fit_cart()
	while w.pack.get_child_count()>w.bag.size():
		w.pack.get_child(-1).free()
	for i in w.bag.size():
		var kind:int=w.bag[i]
		var item:MeshInstance3D
		if i<w.pack.get_child_count():item=w.pack.get_child(i)
		else:
			item=MeshInstance3D.new()
			w.pack.add_child(item)
		item.mesh=District.goods(w,kind,true)
		if w.cart:
			item.position=Vector3((i%4-1.5)*.19,0,(floori(i/4.)-1.5)*.22)
			item.rotation=market.Art.basket_tilt(i)
			item.scale=Vector3.ONE*.72
		elif w.role in ["gatherer","porter"]:
			# Two rows inside the actual inner wall. Fill the centre first.
			# Leave room for the bottom leaves as well as the flower heads.
			var woven:bool=w.role=="gatherer"
			var row:=floori(i/4.)
			var col:float=[-.5,.5,-1.5,1.5][i%4]
			var lateral:=col*.20
			var depth:=(-.092 if row==0 else .092)
			var lifted:float=[.04,.013,.0,.029][i%4]+.07*row
			var bottom:=(.397 if woven else .228)+lifted
			var tilt:=Vector3(.034*signf(depth),i*2.40,-lateral*.14)
			item.transform=Transform3D(Basis.from_euler(tilt)*Basis.from_scale(Vector3(.565,.87,.565)),Vector3(lateral,bottom,depth))
		else:
			item.position=market.Art.basket_slot(i,kind)
			item.rotation=market.Art.basket_tilt(i)
			item.scale=Vector3.ONE
