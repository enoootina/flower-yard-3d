extends Node3D
## A small flock keeps close to the quiet north bank. No extra physics bodies.
const Art=preload("res://scripts/heirloom.gd")
const FEATHER:=Color("#957355")
const MOSS:=Color("#165f56")
const INK:=Color("#303646")
const IVORY:=Color("#ffefd1")
const DUCKLING:=Color("#ffcb4b")
var ducks:=[]
var clock:=0.
var speed:=0.

func build()->void:
	name="Mallards"
	for i in 4:
		var juvenile:bool=i!=0
		var plumage:Color=DUCKLING if juvenile else FEATHER
		var body:=Art.new()
		body.orb(Vector3(0,.179,0),.568,.362,.812,plumage)
		body.orb(Vector3(0,.243,-.375),.226,.112,.362,plumage.darkened(.27),Vector3(.34,0,0))
		for s in [-1,1]:
			body.orb(Vector3(s*.183,.218,-.044),.292,.234,.609,plumage.lightened(.23),Vector3(.18,0,0))
			if not juvenile:body.orb(Vector3(.274*s,.247,-.152),.131,.097,.241,Color("#346282"),Vector3(.193,0,0))
		var duck:=Art.instance(self,body.finish())
		duck.scale=Vector3.ONE*(.53 if juvenile else .97)
		var a:=Art.new()
		a.orb(Vector3(0,.048,0),.294,.211,.263,IVORY)
		a.orb(Vector3(0,.211,.056),.379,.373,.362,plumage if juvenile else MOSS)
		a.orb(Vector3(0,.166,.243),.177,.075,.22,Art.GOLD)
		for s in [-1,1]:
			a.orb(Vector3(.137*s,.255,.166),.055,.065,.046,INK)
			a.orb(Vector3(.142*s,.267,.183),.022,.023,.022,IVORY)
		var head:=Art.instance(duck,a.finish(),Vector3(0,.266,.227))
		var ripple:=Art.new()
		for j in 17:
			for s in [-1,1]:
				var angle:=j*.114
				var p:=Vector3(.403*s*cos(angle),.013,-.156+.743*sin(angle))
				var q:=Vector3((.401+.55*angle)*s,.013,-.156-.771*angle)
				if j<15:ripple.orb(p,.062,.015,.122,Color("#a3e6e3"),Vector3(0,-angle*s,0))
				if j%4!=3:ripple.orb(q,.092,.012,.141,Color("#b7ede2"),Vector3(0,-.55*s,0))
		var wake:=Art.instance(duck,ripple.finish())
		wake.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ducks.append({"body":duck,"head":head,"wake":wake})

func update(dt:float,g,detail:int,calm:bool)->void:
	var v=g.valley
	var water=v.outlands.stream
	if not water:return
	if not calm:clock+=dt
	var wet:bool=g.market.campaign.weather=="Дождь"
	var moving:bool=v.outlands.afloat and not calm
	var vel:Vector3=g.player.velocity if moving else Vector3.ZERO
	var facing:Vector3=v.outlands.moving.boat.basis.x if moving else Vector3.ZERO
	speed=lerpf(speed,clampf(vel.length()*.31,0.,1.),1.-exp(-dt*3.1)) if moving else 0.
	water.set_shader_parameter("lake_wake",Vector4(facing.x,facing.z,speed,1. if detail>0 and not calm else 0.))
	water.set_shader_parameter("dusk",float(g.climate.night))
	water.set_shader_parameter("drops",1. if wet and detail>0 and not calm else 0.)
	var boat:Vector3=v.local() if moving else Vector3.INF
	for i in ducks.size():
		var pair:Dictionary=ducks[i]
		var duck:Node3D=pair.body
		duck.visible=detail>0 or i<2
		if not duck.visible:continue
		var a:=clock*.176-.284*i
		var at:=Vector3(-6.+6.15*sin(a),.068,-8.7+1.79*cos(a))
		var dir:=Vector3(6.15*cos(a),0,-1.79*sin(a)).normalized()
		if i>0:at+=dir.cross(Vector3.UP)*.38*(1.-2.*(i%2))
		if boat.distance_squared_to(at)<9.:
			var diff:=(at-boat)*Vector3(1.,0.,1.)
			at+=diff.normalized()*(3.-diff.length())
			at.z=maxf(-11.48,at.z)
		duck.position=at
		duck.rotation.y=atan2(dir.x,dir.z)
		var lean:=pow(maxf(0.,sin(clock*.91+i*2.7)),13.)
		pair.head.rotation=Vector3(0.,0.,0.) if calm else Vector3(1.71*lean,.52*sin(i+clock*2.),0.)
		pair.wake.visible=not calm and detail>0
		pair.wake.scale.z=1.+.16*sin(i+clock*4.)
