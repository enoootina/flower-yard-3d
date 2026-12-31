extends Node3D
## The two arrivals platforms sit beyond the playable area. Clients already
## spawning in the market use the open door without taking extra queue slots.
const Art=preload("res://scripts/lakeside_art.gd")
const Ride=preload("res://scripts/living15_ride.gd")
const Roads=preload("res://scripts/avenues.gd")
const TEAL:=Color("#1c8580")
const GLASS:=Color("#245673")
const SKY:=Color("#7bdadc")
const MILK:=Color("#fff6da")
const SUN:=Color("#ffb538")
const LANE:=25.96
var lights:=Node3D.new()
var clock:=0.
var fleet:=[]
var door:MeshInstance3D
var seats:=[]
var stops:=[]
var coach:Node3D

func build()->void:
	name="MarketArrivals"
	add_child(lights)
	var a:=Art.new()
	a.shape("box",Vector3(11,-.1,LANE),Vector3(74,.28,2.72),Color("#8c8585"))
	a.shape("box",Vector3(11,-.04,LANE-1.82),Vector3(74,.175,.94),Color("#d39972"))
	for i in 46:a.shape("box",Vector3(-24+1.6*i,.048,LANE+1.01),Vector3(.88,.012,.08),MILK)
	# A broken verge borders the road, clear of the two pedestrian gates.
	for i in 35:
		a.shape("box",Vector3(-21+1.93*i,.066,LANE+1.38),Vector3(1.901,.145,.16),MILK if i%2 else SUN)
		if i%4==0:
			var p:=Vector3(-21+1.93*i,.24,LANE+1.94)
			a.orb(p,1.34,.73,.91,Color("#4a9d57"))
			for j in 6:
				a.orb(p+Vector3(.485*cos(j),.25+.064*sin(j),.297*sin(j)),.201,.19,.207,[MILK,SUN,Color("#f07473")][j%3])
	for x in Roads.GATES:
		for j in 6:
			a.shape("box",Vector3(x-1.25+.5*j,.055,LANE-1.85),Vector3(.34,.012,.86),MILK)
	Art.instance(self,a.finish())
	var lit:=StandardMaterial3D.new()
	lit.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.albedo_color=Color("#ffdb78")
	var plane:=PlaneMesh.new()
	plane.size=Vector2.ONE*3.9
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://shaders/lantern_pool.gdshader")
	plane.material=glow
	for x in Roads.GATES:
		var p:=Vector3(x+2.55,0,LANE-1.94)
		var post:=Art.new()
		post.shape("post",Vector3(0,1.12,0),Vector3(.145,2.24,.145),TEAL)
		post.soft(Vector3(0,1.71,0),.83,.77,.14,.062,MILK)
		post.soft(Vector3(0,1.74,0),.66,.47,.165,.053,TEAL)
		for s in [-1,1]:
			post.shape("box",Vector3(.145*s,1.785,0),Vector3(.23,.18,.18),SKY)
			post.orb(Vector3(.209*s,1.48,0),.135,.135,.185,GLASS)
		post.soft(Vector3(0,2.58,0),.57,.14,.57,.055,TEAL)
		post.soft(Vector3(0,2.35,0),.325,.29,.325,.061,MILK)
		Art.instance(self,post.finish(),p)
		var bulb:=Art.new()
		bulb.soft(Vector3(0,2.35,0),.34,.3,.34,.06,SUN)
		Art.instance(lights,bulb.finish(),p).material_override=lit
		Art.instance(lights,plane,p+Vector3.UP*.081).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		var shape:=Art.new()
		if i==0:bus(shape)
		var body:=Art.instance(self,shape.finish() if i==0 else Ride.Motor.road(0,0,false))
		body.rotation.y=PI*.5
		var ride:=Ride.new()
		ride.attach(body,0)
		if i==0:
			coach=body
			ride.headlamps.position.z=.86
			for wheel in ride.tyres:
				wheel.axis.position.z*=1.71
				wheel.axis.position.x*=1.09
			var panel:=Art.new()
			panel.soft(Vector3.ZERO,.063,1.61,.861,.029,MILK)
			for j in 2:panel.soft(Vector3(0,.083,-.198+.399*j),.078,1.179,.341,.036,GLASS)
			door=Art.instance(body,panel.finish(),Vector3(.933,1.244,.711))
			for j in 3:
				var person:=Art.new()
				person.orb(Vector3.ZERO,.059,.346,.326,Color("#fed19f"))
				person.orb(Vector3(0,.112,0),.068,.18,.344,Color("#764040"))
				person.orb(Vector3(0,-.213,0),.061,.171,.42,[SUN,TEAL,Color("#fa7779")][j])
				seats.append(Art.instance(body,person.finish(),Vector3(.856,1.62,-1.648+j*.746)))
		fleet.append(ride)

func bus(a)->void:
	a.soft(Vector3(0,1.283,0),1.69,1.84,4.76,.179,MILK)
	a.soft(Vector3(0,.676,0),1.76,.55,4.84,.113,TEAL)
	a.soft(Vector3(0,1.526,0),1.708,.93,4.817,.124,GLASS)
	a.soft(Vector3(0,2.234,0),1.814,.25,4.86,.12,SUN)
	a.soft(Vector3(0,2.387,-.47),1.073,.164,1.512,.073,MILK)
	a.soft(Vector3(0,1.91,2.396),1.112,.259,.07,.033,SUN)
	a.soft(Vector3(0,.573,2.407),1.746,.164,.18,.072,MILK)
	a.soft(Vector3(.87,1.235,.71),.097,1.633,.84,.042,Color("#254556"))
	for s in [-1,1]:
		for j in 7:a.soft(Vector3(.817*s,1.556,-2.16+j*.718),.108,1.15,.087,.038,MILK)
		a.soft(Vector3(.87*s,1.021,0),.03,.099,4.36,.008,SUN)
		a.orb(Vector3(s*.53,.787,2.417),.227,.211,.107,MILK)
		a.orb(Vector3(s*.53,.756,-2.408),.17,.179,.104,Color("#e54832"))
		a.orb(Vector3(s*.37,1.56,2.405),.476,.091,.042,SKY,Vector3(0,0,.49))
		a.soft(Vector3(s*.958,1.57,2.24),.32,.224,.165,.059,TEAL)
	for j in 8:
		var turn:=TAU*j/8.
		a.orb(Vector3(.139*cos(turn),1.906+.074*sin(turn),2.441),.103,.073,.046,MILK)
	a.orb(Vector3(0,1.906,2.464),.109,.109,.039,TEAL)

func update(dt:float,m,dark:bool,calm:bool)->void:
	lights.visible=dark
	clock=fposmod(clock+dt,32.)
	stops.clear()
	for i in fleet.size():
		var ride=fleet[i]
		var t:=fposmod(clock+16.*i,32.)
		var x:float
		var at:=-1
		if t<5.:x=lerpf(-24.,0.,1.-pow(1.-t/5.,2.))
		elif t<14.:
			x=0.
			at=0
		elif t<20.:x=Roads.GATES[1]*smoothstep(14.,20.,t)
		elif t<27.:
			x=Roads.GATES[1]
			at=1
		else:x=Roads.GATES[1]+24.*pow((t-27.)/5.,2.)
		if i==0:
			var opening:float=smoothstep(5.,5.49,t)-smoothstep(13.45,14.,t)+smoothstep(20.,20.49,t)-smoothstep(26.45,27.,t)
			door.position.z=.711-.88*opening
			if opening<.8:at=-1
			if t<3.:
				for seat in seats:seat.show()
		ride.body.position=Vector3(x-(1.43 if i==0 else .72),.04,LANE)
		ride.update(dt,0.,dark,calm)
		if at>=0:stops.append([Roads.GATES[at]-.72,i])
	if stops.is_empty():return
	for client in m.visitors:
		if client.entry_step>0 or client.leaving or client.position.z<24. or client.has_meta("arrival16"):continue
		for place in stops:
			if absf(client.position.x-place[0])>.2:continue
			client.set_meta("arrival16","bus" if place[1]==0 else "car")
			if place[1]==0:
				for seat in seats:
					if seat.visible:
						seat.hide()
						break
