extends Node3D
## Cosmetic only. World time, workshop outputs and inventory belong to Market.
## A single bounded batch carries every petal, splash and piece of confetti.
const Art=preload("res://scripts/procedural_meshes.gd")
const District=preload("res://scripts/district_art.gd")
const Models=preload("res://scripts/heirloom.gd")
const LIMIT:=76
const GOLD:=Color("#e79b38")
const CREAM:=Color("#fff2c6")
const WOOD:=Color("#975334")
const BRASS:=Color("#c77535")
const IMPACTS:=[1.68,2.18,2.68,3.28]
var g
var m
var elapsed:=0.
var detail:=1
var calm:=false
var weather:=""
var frost:=false
var batch:=MultiMesh.new()
var flecks:Array=[]
var flexed:Dictionary={}
var cursor:=0
var display:Array[Node3D]=[]
var bell:MeshInstance3D
var swing:=0.
var speed:=0.
var previous:=.14
var vents:Dictionary={}
var phase:=0.

func setup(game)->void:
	g=game
	m=g.market
	g.add_child(self)
	name="FieldEffects"
	detail=int(m.campaign.profile.get("detail",1))
	calm=m.campaign.profile.calm
	var seedling:=Art.new()
	seedling.shape("petal",Vector3.ZERO,Vector3.ONE,Color.WHITE)
	batch.mesh=seedling.finish()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.instance_count=LIMIT
	batch.visible_instance_count=0
	var layer:=MultiMeshInstance3D.new()
	layer.multimesh=batch
	layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	barn()
	update_shelf(0.,true)
	footwear()

func barn()->void:
	var chest:=Art.new()
	chest.slab(Vector3(0,1.21,.563),2.293,.469,.082,.043,Color("#ffc877"),WOOD)
	for side in [-1,1]:
		chest.shape("box",Vector3(1.09*side,1.266,.574),Vector3(.080,.13,.461),WOOD)
		for j in 3:
			chest.shape("petal",Vector3(side*(.23+.336*j),1.179,.801),Vector3(.089,.043,.017),CREAM)
	Art.instance(m.room_art,chest.finish()).name="Pantry"
	for k in range(2,8):
		var mount:=Node3D.new()
		m.room_art.add_child(mount)
		mount.position=Vector3((-.249-.324*(k-2)) if k<5 else (.249+.324*(k-5)),1.221,.591)
		mount.name="Stock%d"%k
		var sample:=Art.instance(mount,District.goods(m,k))
		var box:=sample.mesh.get_aabb()
		var ratio:=minf(.311/maxf(box.size.x,box.size.z),.423/box.size.y)
		sample.scale=Vector3.ONE*ratio
		sample.position=-Vector3(box.get_center().x,box.position.y,box.get_center().z)*ratio
		display.append(mount)
	# The bell's pivot is the loop above the sliding load ramp.
	var metal:=Art.new()
	metal.shape("post",Vector3(0,-.077,0),Vector3(.04,.165,.04),WOOD)
	metal.shape("round",Vector3(0,-.156,0),Vector3(.183,.18,.183),GOLD)
	metal.shape("post",Vector3(0,-.206,0),Vector3(.227,.064,.227),CREAM)
	metal.shape("petal",Vector3(0,-.255,0),Vector3.ONE*.083,BRASS)
	bell=Art.instance(m.room_art,metal.finish(),Vector3(0,1.942,1.017))
	bell.name="Doorbell"

func update_shelf(dt:float,instant:=false)->void:
	for index in display.size():
		var item:=display[index]
		var count:int=m.goods[index+2]
		var goal:=0. if count==0 else .76+.24*minf(1.,float(count)/m.LIMIT[m.storage_tier])
		var amount:=goal if instant or calm else move_toward(item.scale.y,goal,dt*4.)
		item.visible=amount>.02
		item.scale=Vector3.ONE*maxf(.015,amount)

func ring(dt:float)->void:
	var opening:float=m.room_art.progress
	if calm:
		swing=0.
		speed=0.
	else:
		speed+=12.*(opening-previous)-swing*97.*dt
		speed*=exp(-5.*dt)
		swing=clampf(swing+speed*dt,-.48,.48)
	bell.rotation.z=swing
	previous=opening

func footwear()->void:
	weather=m.campaign.weather
	frost=m.campaign.region==2 or m.campaign.region==0 and g.climate.index()==3
	var cold:bool=frost
	var wet:bool=weather=="Дождь"
	var sand:bool=m.campaign.region==1
	var tone:=Color("#85a3b3") if cold else (Color("#8e7765") if wet else (Color("#c59863") if sand else Color("#867956")))
	var print_art:=Art.new()
	print_art.shape("petal",Vector3(0,0,.056),Vector3(.163,.013,.187),tone)
	print_art.shape("petal",Vector3(0,0,-.078),Vector3(.123,.012,.079),tone)
	for j in 3:
		print_art.shape("box",Vector3(0,.007,.008+.043*j),Vector3(.097,.006,.014),tone.lightened(.23))
	var mark:=print_art.finish()
	for stamp in g.player.tracks:stamp.mesh=mark

func footfall()->void:
	if weather!=m.campaign.weather or frost!=(m.campaign.region==2 or m.campaign.region==0 and g.climate.index()==3):footwear()
	if cursor==g.player.track_cursor:return
	cursor=g.player.track_cursor
	if calm or detail==0:return
	var mark:MeshInstance3D=g.player.tracks[cursor-1]
	if not mark.visible:return
	# Sand, snow and rain each have a different kick-up at the heel.
	var tint:=Color("#ebfaff") if frost else (Color("#a8d7e0") if weather=="Дождь" else Color("#ffdb9e"))
	if m.campaign.region==0 and not frost and weather!="Дождь":return
	for i in 3:
		var step:=Vector3(.56*(i-1),.85+.22*(i%2),-.45-.27*i)
		emit_piece(mark.global_position,mark.basis*step,tint,.27,.078,false)

func scatter(bush)->void:
	if not m or calm or detail==0 or not bush.visible or g.estate.inside:return
	var color:=Color(Models.PALETTES[m.campaign.region][bush.kind])
	var count:=6 if detail==1 else 10
	for i in count:
		var a:float=i*2.39996+bush.rotation.y+elapsed
		var dir:=Vector3(cos(a),0,sin(a))
		var at:Vector3=bush.global_position+dir*.25+Vector3.UP*.764
		var v:=dir*(.53+.22*(i%4))+Vector3.UP*(1.09+.29*(i%5))
		emit_piece(at,v,color.lightened(.17*(i%3)),.70+.08*(i%3),.146,true)

func emit_piece(at:Vector3,v:Vector3,color:Color,duration:float,size:float,flat:bool)->void:
	if flecks.size()>=LIMIT:flecks.pop_front()
	phase=fposmod(phase+2.39996,TAU)
	flecks.append({"at":at,"v":v,"color":color,"duration":duration,"time":0.,"size":size,"flat":flat,"phase":phase})

func particles(dt:float)->void:
	if detail==0 or calm:flecks.clear()
	var i:=0
	while i<flecks.size():
		var p:Dictionary=flecks[i]
		p.time+=dt
		var t:float=p.time
		var ratio:float=t/p.duration
		if ratio>=1.:
			flecks[i]=flecks.back()
			flecks.pop_back()
			continue
		var drift:Vector3=p.at+p.v*t+Vector3.DOWN*4.48*t*t
		drift.y=maxf(.076,drift.y)
		if p.flat:drift.x+=.22*t+.11*sin(t*9.+p.phase)
		var size:float=p.size*(1.-smoothstep(.59,1.,ratio))
		var stretch:=Vector3(.69,.21,1.) if p.flat else Vector3.ONE
		var twist:=Basis.from_euler(Vector3(sin(9.*t+p.phase),6.*t+p.phase,t*8.))
		batch.set_instance_transform(i,Transform3D(twist*Basis.from_scale(stretch*size),drift))
		batch.set_instance_color(i,p.color)
		i+=1
	batch.visible_instance_count=i

func lean(dt:float)->void:
	if not calm and detail>0:
		for bush in g.bushes:
			if not bush.visible:continue
			if bush.position.distance_squared_to(g.player.position)<1.50: flexed[bush]=true
	for b in flexed.keys():
		if not is_instance_valid(b):
			flexed.erase(b)
			continue
		var away:Vector3=b.basis.inverse()*(b.position-g.player.position)
		var a:=0. if calm or detail==0 else .27*(1.-smoothstep(.12,1.23,away.length()))
		var incline:=Vector3(away.z,0,-away.x).normalized()*a
		var next:Vector3=b.flowers.rotation.lerp(incline,1.-exp(-12.*dt))
		if calm or (a<.001 and next.length_squared()<.00001):
			next=Vector3.ZERO
			flexed.erase(b)
		b.flowers.rotation=next
		b.buds.rotation=next
		b.bed.rotation=next*.51

func mount_vent(id:String)->void:
	var station:Node3D=m.fixtures[id]
	var warm:=id=="kettle"
	var outlet:=Vector3(.32,1.93,-.326) if warm else Vector3(-.821,2.211,-.301)
	var base:=.381 if warm else .939
	var pipe:=Art.new()
	pipe.shape("post",Vector3(0,(outlet.y+base)*.5,0),Vector3(.134,outlet.y-base,.134),BRASS)
	for height in [base+.092,outlet.y-.255,outlet.y-.051]:
		pipe.shape("post",Vector3.UP*height,Vector3(.183,.092,.183),GOLD)
	pipe.shape("post",Vector3.UP*(outlet.y-.008),Vector3(.122,.013,.122),WOOD)
	var flue:=Art.instance(station,pipe.finish(),Vector3(outlet.x,0,outlet.z))
	flue.name="SteamVent"
	var plume:=Art.new()
	var tint:=Color("#fff6da") if warm else Color("#f8e6ff")
	plume.shape("petal",Vector3.ZERO,Vector3(.303,.31,.317),tint)
	plume.shape("petal",Vector3(.125,.072,0),Vector3(.24,.21,.23),tint)
	plume.shape("petal",Vector3(-.124,.047,.05),Vector3(.202,.23,.213),tint)
	var asset:=plume.finish()
	var mist:Array[MeshInstance3D]=[]
	for i in 3:
		var puff:=Art.instance(flue,asset)
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.hide()
		mist.append(puff)
	vents[id]={"station":station,"origin":outlet.y,"mist":mist}

func steam()->void:
	for id in ["kettle","perfume"]:
		if not m.fixtures.has(id):continue
		if not vents.has(id) or not is_instance_valid(vents[id].station):mount_vent(id)
		var vent:Dictionary=vents[id]
		var on:bool=detail>0 and not calm and vent.station.drop.visible
		for i in 3:
			var puff:MeshInstance3D=vent.mist[i]
			puff.visible=on
			if not on:continue
			var u:=fposmod(elapsed*.84+i/3.,1.)
			puff.position=Vector3(.45*u*u+.058*sin(u*7.+i),vent.origin+.04+1.23*u,-.164*u)
			puff.scale=Vector3.ONE*(.072+.96*sin(PI*u)*(.61+u*.58))

# The foundation, walls and roof arrive with the three loads of timber.
static func rise(t:float)->float:
	var sum:=0.
	for i in 3:
		var stop:float=IMPACTS[i]
		var u:=smoothstep(stop-.468,stop+.33,t)
		sum+=u/3.
	var spring:=smoothstep(2.84,3.15,t)*(1.-smoothstep(3.15,3.4,t))
	return sum+.045*spring

func construction()->void:
	if detail==0 or calm:return
	for site in m.growth.sites.values():
		var until:int=site.root.get_meta("last_load",0)
		while until<IMPACTS.size() and site.time>=IMPACTS[until]:
			var finish:=until==3
			var count:=15 if finish else 5
			for i in count:
				var a:=i*2.39996
				var side:=Vector3(cos(a),0,sin(a))
				var at:Vector3=site.root.global_position+side*.54*site.span+Vector3.UP*(1.79 if finish else .245+until*.56)
				var tint:=Color(Models.PALETTES[m.campaign.region][i%8]) if finish else CREAM
				var velocity:=side*(.81+.29*(i%3))+Vector3.UP*(1.5+.414*(i%4))
				emit_piece(at,velocity,tint,.92 if finish else .35,.165 if finish else .113,finish)
			until+=1
			site.root.set_meta("last_load",until)

func tick(delta:float)->void:
	elapsed+=delta
	var tier:=int(m.campaign.profile.get("detail",1))
	# Keep angular integration stable when a mobile frame is delayed.
	var dt:=minf(.060,delta)
	detail=tier
	calm=m.campaign.profile.calm
	ring(dt)
	update_shelf(dt)
	footfall()
	lean(dt)
	steam()
	construction()
	particles(delta)
