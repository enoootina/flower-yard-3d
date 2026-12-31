extends RefCounted
## Each pen can have one young animal. Its age counts tended harvests, not
## the system clock. Completing a batch twice cannot advance the nursery.
const Art=preload("res://scripts/ranch_art.gd")
const YOUNG:=["Телёнок","Цыплёнок","Ягнёнок","Козлёнок","Крольчонок"]
const NICK:=["Ириска","Солнышко","Облачко","Коржик","Пушинка"]
const RARE:=["Вишнёвый телёнок","Янтарный цыплёнок","Лавандовый ягнёнок","Лунный козлёнок","Снежный крольчонок"]
const HUE:=["#b94740","#ffa823","#bf9fea","#76babe","#fff9f3"]
var r
var v
var data:Dictionary
var babies:={}
var moment:=""
var ui
var meshes:={}

func setup(ranch)->void:
	r=ranch
	v=r.v
	ui=r.ui
	data=r.data.get("nursery",{})
	r.data.nursery=data
	data.merge({"age":[-1,-1,-1,-1,-1],"total":[0,0,0,0,0],"berries":[false,false,false,false,false],"album":[false,false,false,false,false]})

func start(i:int)->void:
	if i<0 or i>=5 or r.zone!=1 or data.age[i]!=-1 or r.data.lv[i]<2 or r.stock(5)<2:return
	if r.data.timers[i]>=0.:return
	r.data.stock[5]-=2
	data.age[i]=0
	data.berries[i]=false
	v.e.save()
	ui.rebuild()

func treat(i:int)->void:
	if i<0 or i>=5 or r.zone!=1 or data.age[i] not in [2,3] or data.berries[i] or v.data.forage<1:return
	data.berries[i]=true
	v.data.forage-=1
	spawn(i)
	v.e.save()
	ui.rebuild()

func send(i:int)->void:
	if i<0 or i>=5 or r.zone!=1 or data.age[i]!=4:return
	var value:=60 if data.berries[i] else 35
	data.age[i]=-1
	data.berries[i]=false
	if babies.has(i):
		babies[i].root.queue_free()
		babies.erase(i)
	r.sale(value)
	ui.rebuild()

func care(i:int)->void:
	if data.age[i]<0 or data.age[i]>=4:return
	data.age[i]+=1
	var age:int=data.age[i]
	if age==2:
		data.total[i]+=1
		moment="В семье пополнение! "+YOUNG[i]+" "+NICK[i]
		v.shift.event("offspring")
	if age==4:
		if data.berries[i] and not data.album[i]:
			data.album[i]=true
			v.c.change_gems(2)
			moment=RARE[i]+"   ·   +2 кристалла"
		else:moment=NICK[i]+" вырос. Можно отправить к соседям"
	if age>=2 and r.zone==1:spawn(i)

func name_for(i:int)->String:
	if data.age[i]<2:return YOUNG[i]
	return RARE[i] if data.berries[i] else YOUNG[i]+" "+NICK[i]

func summary(i:int)->String:
	var age:int=data.age[i]
	if age<0:return "Нужны два взрослых животных" if r.data.lv[i]<2 else "Можно разводить"
	if age<2:return "Ждём малыша   ·   Уход %d/2"%age
	if age<4:return name_for(i)+"   ·   Уход %d/2"%(age-2)
	return name_for(i)+"   ·   Вырос"

func panel()->void:
	if not data.age.has(-1):
		ui.info("Все загоны заняты. Отправьте выросшее животное к соседям, чтобы освободить место. Если малыши ещё растут, продолжайте кормить их и забирать продукцию.",26)
	ui.info("Семьи   ·   Редкие окрасы %d/5"%data.album.count(true),29)
	ui.info("В загоне со второй ступени начните разведение за 2 порции корма. Дважды покормите, приласкайте и заберите продукцию. Появится малыш. Повторите ещё дважды, чтобы он вырос.",24)
	ui.info("Пока малыш растёт, дайте ему ягоды из Речной слободы. У него проявится особый окрас. За каждого впервые выращенного редкого малыша получите 2 кристалла.",24)
	for i in 5:
		ui.info("%s   ·   %s"%[r.NAMES[i],summary(i)],26)
		ui.info(("В коллекции   ·   " if data.album[i] else "Редкий окрас   ·   ")+RARE[i]+"   ·   Родилось %d"%data.total[i],23)
		if r.zone==1:buttons(i)
		v.option("К загону   ·   "+r.NAMES[i],r.guide.bind(i))
func buttons(i:int)->void:
	var age:int=data.age[i]
	if age==-1:
		if r.data.lv[i]<2:
			v.option("Улучшить загон   ·   %d монет"%r.cost(i),r.upgrade.bind(i),r.m.money>=r.cost(i))
		elif r.data.timers[i]>=0.:ui.info("Сначала заберите готовую продукцию",23)
		else:v.option("Начать разведение   ·   Корм × 2",start.bind(i),r.stock(5)>=2)
	if age in [2,3] and not data.berries[i]:
		v.option("Угостить ягодами   ·   %d/1"%v.data.forage,treat.bind(i),v.data.forage>0)
	if age==4:v.option("Отправить к соседям   ·   +%d монет"%(60 if data.berries[i] else 35),send.bind(i))

func art(i:int,part:String,rare:bool)->Mesh:
	var key:="%d:%s:%d"%[i,part,int(rare)]
	if not meshes.has(key):
		var a:=Art.new()
		var tint:=Color(HUE[i]) if rare else Color("#ffde78") if i==1 else Color(Art.COAT[i]).lightened(.20)
		if part=="body":a.animal_body(i,tint,true)
		else:
			a.animal_head(i,tint,true)
			if rare:
				# Rosette just behind the left ear.
				var pos:=Vector3(-.25,.25,.24)
				if i in [1,4]:pos=Vector3(-.16,.19,.15)
				for k in 5:
					var angle:=k*TAU/5.
					a.orb(pos+Vector3(.09*cos(angle),.09*sin(angle),0),.122,.122,.089,Color("#fff6e2"))
				a.orb(pos+Vector3.BACK*.045,.128,.128,.104,Color("#f5b52e"))
		meshes[key]=a.finish()
		Art.Pelt27.outfit(meshes[key],i,0 if part=="body" else 1)
	return meshes[key]

func spawn(i:int)->void:
	if data.age[i]<2 or not r.sites.has(i):return
	var rare:bool=data.berries[i]
	if not babies.has(i):
		var body:=Node3D.new()
		body.name="Young_%d"%i
		r.sites[i].node.add_child(body)
		var fur:=Art.instance(body,art(i,"body",rare))
		var face:=Art.instance(body,art(i,"head",rare),Art.NECK[i])
		face.scale=Vector3.ONE*1.14
		var front:=Art.instance(body,Art.asset("feet",i,0),Vector3.UP*Art.HIPS[i])
		var back:=Art.instance(body,Art.asset("feet",i,1),Vector3.UP*Art.HIPS[i])
		babies[i]={"root":body,"body":fur,"head":face,"a":front,"b":back}
	var baby:Dictionary=babies[i]
	baby.body.mesh=art(i,"body",rare)
	baby.head.mesh=art(i,"head",rare)
	baby.root.scale=Vector3.ONE*[.45,.54,.66][int(data.age[i])-2]
	walk(i,r.t,v.c.profile.calm)

func walk(i:int,t:float,calm:bool)->void:
	var baby:Dictionary=babies[i]
	var phase:=t*(1.28 if i in [1,4] else .93)+i
	var step:=0. if calm else sin(phase)
	var foot:=sin(t*10.+i)*absf(step)
	var hop:=maxf(0.,foot)*(.16 if i==4 else .018)
	baby.root.position=Vector3(.44+.81*cos(phase),.074+hop,1.30+.13*sin(phase))
	baby.root.rotation.y=-step*1.22+.12
	baby.a.rotation.x=.44*foot
	baby.b.rotation.x=-.44*foot
	baby.head.rotation.z=.13*sin(1.71*phase)
	baby.head.rotation.x=.13*pow(maxf(0.,cos(phase)),4.)
