extends RefCounted
## Transient local scenery. Only the current farm has live scenery nodes.
const Art=preload("res://scripts/voyage_tools.gd")
const Ferry=preload("res://scripts/heirloom.gd")
const Folio=preload("res://scripts/folio.gd")
const Route=preload("res://scripts/route_art.gd")
const UPPER:=Vector3(10.73,3.54,-4.88)
const LOWER:=Vector3(2.81,4.2,-7.95)
const BARGE:=Vector3(-13.72,.071,4.18)
const HIDEOUT:=Vector3(12.77,0,4.84)
const BEND:=2.04
const STRAIGHT:=19.2
const LAP:=2.*(STRAIGHT+PI*BEND)
var flags:Array=[]
var delivery:Array[MeshInstance3D]=[]
var water:Array=[]
var cattle:Array=[]
var camels:Array=[]
var motion:MeshInstance3D
var stock:MeshInstance3D
var extra:MeshInstance3D
var beam:OmniLight3D
var countdown:=0.
var step:=0.
var last:=0
func clear()->void:
	delivery.clear()
	flags.clear()
	water.clear()
	cattle.clear()
	camels.clear()
	motion=null
	stock=null
	extra=null
	beam=null

func build(v)->void:
	var r:int=v.region
	var root:Node3D=v.tile
	last=v.state.trips
	countdown=0.
	step=0.
	var desk:Vector3=v.dock()
	var kiosk:=Route.instance(root,Route.get_piece("boat",r),desk+Vector3.BACK*1.04)
	if r in [1,3]:
		var left:float=-1. if r==1 else 1.
		kiosk.position=desk+Vector3(left*.882,0,1.08)
		kiosk.rotation.y=-left*.65
	# These samples represent actual finished goods waiting at the dock.
	var width:float=[.308,.406,.419,.308,.304][r]
	for i in 3:
		delivery.append(Folio.place(kiosk,27,5+r,width,Vector3([0.,-.43,.43][i],.905,0)))
	for i in 3:
		var flag:=Art.instance(root,Art.get_piece("pennant",r),v.WORK+Vector3(-3.55+.48*i,0,-1.47+.28*i))
		flag.visible=v.state.tier>i
		flags.append(flag)
	match r:
		0:
			Art.instance(root,Art.get_piece("vine",r),v.VINES+Vector3(-1.,0,0))
			Art.instance(root,Art.get_piece("vine",r),Vector3(-10.36,0,6.51))
			Art.instance(root,Art.get_piece("grapes",r),Vector3(-10.36,0,6.51))
			stock=Art.instance(root,Art.get_piece("grapes",r),v.VINES+Vector3(-1.,0,0))
			var mill:Vector3=v.PRESS+Vector3(-.84,0,-.61)
			Art.instance(root,Art.get_piece("press",r),mill)
			motion=Art.instance(root,Art.get_piece("wheel",r),mill+Vector3(.167,1.607,.759))
			Art.instance(root,Art.get_piece("oil",r),v.WORK+Vector3(2.47,0,-.56))
			for j in 3:
				Art.instance(root,Art.get_piece("vine",r),Vector3(10.79,0,(j-1)*5.23))
				Art.instance(root,Art.get_piece("grapes",r),Vector3(10.79,0,(j-1)*5.23))
		1:
			var at:Vector3=v.SLUICE+Vector3(-1.,0,-.72)
			Art.instance(root,Art.get_piece("lever",r),at)
			# The Dutch mill contains its own sails. Drive the brass wheel
			# on the canal switch to indicate whether the flow is active.
			v.rotor=Art.instance(root,Art.get_piece("wheel",r),at+Vector3(0,.844,.174))
			motion=Art.instance(root,Art.get_piece("lock",r),Vector3(-13.7,.1,-4.95))
			stock=Ferry.instance(root,Ferry.piece("boat"),BARGE)
			stock.rotation.y=PI*.5
			extra=Art.instance(stock,Art.get_piece("freight",r),Vector3(.86,.56,0))
			for sx in [-1,1]:
				var jetty:=Art.instance(root,Art.get_piece("bridge",r),Vector3(sx*13.72,0,-9.41))
				jetty.rotation.y=.05*sx
			var second:=Ferry.instance(root,Ferry.piece("boat"),Vector3(13.66,.08,-2.36))
			second.rotation.y=-PI*.5
		2:
			Route.instance(root,Route.get_piece("jet",r),v.WELL)
			Art.instance(root,Art.get_piece("hay",r),v.GRASS+Vector3(1.,0,-.44))
			Art.instance(root,Art.get_piece("fence",r),v.PASTURE+Vector3(1.43,0,.1))
			for j in 3:
				var hooves:=Art.instance(root,Art.get_piece("goat",j),v.PASTURE+Vector3(1.32+.21*sin(j*2.),0,(j-1)*1.6))
				hooves.rotation.y=-PI*.5
				var head:=Art.instance(hooves,Art.get_piece("goat_head",j),Vector3(0,.641,.45))
				cattle.append([hooves,head])
			for top in [LOWER,UPPER]:
				var tower:=Art.instance(root,Art.get_piece("tower",r),top*Vector3(1,0,1))
				tower.scale.y=top.y/3.5
			var wire:=Art.new()
			for i in 16:
				wire.rod(line_at(i/16.),line_at((i+1)/16.),.041,Color("#4f3e39"))
			Art.instance(root,wire.finish())
			motion=Art.instance(root,Art.get_piece("lift",r),line_at(0.))
			motion.rotation.y=-.31
			stock=Art.instance(motion,Art.get_piece("milk",r),Vector3(0,-1.67,0))
			Art.instance(root,Art.get_piece("milk",r),v.WORK+Vector3(2.58,0,-.56))
		3:
			Folio.place(root,27,3,3.54,v.WELL+Vector3(-.57,0,-1.23))
			for j in 2:
				var at:Vector3=v.CANALS[j]
				var lever:=Art.instance(root,Art.get_piece("lever",r),at+Vector3(-.77,0,-.45))
				var strip:=Art.instance(root,Art.get_piece("irrigation",j))
				var wheel:=Art.instance(root,Art.get_piece("float",r),lever.position+Vector3(.04,.844,.163))
				water.append([strip,wheel])
			for j in 3:
				var camel:=Art.instance(root,Art.get_piece("camel",j),HIDEOUT+Vector3(0,0,j*2.35))
				camel.rotation.y=PI
				var legs:=[]
				for k in 4:
					var shin:=Art.instance(camel,Art.get_piece("leg",r),Vector3(.225 if k%2 else -.225,.867,-.406 if k<2 else .409))
					legs.append(shin)
				camels.append([camel,legs])
		4:
			Art.instance(root,Art.get_piece("shrine",r),v.LAMP+Vector3(.62,0,-.5))
			for glade in v.GLOW:
				Art.instance(root,Art.get_piece("nest",r),glade)
			beam=OmniLight3D.new()
			root.add_child(beam)
			beam.light_color=Color("#b8ff6a")
			beam.omni_range=4.8
			for i in 8:
				var lantern:=Art.instance(root,Art.get_piece("fire",r),Vector3((1 if i%2 else -1)*1.36,0,(-1 if i<4 else 1)*(1.61 if i%4<2 else 4.97)))
				lantern.rotation.y=i*1.931
	animate(v,0.)

func ship()->void:
	# Several crates belonging to one order travel in the same boat/caravan.
	if countdown<=0.:countdown=7.6 if camels.is_empty() else 17.45

# Tangents and positions on two joined semicircles. The return lane runs
# behind the palms so a caravan never disappears or clips through the stalls.
func circuit(position:float)->Vector3:
	var d:=fposmod(position,LAP)
	if d<STRAIGHT:return Vector3(HIDEOUT.x,0,10.45-d)
	d-=STRAIGHT
	var x:=HIDEOUT.x+BEND
	var z:=10.45-STRAIGHT
	if d<PI*BEND:return Vector3(x-BEND*cos(d/BEND),0,z-BEND*sin(d/BEND))
	d-=PI*BEND
	if d<STRAIGHT:return Vector3(x+BEND,0,z+d)
	d-=STRAIGHT
	return Vector3(x+BEND*cos(d/BEND),0,10.45+BEND*sin(d/BEND))

func line_at(t:float)->Vector3:
	return UPPER.lerp(LOWER,t)+Vector3(0,-.33*sin(t*PI),.31)
func animate(v,dt:float)->void:
	var s:Dictionary=v.state
	var calm:bool=v.c.profile.calm
	var time:float=v.clock if not calm else 0.
	for i in flags.size():flags[i].visible=i<s.tier
	for i in delivery.size():delivery[i].visible=i<s.boxes
	if s.trips!=last:
		last=s.trips
		step=1.6
	countdown=maxf(0.,countdown-dt)
	step=maxf(0.,step-dt)
	var transit:=countdown/7.6
	match v.region:
		0:
			stock.visible=s.material==0
			if not calm and step>0:motion.rotation.z+=dt*step*4.
		1:
			var lock:float=.15 if s.power==0 and countdown<=0. else -1.15
			motion.position.y=lock if calm else move_toward(motion.position.y,lock,dt*1.92)
			extra.visible=transit>.49
			var rise:float=1.-absf(2.*transit-1.)
			stock.position=BARGE+Vector3(0,.028*sin(time*2.65),-10.95*smoothstep(0.,1.,rise) if not calm else 0.)
			stock.rotation.y=PI*.5+PI*(1.-smoothstep(.42,.55,transit))*smoothstep(0.,.12,transit) if not calm else PI*.5
			stock.rotation.x=.018*sin(time*2.7)
		2:
			for i in cattle.size():
				var goat:Array=cattle[i]
				goat[0].rotation.y=-PI*.5+.258*sin(i*1.94+time*.72)
				goat[1].rotation.x=.32+.27*sin(i*2.9+time*2.37)+step*.165
			var t:float=1.-s.travel/3.4 if s.travel>0 else (.87 if s.power>0 else .13)
			if calm:t=.87 if s.power>0 else .13
			var at:=line_at(clampf(t,.13,.87))
			motion.position=at if s.travel>0 or calm or dt==0. else motion.position.move_toward(at,dt*4.3)
			motion.rotation.z=.034*sin(time*2.37)
			stock.visible=s.travel>0 or s.power>0
		3:
			for j in 2:
				var wet:bool=s.irrigation[j]>0
				water[j][0].visible=wet
				var rotation:=1.57 if wet else 0.
				water[j][1].rotation.z=rotation if calm else move_toward(water[j][1].rotation.z,rotation,dt*3.)
			for j in camels.size():
				var camel:Node3D=camels[j][0]
				var pace:=sin(time*7.9-j*1.1) if countdown>0 and not calm else 0.
				var distance:=10.45-HIDEOUT.z-j*2.35
				if not calm and countdown>0.:distance+=LAP*(1.-countdown/17.45)
				var at:=circuit(distance)
				var forward:=circuit(distance+.055)-at
				camel.rotation.y=atan2(forward.x,forward.z)
				camel.position=at+Vector3.UP*.052*absf(pace)
				for k in 4:
					camels[j][1][k].rotation.x=pace*(.31 if k in [0,3] else -.31)
		4:
			beam.position=(v.LAMP if s.light>0 else (v.g.player.position-v.ORIGIN if s.material>0 else v.GLOW[s.swarm]))+Vector3.UP*1.25
			beam.light_energy=2.3+.38*sin(time*2.11)
