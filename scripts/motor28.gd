extends "res://scripts/coachwork28.gd"

const PALETTE := [Color("dc3836"),Color("2769a6"),Color("ef7993"),Color("369579"),Color("3fa98c"),Color("f09a23"),Color("a574d1"),Color("176470")]
const TRUCK_SCALE:=.692
const TYRE_RADIUS:=.411
const CARGO_Z:=-1.351
const HATCH_Y:=2.491
const APRON_TOP:=.093
const BERTH_X:=-9.72
const CRATE_SCALE:=.816
const RAMP:=Vector3(-12.68,APRON_TOP-.16,2.1)
const SILL:=.003
const AXLES:=[2.342,.455,-.398,-1.818,-2.671]
static var stock:={}
static var rims:={}

static func rim(big:bool,terrain:=false)->Mesh:
	var k:=int(big)*2+int(terrain)
	if not rims.has(k):
		var g=new()
		g.wheel(TYRE_RADIUS if big else .378,.312 if big else .322,terrain)
		rims[k]=g.finish()
	return rims[k]

static func wheels(parent:Node3D,slot:int)->void:
	var wheel_group:=Node3D.new()
	wheel_group.name="RoadWheels"
	parent.add_child(wheel_group)
	var big:=slot==7
	for z in (AXLES if big else [-.902,.902]):
		for s in [-1,1]:
			var tire:=MeshInstance3D.new()
			tire.mesh=rim(big,slot==2)
			tire.position=Vector3(s*(.732 if big else .774),TYRE_RADIUS if big else .378,z)
			wheel_group.add_child(tire)

static func roll(body:Node3D,angle:float)->void:
	var group:=body.get_node_or_null("RoadWheels")
	if group:
		for item in group.get_children():item.rotation.x=fposmod(item.rotation.x+angle,TAU)

static func delivery(vessel:Node3D)->void:
	var body:=vessel.get_child(0) as MeshInstance3D
	if body.has_node("RoadWheels"):return
	body.mesh=part(13,7,false)
	body.material_override=null
	body.set_surface_override_material(0,null)
	body.transform=Transform3D(Basis(UP,PI).scaled(Vector3.ONE*TRUCK_SCALE),UP*SILL)
	wheels(body,7)
	for key in ["TailLift","CargoShutter","ShutterHandle"]:
		var panel_view:=MeshInstance3D.new()
		panel_view.name=key
		panel_view.mesh=mechanism(key)
		body.add_child(panel_view)
	var shade:=MeshInstance3D.new()
	var oval:=PlaneMesh.new()
	oval.size=Vector2(1.973,5.495)
	var ink:=ShaderMaterial.new()
	ink.shader=preload("res://shaders/contact_shadow.gdshader")
	oval.material=ink
	shade.mesh=oval
	shade.name="RoadShade"
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vessel.add_child(shade)
	shade.position.y=.007
	shutter(vessel,0.)

static func mechanism(key:String)->Mesh:
	if not stock.has(key):
		var g=new()
		match key:
			"TailLift":
				g.panel(Vector3(0,-.071,0),Vector3(1.271,.082,2.813),TEAL,.032)
				for k in 8:
					g.panel(Vector3(0,-.018,(k-3.5)*.352),Vector3(1.263,.036,.344),Color("97603e") if k%2 else Color("ad7446"),.011,TIMBER)
				for s in [-1,1]:
					g.panel(Vector3(.624*s,.014,0),Vector3(.034,.076,2.759),GOLD,.015,METAL)
			"CargoShutter":
				g.panel(Vector3.ZERO,Vector3(1.408,.083,2.952),Color("f7dfb3"),.041)
			"ShutterHandle":
				g.pin(Vector3.ZERO,X,.029,1.323,GOLD,METAL)
				g.panel(Vector3(0,.026,0),Vector3(.257,.039,.079),SUN,.019,METAL)
		stock[key]=g.finish()
	return stock[key]

static func lift_height(open:float)->float:
	# Leave room for the tallest bouquet before moving the shutter.
	return lerpf(1.381,2.276,smoothstep(.57,1.,open))

static func shutter(vessel:Node3D,open:float)->void:
	var body:=vessel.get_child(0) as Node3D
	if not body or not body.has_node("TailLift"):return
	if is_equal_approx(body.get_meta("open_hatch",-1.),open):return
	body.set_meta("open_hatch",open)
	var tray:Node3D=body.get_node("TailLift")
	var blind:Node3D=body.get_node("CargoShutter")
	var lip:Node3D=body.get_node("ShutterHandle")
	tray.position=Vector3(0,lift_height(open),CARGO_Z)
	var t:=smoothstep(0.,.55,open)
	# Retract into the cassette at the rear edge of the roof.
	blind.visible=t<.999
	blind.scale.z=maxf(.001,1.-t)
	blind.position=Vector3(0,HATCH_Y,CARGO_Z-1.476*t)
	lip.position=Vector3(0,HATCH_Y+.014,CARGO_Z+1.452*(1.-2.*t))

static func loading(cargo:bool,pause:float,elapsed:float)->float:
	if pause<=0.:return 1. if cargo else 0.
	return 1.-smoothstep(.0,.56,elapsed) if cargo else 0.

static func drive(vessel:Node3D,previous_x:float)->void:
	if not vessel.get_child_count():return
	var body:=vessel.get_child(0) as Node3D
	var wheels_on_road:=body.get_node_or_null("RoadWheels")
	if not wheels_on_road:return
	var x:=vessel.position.x
	var dx:=previous_x-x
	if is_zero_approx(dx) and x>RAMP.x+2.7:
		vessel.position.y=APRON_TOP
		return
	roll(body,dx/(TYRE_RADIUS*TRUCK_SCALE))
	# Follow the planks with each axle. The suspension moves the frame and
	# lift together while all ten tyres remain grounded.
	var rise:=.0
	for z in AXLES:rise=maxf(rise,deck(x-z*TRUCK_SCALE))
	vessel.position.y=rise
	for wheel in wheels_on_road.get_children():
		var contact:=deck(x-wheel.position.z*TRUCK_SCALE)
		wheel.position.y=TYRE_RADIUS+(contact-rise)/TRUCK_SCALE

static func deck(x:float)->float:
	return APRON_TOP*smoothstep(RAMP.x-.903,RAMP.x-.654,x)

static func apron()->Mesh:
	if not stock.has("berth"):
		var g=new()
		# A level bed of staggered sandstone pavers, flush with the ramp.
		g.panel(Vector3(0,.016,0),Vector3(4.708,.121,1.747),Color("ad8762"),.055,MATTE)
		for j in 4:
			var n:=7+j%2
			var x:=-2.347
			for i in n:
				var w:=.336 if n==8 and (i==0 or i==7) else .671
				var tint:=Color("d6ac88").lerp(Color("f3d9ba"),.21+.182*cos(i*4.29+j*7.7))
				g.panel(Vector3(x+w*.5,APRON_TOP-.032,(j-1.5)*.432),Vector3(w-.011,.064,.424),tint,.017,MATTE)
				x+=w
		stock["berth"]=g.finish()
	return stock["berth"]

static func footway(start:Vector3,end:Vector3)->Mesh:
	var g=new()
	var delta:=end-start
	var frame:=Basis(UP,atan2(delta.x,delta.z))
	var count:=ceili(delta.length()/.205)
	var step:float=delta.length()/count
	# Flush boardwalk crosses the stone loading bay. No coplanar faces
	# with the bay and no intersecting ends at the bend in the road.
	g.panel((start+end)*.5+UP*.039,Vector3(.833,.051,delta.length()+step),Color("784130"),.017,TIMBER,frame)
	for i in range(count+1):
		var p:=start.lerp(end,float(i)/count)
		var oak:=Color("cc8148").lerp(Color("f0b768"),.42+.4*cos(2.31*i))
		g.panel(p+UP*.068,Vector3(.884,.042,step-.009),oak,.013,TIMBER,frame)
		if absf(p.z-1.4)<.99:continue
		for side in [-1,1]:
			g.pin(p+frame.x*.348*side+UP*.089,UP,.015,.006,Color("825336"),METAL,7)
	return g.finish()

static func produce_box()->Mesh:
	if not stock.has("freight"):
		var g=new()
		g.panel(UP*.051,Vector3(.504,.086,.434),WOOD,.019,TIMBER)
		for s in [-1,1]:
			for j in 2:
				var y:=.124+j*.109
				g.panel(Vector3(.232*s,y,0),Vector3(.04,.102,.434),HONEY if j else WOOD,.013,TIMBER)
				g.panel(Vector3(0,y,.194*s),Vector3(.491,.102,.043),HONEY if j else WOOD,.013,TIMBER)
			for k in [-1,1]:
				g.panel(Vector3(.223*s,.153,.187*k),Vector3(.073,.283,.071),GOLD,.018,METAL)
				g.pin(Vector3(.222*s,.22,.228*k),Z,.018,.02,IVORY,METAL,6)
		stock["freight"]=g.finish()
	return stock["freight"]

static func crate_offset(i:int,open:=1.)->Vector3:
	# The eight physical crates travel on the same lift, in two rows of four.
	var y:=SILL+TRUCK_SCALE*lift_height(open)-.008*CRATE_SCALE
	return Vector3(-CARGO_Z*TRUCK_SCALE+.469*((i%4)-1.5),y,.393*(floori(i/4.)-.5))

static func part(sheet:int,slot:int,complete:=true,tint:Color=Color.TRANSPARENT,loaded:=true)->Mesh:
	var id:="%d:%d:%s:%s:%s"%[sheet,slot,complete,tint.to_html(),loaded]
	if not stock.has(id):
		var g=new()
		match sheet:
			13:
				if slot==3:g.bicycle(complete)
				else:g.truck(slot,complete,tint,loaded)
			12:g.equipment(slot,complete,tint)
			22:
				match slot:
					2:g.engine()
					7:g.airplane()
					_:g.boat(slot)
			_:g.boat(1)
		stock[id]=g.finish()
	return stock[id]

static func fitted(m:Mesh,width:float,yaw:=0.,along_z:=false)->Mesh:
	var key:="%d_%s_%s_%s"%[m.get_instance_id(),width,yaw,along_z]
	if not stock.has(key):
		var rot:=Basis(UP,yaw)
		var data:=m.surface_get_arrays(0)
		var points:PackedVector3Array=Transform3D(rot,Vector3.ZERO)*data[Mesh.ARRAY_VERTEX]
		var bounds:=AABB(points[0],Vector3.ZERO)
		for p in points:bounds=bounds.expand(p)
		var factor:=width/(bounds.size.z if along_z else bounds.size.x)
		var center:=bounds.get_center()
		center.y=bounds.position.y
		var b=new()
		b.stamp(m,-center*factor,rot,factor)
		stock[key]=b.finish()
	return stock[key]

static func model(sheet:int,slot:int,width:float)->Mesh:
	var yaw:=-1.03 if sheet==13 and slot==7 else -.904
	if sheet==12 and slot>=3:yaw=-.48
	if sheet==13 and slot==3:yaw=-1.153
	return fitted(part(sheet,slot),width,yaw)

static func display(parent:Node3D,sheet:int,slot:int)->MeshInstance3D:
	var art:=MeshInstance3D.new()
	art.mesh=model(sheet,slot,2.14)
	parent.add_child(art)
	var bounds:=art.mesh.get_aabb()
	art.scale=Vector3.ONE*minf(1.,1.95/bounds.size.y)
	return art

func lamp(pos:Vector3,r:float)->void:
	pin(pos,Z,r,r*.79,GOLD,METAL)
	pin(pos+Z*r*.418,Z,r*.816,r*.18,SUN,METAL)
	ball(pos+Z*r*.48,Vector3(1.37,1.37,.67)*r,IVORY,LIGHT)

func fender(pos:Vector3,r:float,w:float,c:Color)->void:
	var path:=[Vector2(-.49,-.076),Vector2(-.55,-.04),Vector2(-.55,.02),Vector2(-.43,.06),Vector2(.43,.06),Vector2(.55,.02),Vector2(.55,-.04),Vector2(.49,-.076)]
	for i in 17:
		var dir:=UP.rotated(X,(i/16.-.5)*3.11)
		for j in path.size():
			var q:Vector2=path[j]
			var t:Vector2=(path[(j+1)%path.size()]-path[(j+path.size()-1)%path.size()]).normalized()
			point(pos+X*q.x*w+dir*(r+q.y),(dir*t.x-X*t.y).normalized(),c,0)
			if i and j:
				var k:=v.size()-1
				face(k-9,k-8,k,k-1)

# Height, half-width, trailing and leading edge, corner radius.
# Successive sections describe one continuous moulding above the windshield.
const FAIRING:=[
	[2.137,.704,.789,1.914,.103],
	[2.165,.741,.745,1.944,.119],
	[2.237,.757,.711,1.964,.145],
	[2.366,.747,.707,1.956,.167],
	[2.456,.734,.714,1.928,.176],
	[2.541,.711,.727,1.884,.198],
	[2.611,.677,.758,1.828,.208],
	[2.669,.621,.811,1.749,.213],
	[2.707,.548,.878,1.651,.208],
	[2.7205,.468,.957,1.516,.183]]

func fairing_point(row:int,corner:int,axis:Vector3)->Vector3:
	var d:Array=FAIRING[row]
	var x:float=(d[1]-d[4])*(1 if corner==0 or corner==3 else -1)
	var z:float=d[3]-d[4] if corner<2 else d[2]+d[4]
	return Vector3(x,d[0],z)+axis*d[4]

func fairing()->void:
	const N:=24
	var base:=v.size()
	for j in FAIRING.size():
		for corner in 4:
			for i in 6:
				var a:float=PI*.5*(corner+i/5.)
				var axis:=Vector3(cos(a),0,sin(a))
				var p:=fairing_point(j,corner,axis)
				var rise:=fairing_point(mini(j+1,FAIRING.size()-1),corner,axis)-fairing_point(maxi(j-1,0),corner,axis)
				var n:=rise.cross(axis.cross(UP)).normalized()
				if j==FAIRING.size()-1:n=UP
				point(p,n,TEAL.lightened(.032*j/FAIRING.size()),0)
		if j:
			for i in N:
				var k:=base+j*N+i
				var m:=base+j*N+(i+1)%N
				face(k-N,m-N,m,k)
	var top:=v.size()
	point(Vector3(0,2.7205,1.208),UP,TEAL.lightened(.031),0)
	for i in N:
		ix.append(top)
		ix.append(top-N+i)
		ix.append(top-N+(i+1)%N)
	# Set the enamel petals onto the curved surface rather than a vertical plane.
	var flower_start:=v.size()
	var origin:=Vector3(0,2.501,1.905)
	var axis:=Vector3(0,.558,.83).normalized()
	var tangent:=Vector3(0,axis.z,-axis.y)
	daisy(origin,axis,.202)
	for i in range(flower_start,v.size()):
		var offset:=v[i]-origin
		var h:=origin.y+offset.dot(tangent)*tangent.y
		var depth:=offset.dot(axis)
		var j:=1
		while j<FAIRING.size()-1 and FAIRING[j][0]<h:j+=1
		var last:Array=FAIRING[j-1]
		var current:Array=FAIRING[j]
		var z:=lerpf(last[3],current[3],inverse_lerp(last[0],current[0],h))
		v[i]=Vector3(offset.x,h,z+.026)+axis*depth

func cab_glass(at:Vector3,size:Vector3,side:bool)->void:
	var start:=v.size()
	panel(at,size,GLASS,.069 if side else .086,WINDOW)
	# Give the glass its own UV island so its reflections remain aligned
	# after the catalogue bakes the vehicle orientation into the vertices.
	glazing.resize(v.size())
	for i in range(start,v.size()):
		var uv:Vector3=(v[i]-at)/size+Vector3.ONE*.5
		glazing[i]=Vector2(1.+(uv.z if side else uv.x),uv.y)

func headlight(p:Vector3)->void:
	pin(p-Z*.094,Z,.212,.242,TEAL,0,20)
	pin(p,Z,.187,.135,GOLD,METAL,20)
	pin(p+Z*.064,Z,.157,.046,Color("ff9421"),LIGHT,18)
	ball(p+Z*.073,Vector3(.279,.279,.168),Color("fff3a7"),LENS,Basis.IDENTITY,16)
	ball(p+Vector3(-.054,.064,.143),Vector3(.063,.036,.027),WHITE,LIGHT)

func tandem_guards()->void:
	# Two short arches join over each pair of tyres. The narrow rolled lip
	# stands out past the wheel face without reducing suspension clearance.
	var profile:=[Vector2(.579,.447),Vector2(.58,.506),Vector2(.901,.506),Vector2(.932,.496),Vector2(.951,.467),Vector2(.949,.452),Vector2(.932,.438),Vector2(.907,.436),Vector2(.585,.436)]
	for side in [-1,1]:
		for j in range(1,AXLES.size()):
			var c:Color=TEAL if j<3 else Color("86532e")
			var low:float=-1.108 if j%2 else -1.54
			var high:float=1.54 if j%2 else 1.108
			for i in 17:
				var dir:=UP.rotated(X,lerpf(low,high,i/16.))
				var center:=Vector3(0,TYRE_RADIUS,AXLES[j])
				for k in profile.size():
					var q:Vector2=profile[k]
					var t:Vector2=(profile[(k+1)%profile.size()]-profile[(k+profile.size()-1)%profile.size()]).normalized()
					var normal:Vector3=(dir*t.x-X*side*t.y).normalized()
					point(center+X*side*q.x+dir*q.y,normal,c.lightened(.093) if k==3 or k==4 else c,0)
					if i and k:
						var head:=v.size()-1
						face(head-10,head-9,head,head-1)

func exhaust(side:float)->void:
	var foot:=Vector3(.855*side,.774,.786)
	var outer:=X*side
	pin(foot+UP*.906,UP,.054,1.812,GOLD,METAL,16)
	pin(foot+UP*.814,UP,.102,1.223,GOLD,METAL,16)
	for layer in [.211,.271,1.358,1.414]:
		pin(foot+UP*layer,UP,.114,.046,SUN,METAL,16)
	for i in 7:
		var at:=foot+outer*.102+UP*(.405+i*.137)
		panel(at,Vector3(.017,.068,.071),Color("94511e"),.008,METAL)
	# Swept pipe end and recessed dark opening.
	var end:=foot+UP*1.806
	for i in 5:
		var a:=.215*i
		var b:=a+.215
		var p:=end+Vector3(0,.097*sin(a),.097*(cos(a)-1.))
		var q:=end+Vector3(0,.097*sin(b),.097*(cos(b)-1.))
		rod(p-Vector3(0,.008*cos(a),-.008*sin(a)),q,.055,SUN,METAL,14)
		if i==4:
			var axis:=Vector3(0,cos(b),-sin(b))
			pin(q,axis,.056,.021,SUN,METAL,14)
			pin(q+axis*.011,axis,.041,.013,SHADE,MATTE,14)

func cab(c:Color,paint:Color,z:float,length:float,floor_y:float,roof:float,big:bool,jeep:bool,flat:bool)->void:
	var h:=roof-floor_y
	var glass_h:=h-(.168 if big else .14)
	var front:=z+length*.5
	var mid_height:=floor_y+h*.483
	var start:=v.size()
	# Window trim and glass share the exact same rake as the cab. The roof
	# flares very slightly over the upper gasket at the front and sides.
	if jeep:
		panel(Vector3(0,mid_height,front-.047),Vector3(1.411,h+.106,.142),c,.068)
	else:
		panel(Vector3(0,mid_height,z),Vector3(1.468,h+.201,length+.026),paint,.179)
		for s in [-1,1]:
			var p:=Vector3(.696*s,mid_height,z-.017)
			var span:=length-.236
			panel(p,Vector3(.151,glass_h+.036,span+.048),SHADE,.074,MATTE)
			cab_glass(p+X*.017*s,Vector3(.144,glass_h-.008,span),true)
			if flat or big:
				panel(p+Vector3(.094*s,0,-.214),Vector3(.019,glass_h-.018,.029),SUN,.009,METAL)
		panel(Vector3(0,mid_height,z-length*.5+.039),Vector3(1.106,glass_h-.069,.151),GLASS,.072,WINDOW)
	var windscreen:=Vector3(0,mid_height,front-.008)
	panel(windscreen,Vector3(1.348,glass_h+.047,.178),SHADE,.084,MATTE)
	cab_glass(windscreen+Z*.018,Vector3(1.285,glass_h-.014,.175),false)
	if big:panel(windscreen+Z*.116,Vector3(.03,glass_h,.044),GOLD,.014,METAL)
	for s in [-1,1]:
		var pivot:=windscreen+Vector3(.471*s,-glass_h*.509,.124)
		var upper:=pivot+Vector3(-.171*s,.155,0)
		ball(pivot,Vector3.ONE*.064,SUN,METAL,Basis.IDENTITY,6)
		rod(pivot,upper,.019,GOLD)
		rod(upper+X*.096*s,upper-X*.234*s+UP*.03,.016,TYRE,MATTE)
	if big:
		fairing()
		panel(Vector3(0,roof-.078,front+.066),Vector3(1.56,.082,.437),IVORY,.041,METAL)
		panel(Vector3(0,roof-.041,front+.068),Vector3(1.572,.083,.423),TEAL,.04)
		for k in [-.501,-.173,.173,.501]:
			var marker:=Vector3(k,roof+.017,front+.178)
			ball(marker,Vector3(.121,.126,.159),GOLD,METAL)
			ball(marker+Z*.046,Vector3(.088,.09,.107),SUN,LIGHT)
	elif not jeep:
		var hood:=Vector3(0,roof+.047,z)
		var lid:=v.size()
		panel(hood,Vector3(1.574,.334,length+.226),paint,.166)
		# A broad, crowned bubble roof with a rolled drip rail.
		for i in range(lid,v.size()):
			var q:=v[i]-hood
			if q.y>0.:
				var fall:=.063*q.x*q.x+.091*q.z*q.z
				v[i].y+=(.087-fall)*q.y/.167
				ns[i]=(ns[i]+Vector3(.126*q.x,0,.182*q.z)*ns[i].y).normalized()
		if flat or c==PALETTE[5]:
			for k in [-1,1]:
				var marker:=Vector3(k*.462,roof+.223,front+.018)
				ball(marker,Vector3(.127,.131,.173),GOLD,METAL)
				ball(marker+Z*.044,Vector3(.092,.086,.117),SUN,LIGHT)
	# Taper and slope the windscreen. Transform normals by the inverse
	# transpose so the horizon reflection crosses the seam continuously.
	var slope:=.25 if jeep else (.147 if big else .231)
	for i in range(start,v.size()):
		var p:=v[i]
		var n:=ns[i]
		var height:float=p.y-floor_y
		var sx:=1.-height*.048
		var sz:=1.-height*slope*.359
		v[i]=Vector3(p.x*sx,p.y,z+(p.z-z)*sz-height*slope*.815)
		ns[i]=Vector3(n.x/sx,n.y+n.x*p.x*.048/sx+n.z*slope*(.815+.359*(p.z-z))/sz,n.z/sz).normalized()
	if jeep:
		for k in [-1,0,1]:lamp(Vector3(k*.333,roof+.135,z-.427),.129)
		pin(Vector3(0,roof,z-.427),X,.055,1.228,SUN)
		for s in [-1,1]:
			var corner:=Vector3(.619*s,roof-.033,z-.427)
			ball(corner,Vector3.ONE*.129,GOLD,METAL)
			rod(corner,corner-UP*.839,.058,GOLD)
			var seat:=Vector3(s*.327,floor_y+.077,z-.197)
			panel(seat,Vector3(.538,.521,.169),WOOD,.082,TIMBER,Basis(X,-.089))
			for j in range(-2,3):panel(seat+Vector3(.09*j,0,.068),Vector3(.083,.425,.092),HONEY,.041,TIMBER)
		loop(Vector3(.321,floor_y+.151,z+.205),Vector3(0,.671,-.741).normalized(),.142,.022,SHADE,MATTE)
	else:
		panel(Vector3(0,floor_y,z),Vector3(1.535,.06,length+.147),c.lightened(.09),.028)

func truck(slot:int,complete:bool,tint:Color,loaded:bool)->void:
	var c:Color=PALETTE[slot] if tint.a==0 else tint
	var big:=slot==7
	var jeep:=slot==2
	var flat:=slot==4
	var nose:=3.038 if big else 1.484
	var z:=1.363 if big else (.658 if flat else .295)
	var floor_y:=1.369 if big else (1.185 if flat else 1.074)
	var roof:=2.244 if big else 1.86
	if flat:roof=2.008
	var length:=1.115 if big else (1.574 if flat else .987)
	var front:=z+length*.5
	var grille_top:=1.543 if big else 1.125
	var grille_bottom:=.46 if big else .416
	var track:=.732 if big else .774
	var radius:=TYRE_RADIUS if big else .378
	var paint:Color=IVORY if slot==1 else c
	panel(UP*.532,Vector3(1.185,.289,nose*1.939),SHADE,.094,MATTE)
	if big:
		panel(Vector3(0,.771,-1.202),Vector3(1.371,.358,3.719),TEAL.darkened(.41),.067)
		for side in [-1,1]:
			panel(Vector3(.628*side,.68,-1.13),Vector3(.213,.362,.771),TEAL,.075)
			for k in [-1,1]:panel(Vector3(.738*side,.68,-1.13+.207*k),Vector3(.054,.344,.061),IVORY,.023,METAL)
	for axle in (AXLES if big else [-.902,.902]):
		pin(Vector3(0,radius,axle),X,.099,track*2.,TREAD,MATTE,8)
		for s in [-1,1]:
			var hub:=Vector3(s*track,radius,axle)
			if complete:stamp(rim(big,jeep),hub)
			if axle>1. or not big:fender(hub,radius+.09,.406,IVORY if jeep else c)
	panel(Vector3(0,(floor_y+.545)*.5,z),Vector3(1.518,floor_y-.545+.2,length+.169),c,.144)
	cab(c,paint,z,length,floor_y,roof,big,jeep,flat)
	for s in [-1,1]:
		var at:=Vector3(.747*s,(floor_y+.537)*.5,z)
		panel(at,Vector3(.055,floor_y-.44,length*.823),c.darkened(.4),.026)
		panel(at+X*.017*s,Vector3(.058,floor_y-.478,length*.785),c,.027)
		panel(Vector3(.787*s,floor_y-.114,z-.227),Vector3(.061,.053,.206),SUN,.026,METAL)
		panel(Vector3(.776*s,.379,z-.145),Vector3(.328,.108,.857),IVORY,.052,METAL)
		if not big:daisy(Vector3(.81*s,.817,z-.017),X*s,.149)
		var mirror:=Vector3(.942*s,floor_y+.218,front-.124)
		rod(mirror,Vector3(.688*s,floor_y+.065,front-.19),.033,GOLD)
		ball(mirror,Vector3(.188,.238,.16),GOLD,METAL)
		ball(mirror-Z*.047,Vector3(.146,.186,.098),GLASS,WINDOW)
		if not flat:
			panel(Vector3(.638*s,.958 if big else .789,(nose+front)*.5),Vector3(.36,.445,nose-front-.032),c,.129)
			if big:
				panel(Vector3(.541*s,1.304,(nose+front)*.5),Vector3(.049,.129,nose-front-.104),IVORY,.021,METAL)
				panel(Vector3(.793*s,1.276,z+.063),Vector3(.066,.09,length-.205),IVORY,.03,METAL)
				for k in 3:pin(Vector3(.562*s,1.324,nose-.227-k*.115),X,.022,.042,GOLD)
				pin(Vector3(.799*s,1.15,z+.287),X,.05,.077,GOLD)
		if big:headlight(Vector3(.668*s,.898,nose+.007))
		else:lamp(Vector3(.594*s,.783,nose-.068),.15)
		for t in [0,1]:ball(Vector3(.648*s,.436 if t==0 else .652,-nose+.032),Vector3(.126,.116,.085),RUBY,LIGHT)
	# Hood, radiator, enamel bumper and inset headlamps.
	if not flat:
		var depth:=nose-front+.166
		var bonnet:=v.size()
		panel(Vector3(0,(grille_top+.566)*.5,nose-depth*.5),Vector3(1.067,grille_top-.486,depth),c,.217)
		for i in range(bonnet,v.size()):
			if v[i].y>grille_top-.177:
				v[i].y+=.038-.15*v[i].x*v[i].x
				ns[i]=(ns[i]+X*.3*v[i].x*ns[i].y).normalized()
		rod(Vector3(0,grille_top+.077,front),Vector3(0,grille_top+.077,nose-.141),.022,SUN)
	else:
		daisy(Vector3(0,1.021,nose+.071),Z,.161)
		grille_top=.805
	var h:=grille_top-grille_bottom
	var mid:=Vector3(0,grille_bottom+h*.5,nose)
	panel(mid,Vector3(.864,h,.155),IVORY,.075,METAL)
	panel(mid+Z*.064,Vector3(.741,h-.108,.084),SHADE,.039,MATTE)
	if jeep:
		for i in range(-3,4):panel(mid+Vector3(i*.107,0,.104),Vector3(.039,h-.117,.037),c,.017)
	else:
		var n:=9 if big else (2 if flat else 3)
		for i in n:
			panel(mid+Vector3(0,((i+.5)/n-.5)*(h-.107),.109),Vector3(.747,.044 if big else .05,.048),SUN,.02,METAL)
		if big:panel(mid+Z*.137,Vector3(.047,h-.071,.036),IVORY,.016,METAL)
	panel(Vector3(0,.37,nose+.02),Vector3(1.674,.224,.258),IVORY,.099,METAL)
	for side in [-1,1]:
		panel(Vector3(side*.554,.376,nose+.126),Vector3(.123,.333,.132),GOLD,.05,METAL)
	if not flat:
		var crest:=Vector3(0,grille_top+.046,nose-.117) if not jeep else Vector3(0,grille_top+.082,nose-.347)
		daisy(crest,UP if jeep else Vector3(0,.769,.639).normalized(),.146)
	if big:semi(complete)
	elif slot in [5,6]:box_van(slot,c)
	elif jeep:jeep_back(c)
	else:pickup(slot,c,loaded)

# The trailer is hollow. Rounded rectangular lofts turn the outer skin over
# the roof edge, through the metal gasket and down to the interior floor.
func cargo_shell()->void:
	var enamel:=Color("ffe7c0")
	var liner:=Color("76513c")
	var contour:=[
		[.984,.841,1.63,.092,-.827,enamel],
		[1.061,.921,1.716,.125,-.127,enamel],
		[2.319,.921,1.716,.125,.043,enamel],
		[2.399,.904,1.7,.119,.489,enamel],
		[2.458,.848,1.644,.116,.843,enamel],
		[2.482,.789,1.584,.108,1.,enamel],
		[2.482,.726,1.521,.084,1.,enamel],
		[2.489,.708,1.503,.076,1.,GOLD],
		[2.489,.677,1.478,.073,1.,SUN],
		[2.458,.651,1.447,.066,.639,GOLD],
		[2.359,.651,1.447,.066,.0,WOOD],
		[1.243,.651,1.447,.066,.0,liner]]
	const N:=24
	var start:=v.size()
	for j in contour.size():
		var row:Array=contour[j]
		for quadrant in 4:
			var x:float=(row[1]-row[3])*(1 if quadrant==0 or quadrant==3 else -1)
			var z:float=(row[2]-row[3])*(1 if quadrant<2 else -1)
			for k in 6:
				var a:float=PI*.5*(quadrant+k/5.)
				var axis:=Vector3(cos(a),0,sin(a))
				var normal:Vector3=axis*sqrt(maxf(0.,1.-row[4]*row[4]))*(-1. if j>7 else 1.)+UP*row[4]
				var p:Vector3=Vector3(x,row[0],z+CARGO_Z)+axis*row[3]
				point(p,normal,row[5],METAL if j in [7,8,9] else (TIMBER if j>9 else 0))
		if j:
			for k in N:
				var a:=start+j*N+k
				var b:=start+j*N+(k+1)%N
				face(a-N,b-N,b,a)
	panel(Vector3(0,1.114,CARGO_Z),Vector3(1.7,.284,3.271),liner,.077,TIMBER)
	for side in [-1,1]:
		var x:float=.735*side
		rod(Vector3(x,2.527,CARGO_Z-1.45),Vector3(x,2.527,CARGO_Z+1.45),.026,GOLD)
		for i in range(-2,3):
			pin(Vector3(x,2.494,CARGO_Z+i*.715),UP,.034,.077,SUN)

func semi(closed:bool)->void:
	tandem_guards()
	for s in [-1,1]:
		exhaust(s)
		pin(Vector3(.773*s,.624,1.367),Z,.194,.777,GOLD,METAL,16)
		for t in [-1,1]:pin(Vector3(.773*s,.624,1.367+.224*t),Z,.201,.06,IVORY)
		panel(Vector3(.686*s,.893,-1.17),Vector3(.498,.111,3.728),TEAL,.048)
	# Separate trailer with twin green coachlines, riveted gilded cornice,
	# embossed medallions on both sides, a hinged pair of locking rear doors.
	var center:=Vector3(0,1.731,CARGO_Z)
	cargo_shell()
	if closed:
		stamp(mechanism("CargoShutter"),Vector3(0,HATCH_Y,CARGO_Z))
		stamp(mechanism("ShutterHandle"),Vector3(0,HATCH_Y+.014,CARGO_Z+1.452))
	for side in [-1,1]:
		for t in [-1,1]:
			panel(center+Vector3(.913*side,t*.621,0),Vector3(.035,.066,3.306),GOLD,.017,METAL)
			panel(center+Vector3(0,t*.621,1.711*side),Vector3(1.677,.066,.035),GOLD,.017,METAL)
			panel(center+Vector3(side*.919,t*.087,0),Vector3(.027,.109,3.324),TEAL,.01)
			panel(center+Vector3(side*.885,0,t*1.664),Vector3(.091,1.385,.106),GOLD,.041,METAL)
			for j in 10:
				ball(center+Vector3(side*.929,t*.622,(j-4.5)*.331),Vector3(.063,.082,.082),SUN,METAL,Basis.IDENTITY,6)
		var badge:Vector3=center+X*.948*side
		pin(badge,X*side,.44,.066,GOLD,METAL,28)
		pin(badge+X*.035*side,X*side,.397,.036,TEAL,0,28)
		daisy(badge+X*.07*side,X*side,.367)
		var door:=Vector3(.433*side,1.731,-3.074)
		panel(door,Vector3(.843,1.233,.04),WHITE,.018)
		rod(door+Vector3(-.25*side,-.58,-.06),door+Vector3(-.25*side,.58,-.06),.033,GOLD)
		for y in [-.435,.435]:panel(door+Vector3(.344*side,y,-.041),Vector3(.174,.089,.056),SUN,.021,METAL)
	for s in [-1,1]:
		for t in [-1,1]:
			var corner:=center+Vector3(.855*s,.589*t,-1.629)
			ball(corner,Vector3(.146,.197,.193),SUN,METAL)
		panel(Vector3(.523*s,.783,-3.066),Vector3(.614,.247,.206),TEAL,.092)
		for j in [-1,1]:pin(Vector3(.523*s+j*.127,.786,-3.173),Z,.073,.047,RUBY if j==-1 else SUN,LIGHT)
		for z in [-2.667,-1.814,-.399,.454]:
			panel(Vector3(.71*s,.417,z-.436),Vector3(.339,.445,.049),TREAD,.026,MATTE)
	panel(Vector3(0,.424,-3.1),Vector3(1.617,.121,.133),IVORY,.054,METAL)

func box_van(slot:int,c:Color)->void:
	var cooler:=slot==6
	var p:=Vector3(0,1.475,-.897)
	panel(p,Vector3(1.484,1.212,1.496),c if cooler else IVORY,.156)
	if cooler:
		panel(Vector3(0,2.191,.492),Vector3(1.038,.311,.624),IVORY,.071)
		for j in [-1,0,1]:panel(Vector3(0,2.191+j*.073,.811),Vector3(.84,.039,.034),SHADE,.012)
	else:
		for i in 4:
			var a:=p+Z*(i-1.5)*.374
			panel(a,Vector3(1.535,1.276,.406),Color("ebbe91"),.19,MATTE)
	for s in [-1,1]:
		for k in [-1,1]:
			panel(p+Vector3(.75*s,.507*k,0),Vector3(.048,.059,1.401),SUN if cooler else WOOD,.022,METAL)
			rod(p+Vector3(.752*s,-.525,.676*k),p+Vector3(.752*s,.525,.676*k),.023,GOLD)
		if cooler:daisy(p+X*.772*s,X*s,.259)
		else:
			for i in 4:
				var a:=p+Vector3(.792*s,0,(i-1.5)*.374)
				rod(a-UP*.547,a+UP*.434,.021,WOOD,TIMBER)
				pin(a-UP*.473,X,.061,.079,SUN)

func jeep_back(c:Color)->void:
	panel(Vector3(0,.881,-.823),Vector3(1.476,.604,1.339),c,.106)
	for k in [-1,1]:
		var a:=Vector3(k*.621,1.794,-.174)
		rod(a,a-Vector3(0,.639,1.036),.068,GOLD)
		panel(Vector3(k*.571,1.025,-.918),Vector3(.125,.512,1.012),IVORY,.061)
	stamp(rim(false,true),Vector3(0,1.119,-1.496),Basis(UP,PI*.5))

func pickup(slot:int,c:Color,loaded:bool)->void:
	var p:=Vector3(0,.984,-.865)
	panel(p-UP*.097,Vector3(1.517,.487,1.3),c,.113)
	crate(p+UP*.123,Vector3(1.438,.447,1.123),slot==0,loaded)

func crate(p:Vector3,size:Vector3,apples:=false,loaded:=true)->void:
	var a:=size.x*.5
	var b:=size.z*.5
	var h:=size.y
	panel(p+UP*.04,Vector3(size.x,.084,size.z),WOOD,.022,TIMBER)
	for side in [-1,1]:
		for row in 2:
			var y:=h*(.25+.5*row)
			panel(p+Vector3(a*side,y,0),Vector3(.07,h*.448,size.z),HONEY if row else WOOD,.024,TIMBER)
			panel(p+Vector3(0,y,b*side),Vector3(size.x,h*.448,.071),HONEY if row else WOOD,.024,TIMBER)
		for s in [-1,1]:
			panel(p+Vector3(a*side,h*.5,b*s),Vector3(.115,h+.042,.113),GOLD,.031,METAL)
			for y in [.23,.76]:ball(p+Vector3((a+.061)*side,y*h,b*s),Vector3.ONE*.056,IVORY,METAL,Basis.IDENTITY,6)
	if loaded:bouquet(p+UP*h,minf(a,b)*1.038,apples)

func bouquet(p:Vector3,r:float,apples:=false)->void:
	for i in 9:
		var a:=i*TAU/9.
		var rot:=Basis(UP,a)
		var pos:=p+rot*Vector3(0,.093*r,r*.584)
		ball(pos+rot*Z*r*.24,Vector3(.39,.313,.864)*r,Color("65a43f") if i%2 else Color("378347"),MATTE,rot*Basis(X,-.48),6)
		if apples:ball(pos+UP*r*.138,Vector3.ONE*r*.581,RUBY if i%2 else Color("f45333"),0)
	for i in 5:
		var dir:=UP if not i else Vector3(sin(i*1.571),.723,cos(i*1.571)).normalized()
		var pos:=p+dir*r*.594
		if apples:ball(pos,Vector3.ONE*r*.592,RUBY,0)
		else:
			var petal:Color=[Color("ec548a"),Color("ff95c3"),IVORY,Color("ffacc2"),Color("f4658c")][i]
			ball(pos,Vector3.ONE*r*.763,petal.darkened(.18),MATTE)
			daisy(pos+dir*r*.25,dir,r*.487,petal)

func loop(p:Vector3,axis:Vector3,r:float,w:float,c:Color,kind:=METAL,n:=20)->void:
	var path:=PackedVector2Array()
	for i in 7:
		var a:=TAU*i/6.
		path.append(Vector2(-w*sin(a),r+w*cos(a)))
	lathe(p,axis,path,c,kind,n)

func bicycle(complete:bool)->void:
	var pedal:=Vector3(0,.42,.041)
	var saddle:=Vector3(0,.846,-.242)
	var stem:=Vector3(0,1.144,.415)
	var crown:=Vector3(0,.804,.482)
	for z in [-.552,.529]:
		var hub:=Vector3(0,.307,z)
		var prev:=hub+UP.rotated(X,-1.306)*.333
		for i in range(1,17):
			var q:=hub+UP.rotated(X,-1.306+2.077*i/16.)*.333
			rod(prev,q,.026,PALETTE[3],0)
			rod(prev+UP*.012,q+UP*.012,.014,GOLD)
			prev=q
		if complete:
			for i in 14:rod(hub,hub+UP.rotated(X,i*TAU/14.)*.285,.0054,SUN)
			pin(hub,X,.051,.133,GOLD)
		loop(hub,X,.283,.024,TYRE,MATTE,28)
		loop(hub,X,.263,.015,GOLD,METAL,28)
		for s in [-1,1]:
			var end:Vector3=hub+X*.043*s
			rod(end,(saddle if z<0 else crown)+X*.03*s,.018,PALETTE[3],0)
			if z<0:rod(end,pedal,.021,PALETTE[3],0)
	rod(saddle,pedal,.027,PALETTE[3],0)
	rod(crown,stem,.026,GOLD)
	rod(pedal,crown,.034,PALETTE[3],0)
	var last:=saddle-UP*.132
	for i in range(1,11):
		var t:=i/10.
		var q:Vector3=(saddle-UP*.132).lerp(crown,t)-UP*.173*sin(t*PI)
		rod(last,q,.024,PALETTE[3],0)
		last=q
	for s in [-1,1]:
		var grip:=stem+Vector3(.242*s,.047,-.093)
		rod(stem,grip,.018,GOLD)
		pin(grip,X,.036,.118,WOOD,TIMBER)
		pin(pedal+X*.064*s,X,.106,.022,TEAL,0)
		daisy(pedal+X*.079*s,X*s,.077)
		if complete:
			var foot:=pedal+Vector3(.158*s,-.141*s,0)
			rod(pedal+X*.087*s,foot,.014,GOLD)
			panel(foot,Vector3(.121,.034,.086),HONEY,.015,METAL)
		rod(Vector3(.059*s,.67,-.689),Vector3(.059*s,.67,-.346),.014,GOLD)
		var saddlebag:=Vector3(.173*s,.733,-.565)
		panel(saddlebag,Vector3(.093,.248,.273),WOOD,.046,TIMBER)
		panel(saddlebag+Vector3(.053*s,.046,0),Vector3(.041,.135,.27),HONEY,.02,TIMBER)
		for j in [-1,1]:
			panel(saddlebag+Vector3(.076*s,.027,.087*j),Vector3(.026,.193,.038),WOOD,.012,TIMBER)
			panel(saddlebag+Vector3(.088*s,-.018,.087*j),Vector3(.021,.051,.056),SUN,.009,METAL)
	ball(saddle,Vector3(.255,.103,.288),WOOD,TIMBER)
	panel(Vector3(0,.738,-.574),Vector3(.361,.262,.256),WOOD,.077,TIMBER)
	panel(Vector3(0,.828,-.574),Vector3(.387,.127,.267),HONEY,.048,TIMBER)
	daisy(Vector3(.267,.789,-.574),X,.059)
	rod(Vector3(0,.612,-.574),Vector3(0,.672,-.201),.026,GOLD)
	for i in 7:pin(Vector3(0,.728+.039*i,.641),UP,.162+i*.009,.046,HONEY if i%2 else WOOD,TIMBER,16)
	for i in 16:
		var rot:=Basis(UP,TAU*i/16.)
		rod(Vector3(0,.714,.641)+rot*Z*.16,Vector3(0,.974,.641)+rot*Z*.202,.009,HONEY,TIMBER)
	daisy(Vector3(.193,.863,.672),X,.072)
	ball(Vector3(.154,1.235,.356),Vector3(.088,.09,.092),SUN,METAL)
	bouquet(Vector3(0,.993,.65),.221)
	lamp(Vector3(0,.728,.802),.086)

static func road(kind:int,paint:int,complete:bool,loaded:=true)->Mesh:
	var c:Color=PALETTE[[0,4,5,1,2][clampi(paint,0,4)]]
	if kind==0:return part(13,1,complete,c,loaded)
	return part(12,9,complete,c)

func equipment(slot:int,complete:bool,tint:Color)->void:
	match slot:
		0,9:
			var c:Color=TEAL if tint.a==0 else tint
			tractor(c)
			if complete:
				for s in [-1,1]:
					stamp(part(12,8),Vector3(.614*s,.414,-.23),Basis.IDENTITY,.827)
					stamp(part(12,8),Vector3(.49*s,.277,.845),Basis.IDENTITY,.553)
				if slot==0:
					var tow:=Vector3(0,0,-2.083)
					stamp(part(12,6),tow)
					bouquet(tow+UP*.81,.604)
					for s in [-1,1]:stamp(part(12,8),tow+Vector3(s*.661,.264,.017),Basis.IDENTITY,.527)
			if slot==9:
				panel(Vector3(0,.827,-1.05),Vector3(1.47,.138,.642),HONEY,.043,TIMBER)
				for s in [-1,1]:
					rod(Vector3(.394*s,.395,-.503),Vector3(.394*s,.828,-1.206),.058,TEAL)
					panel(Vector3(.712*s,.932,-1.05),Vector3(.077,.151,.63),GOLD,.029,METAL)
		1:mower(complete)
		2,7:cart(slot==2)
		3:sprinkler(complete)
		4,5:belt(slot==5,complete)
		6:trailer()
		8:wheel(.477,.362,true)

func tractor(c:Color)->void:
	panel(Vector3(0,.409,.184),Vector3(.791,.246,1.748),c.darkened(.32),.072)
	panel(Vector3(0,.781,.756),Vector3(.821,.721,.925),c,.173)
	panel(Vector3(0,.837,.756),Vector3(.832,.041,.901),GOLD,.019,METAL)
	panel(Vector3(0,.693,1.189),Vector3(.571,.511,.107),IVORY,.053,METAL)
	panel(Vector3(0,.693,1.232),Vector3(.49,.456,.062),SHADE,.028)
	for i in 5:panel(Vector3(0,.545+.075*i,1.269),Vector3(.451,.039,.037),SUN,.017,METAL)
	daisy(Vector3(0,1.044,1.214),Vector3(0,.224,.974).normalized(),.119)
	panel(Vector3(0,.67,-.208),Vector3(.618,.153,.659),WOOD,.074,TIMBER)
	panel(Vector3(0,.866,-.474),Vector3(.591,.465,.156),WOOD,.077,TIMBER,Basis(X,-.147))
	for i in range(-2,3):panel(Vector3(.103*i,.862,-.418),Vector3(.099,.396,.095),HONEY,.047,TIMBER,Basis(X,-.147))
	for s in [-1,1]:
		fender(Vector3(.614*s,.414,-.23),.501,.346,c)
		fender(Vector3(.49*s,.277,.845),.32,.228,c)
		lamp(Vector3(s*.366,.865,1.213),.124)
		for k in 3:pin(Vector3(.419*s,.711,.516+.142*k),UP,.063,.193,GOLD)
	var pipe:=Vector3(.268,1.069,.791)
	rod(pipe,pipe+UP*.524,.042,GOLD)
	pin(pipe+UP*.222,UP,.076,.226,GOLD)
	pin(pipe+UP*.315,UP,.092,.032,SUN)
	rod(pipe+UP*.523,pipe+Vector3(0,.574,-.084),.044,GOLD)
	ball(pipe+UP*.523,Vector3.ONE*.094,GOLD,METAL)
	var handle:=Vector3(0,1.108,.091)
	rod(Vector3(0,.61,.364),handle,.034,GOLD)
	loop(handle,Vector3(0,.694,-.72).normalized(),.223,.022,SHADE,MATTE)
	for i in 3:rod(handle,handle+X.rotated(Vector3(0,.694,-.72).normalized(),TAU*i/3.)*.22,.013,SUN)
	ball(handle,Vector3.ONE*.107,GOLD,METAL)
	rod(Vector3(0,.392,-.667),Vector3(0,.392,-.984),.055,GOLD)
	ball(Vector3(0,.392,-.984),Vector3.ONE*.146,GOLD,METAL)

func trailer()->void:
	panel(Vector3(0,.4,0),Vector3(1.324,.184,1.46),WOOD,.047,TIMBER)
	for side in [-1,1]:
		for i in 2:
			var y:=.55+.149*i
			panel(Vector3(.618*side,y,0),Vector3(.094,.14,1.405),HONEY if i else WOOD,.021,TIMBER)
			panel(Vector3(0,y,.695*side),Vector3(1.275,.14,.088),HONEY if i else WOOD,.021,TIMBER)
		for z in [-.664,.664]:
			panel(Vector3(.655*side,.623,z),Vector3(.079,.437,.102),TEAL,.022)
			ball(Vector3(.708*side,.67,z),Vector3.ONE*.067,SUN,METAL)
		rod(Vector3(.497*side,.355,.552),Vector3(0,.397,1.122),.05,GOLD)
		fender(Vector3(.661*side,.264,.017),.33,.266,TEAL)
		daisy(Vector3(.684*side,.697,.023),X*side,.135)

func mower(complete:bool)->void:
	if complete:
		for i in 8:panel(Vector3(0,.229+.046*i,-.37),Vector3(.765,.06,.815),HONEY if i%2 else WOOD,.026,TIMBER)
		panel(Vector3(0,.559,-.37),Vector3(.73,.043,.762),Color("798538"),.019,MATTE)
		pin(Vector3(0,.24,.373),X,.19,.81,TYRE,MATTE)
		for i in 6:
			var a:=TAU*i/6.
			for j in 8:
				var p:=Vector3(-.4,.24,.373)
				rod(p+X*j*.1+UP.rotated(X,a+j*.19)*.193,p+X*(j+1)*.1+UP.rotated(X,a+(j+1)*.19)*.193,.019,IVORY)
		pin(Vector3(0,.121,.618),X,.079,.931,SUN)
		for s in [-1,1]:
			panel(Vector3(.443*s,.284,.329),Vector3(.132,.452,.604),RUBY,.064)
			daisy(Vector3(.521*s,.36,.357),X*s,.088)
			stamp(part(12,8),Vector3(.531*s,.137,.52),Basis.IDENTITY,.269)
			var corner:=Vector3(.353*s,1.246,-.607)
			rod(Vector3(.389*s,.317,.196),corner,.029,GOLD)
			rod(corner,corner+Z*.113,.032,SUN)
		pin(Vector3(0,1.246,-.607),X,.052,.756,WOOD,TIMBER)
		panel(Vector3(0,.924,-.326),Vector3(.713,.218,.048),TEAL,.023,0,Basis(X,-.71))
		daisy(Vector3(0,.939,-.304),Vector3(0,.652,.758).normalized(),.084)
	else:
		panel(Vector3(0,.284,.846),Vector3(1.587,.236,.862),TEAL,.108)
		panel(Vector3(0,.395,.855),Vector3(1.496,.148,.754),RUBY,.072)
		pin(Vector3(0,.273,1.267),X,.139,1.476,SHADE,MATTE)
		pin(Vector3(0,.142,1.391),X,.083,1.486,GOLD)
		for s in [-1,1]:
			panel(Vector3(.689*s,.442,.845),Vector3(.164,.197,.788),RUBY,.081)
			daisy(Vector3(.682*s,.487,1.254),Z,.094)
			rod(Vector3(.42*s,.442,.61),Vector3(.292*s,.714,.276),.036,GOLD)
			pin(Vector3(.292*s,.714,.276),X,.053,.172,SHADE)
		panel(Vector3(0,.574,.731),Vector3(.526,.341,.461),GOLD,.073,METAL)
		for i in 4:panel(Vector3((i-1.5)*.11,.745,.731),Vector3(.043,.027,.29),SHADE,.009)

func cart(loaded:bool)->void:
	var mid:=Vector3(0,.424,0)
	panel(mid,Vector3(.896,.11,1.027),WOOD,.044,TIMBER)
	for s in [-1,1]:
		for i in 2:
			var y:=.526+.126*i
			panel(Vector3(.419*s,y,0),Vector3(.07,.118,.954),HONEY if i else WOOD,.019,TIMBER)
			panel(Vector3(0,y,.477*s),Vector3(.845,.118,.075),HONEY if i else WOOD,.019,TIMBER)
		for z in [-.439,.439]:
			panel(Vector3(.42*s,.574,z),Vector3(.083,.328,.085),TEAL,.021)
			ball(Vector3(.465*s,.643,z),Vector3.ONE*.045,GOLD,METAL)
		for z in [-.297,.297]:stamp(part(12,8),Vector3(.47*s,.212,z),Basis.IDENTITY,.424)
		daisy(Vector3(s*.458,.593,0),X*s,.101)
		rod(Vector3(.356*s,.396,.267),Vector3(0,.27,.711),.039,GOLD)
	rod(Vector3(0,.27,.711),Vector3(0,1.069,.912),.052,GOLD)
	for s in [-1,1]:rod(Vector3(0,1.029,.904),Vector3(.157*s,1.157,.937),.029,SUN)
	pin(Vector3(0,1.157,.937),X,.041,.369,WOOD,TIMBER)
	if loaded:bouquet(Vector3(0,.764,0),.454)

func sprinkler(complete:bool)->void:
	pin(UP*.091,UP,.337,.155,GOLD,METAL,24)
	lathe(Vector3.ZERO,UP,PackedVector2Array([Vector2(.137,.307),Vector2(.251,.278),Vector2(.347,.192),Vector2(.38,.099)]),TEAL,0,24)
	pin(UP*.447,UP,.085,.202,GOLD)
	for i in 3:
		rod(UP*.556,UP*.556+Vector3(.226,.046,0).rotated(UP,i*TAU/3.),.043,GOLD)
	daisy(Z*.286+UP*.246,Vector3(0,.46,.888).normalized(),.092)
	for i in 3:loop(Vector3(.537,.046+i*.07,-.24),UP,.216,.038,TEAL,0)
	rod(Vector3(.206,.124,0),Vector3(.57,.059,-.036),.039,TEAL)
	pin(Vector3(.716,.21,-.034),Z,.052,.186,GOLD)
	if complete:
		for i in 5:
			for j in 11:
				var t:=j*.091
				var p:=Vector3(.208+.604*t,.604+.706*t-1.278*t*t,0).rotated(UP,TAU*i/5.)
				ball(p,Vector3(.092,.04,.04),Color("86d9ec"),LIGHT,Basis(UP,TAU*i/5.)*Basis(Z,atan2(.706-2.556*t,.604)),6)

func belt(wrap:bool,complete:bool)->void:
	var y:=.41 if wrap else .584
	for side in [-1,1]:
		for z in [-.244,.253]:
			panel(Vector3(.734*side,y*.46,z),Vector3(.148,y*.926,.151),WOOD,.022,TIMBER)
			panel(Vector3(.734*side,.057,z),Vector3(.188,.112,.192),IVORY,.025)
		panel(Vector3(0,y-.089,.247*side),Vector3(1.919,.177,.094),TEAL,.044)
		rod(Vector3(-.919,y,.247*side),Vector3(.919,y,.247*side),.019,SUN)
		for i in 8:pin(Vector3((i-3.5)*.234,y-.093,.303*side),Z,.026,.032,GOLD,METAL,8)
	for i in 15:pin(Vector3((i-7)*.127,y-.061,0),Z,.06,.482,IVORY,0,8)
	if wrap:
		panel(Vector3(.122,.681,-.264),Vector3(.872,.761,.227),TEAL,.111)
		panel(Vector3(.122,1.022,-.078),Vector3(.854,.19,.587),TEAL,.088)
		pin(Vector3(.122,.851,-.016),X,.102,.573,RUBY,0)
		for i in [-1,1]:
			pin(Vector3(.122+i*.244,.851,-.016),X,.143,.044,SUN)
			panel(Vector3(.122+.365*i,.705,.092),Vector3(.104,.68,.119),GOLD,.042,METAL)
		daisy(Vector3(.122,1.019,.228),Z,.101)
	else:
		for i in 12:
			var a:=i/11.*PI
			pin(Vector3(.649+.295*sin(a),y-.061,-.297+.297*cos(a)),Vector3(sin(a),0,cos(a)),.044,.435,IVORY)
		for i in 11:pin(Vector3(.652-i*.137,y-.061,-.594),Z,.066,.427,IVORY)
		for s in [-1,1]:panel(Vector3(0,y-.089,-.594+.221*s),Vector3(1.407,.173,.082),TEAL,.028)
	if complete:
		var center:=Vector3(.487,.429,.332) if wrap else Vector3(-.639,.362,.312)
		loop(center,Z,.173,.032,GOLD)
		for i in 6:rod(center,center+UP.rotated(Z,i*TAU/6.)*.163,.021,SUN)
		pin(center,Z,.047,.154,GOLD)
		if wrap:
			panel(Vector3(-.424,y+.135,0),Vector3(.347,.278,.344),HONEY,.033,TIMBER)
			panel(Vector3(-.424,y+.135,0),Vector3(.062,.29,.357),RUBY,.018)
			daisy(Vector3(-.424,y+.295,0),UP,.093,Color("ed607e"))
		else:
			crate(Vector3(-.212,y,-.594),Vector3(.423,.159,.319))
			for i in 3:
				pin(Vector3(i*.309-.47,y+.123,0),UP,.103,.242,RUBY,0)
				pin(Vector3(i*.309-.47,y+.251,0),UP,.115,.049,IVORY)

func boat(slot:int)->void:
	var speed:=slot==1
	var barge:=slot==8
	var length:=3.678 if speed else (5.52 if barge else 7.212)
	var girth:=.788 if speed else 1.104
	var deck:=.682 if speed else (.853 if barge else 1.368)
	# Continuous splayed hull sections. Waterline slices through the keel.
	var sections:=PackedVector3Array([Vector3(-.285,.676,.936),Vector3(-.067,.894,.966),Vector3(.126,.898,.974),Vector3(.161,.903,.978),Vector3(.816,1.,1.),Vector3(.844,1.016,1.),Vector3(.887,1.016,1.),Vector3(.937,.981,.991),Vector3(.98,.966,.98),Vector3(1.,.952,.97),Vector3(1.,0.,0.)])
	var bands:=[RUBY,RUBY,RUBY,IVORY,TEAL,TEAL,GOLD,IVORY,RUBY,WOOD,HONEY]
	for i in 41:
		var a:=i/40.*TAU
		var u:=sin(a)
		var w:=cos(a)
		var x:=signf(u)*pow(absf(u),.607)*girth*(1.-maxf(w,0.)*.17)
		var z:=signf(w)*pow(absf(w),.672)*length*.5
		for j in sections.size():
			var q:=sections[j]
			var normal:=Vector3(u,.04,w*.33).normalized() if j<9 else UP
			point(Vector3(x*q.y,(q.x+.089*maxf(0.,w)*maxf(0.,w))*deck,z*q.z),normal,bands[j],TIMBER if j>=9 else 0)
			if i and j:
				var k:=v.size()-1
				face(k-1,k-sections.size()-1,k-sections.size(),k)
	if speed:
		for i in 7:panel(Vector3((i-3)*.131,deck+.057,.924),Vector3(.121,.065,.802),HONEY,.014,TIMBER)
		panel(Vector3(0,deck+.208,-.539),Vector3(1.116,.405,.586),IVORY,.106)
		panel(Vector3(0,deck+.367,-.763),Vector3(1.194,.523,.188),HONEY,.088)
		panel(Vector3(0,deck+.307,.538),Vector3(1.216,.561,.061),GLASS,.029,WINDOW,Basis(X,-.438))
		for s in [-1,1]:
			rod(Vector3(s*.611,deck+.031,.676),Vector3(s*.611,deck+.579,.422),.037,IVORY)
			rod(Vector3(s*.693,deck+.01,-.314),Vector3(s*.611,deck+.579,.422),.033,IVORY)
		rod(Vector3(-.611,deck+.579,.422),Vector3(.611,deck+.579,.422),.042,SUN)
		loop(Vector3(.324,deck+.369,.174),Vector3(0,.573,-.82).normalized(),.171,.028,GOLD)
		panel(Vector3(0,deck+.306,-1.647),Vector3(.573,.838,.446),TEAL,.147)
		panel(Vector3(0,deck+.412,-1.647),Vector3(.589,.075,.458),IVORY,.037)
		rod(Vector3(.498,deck,-1.027),Vector3(.377,deck+1.238,-1.716),.022,GOLD)
	else:
		var pos:=Vector3(0,deck,-1.684 if barge else 1.693)
		for j in (1 if barge else 2):
			var at:=pos+UP*(.34+.622*j)
			panel(at,Vector3(1.412,.656,1.422),WOOD if barge else IVORY,.066)
			for s in [-1,1]:
				for i in range(-1,2):
					panel(at+Vector3(.714*s,.06,.372*i),Vector3(.043,.267,.249),GLASS,.021,WINDOW)
					panel(at+Vector3(.363*i,.06,.71*s),Vector3(.25,.263,.043),GLASS,.02,WINDOW)
			panel(at+UP*.321,Vector3(1.556,.096,1.537),RUBY if barge else SUN,.046)
		pin(Vector3(0,deck+.803,-1.902 if barge else -2.626),UP,.207 if barge else .352,1.641,TEAL if barge else RUBY,0)
		pin(Vector3(0,deck+1.623,-1.902 if barge else -2.626),UP,.256 if barge else .414,.173,SHADE)
		if barge:
			for i in range(-1,2):
				for j in 3:panel(Vector3(.502*i,deck+.28,-.352+j*.622),Vector3(.477,.552,.581),HONEY,.043,TIMBER)
				pin(Vector3(.518*i,deck+.329,1.613),UP,.244,.626,WOOD,TIMBER)
				for h in [.165,.525]:pin(Vector3(.518*i,deck+h,1.613),UP,.258,.066,SUN)
			bouquet(Vector3(.247,deck+.58,.671),.489)
		else:
			for s in [-1,1]:
				for j in 2:
					var at:=Vector3(.397*s,deck+.436,-.139-j*1.393)
					panel(at,Vector3(.756,.86,1.319),RUBY if j else TEAL,.046)
					for i in 8:panel(at+Vector3(.385*s,0,(i-3.5)*.157),Vector3(.067,.761,.041),GOLD if j else Color("378794"),.013)
			rod(pos+UP*1.242,pos+UP*2.173,.043,SUN)
			for j in 2:pin(pos+UP*(1.676+j*.234),X,.025,.864-j*.284,GOLD)
			ball(pos+UP*2.181,Vector3.ONE*.142,RUBY,LIGHT)
	for side in [-1,1]:
		for i in range(-1,2):
			var at:=Vector3(girth*.952*side,deck*.659,i*length*.173)
			if not speed and i==0:daisy(at+X*(.06*side),X*side,.193)
			else:ball(at,Vector3(.19,.587,.211),IVORY)
			rod(at,at+UP*deck*.461,.025,GOLD)
		var last:=Vector3.ZERO
		for i in 14:
			var a:=i/13.*PI
			var x:float=side*girth*.954*pow(sin(a) if i<13 else 0.,.607)*(1.-maxf(cos(a),0.)*.17)
			var z:=signf(cos(a))*pow(absf(cos(a)),.672)*length*.481
			var q:=Vector3(x,deck*(1.016+.089*pow(maxf(0.,cos(a)),2.)),z)
			if not speed:
				rod(q,q+UP*.228,.013,IVORY)
				q+=UP*.228
			if i:rod(last,q,.022,GOLD)
			last=q

func engine()->void:
	panel(Vector3(0,.497,1.39),Vector3(1.456,.19,4.17),RUBY,.087)
	pin(Vector3(0,1.204,1.895),Z,.623,2.833,TEAL,0,24)
	for z in [.708,1.662,2.736,3.271]:pin(Vector3(0,1.204,z),Z,.644,.079,SUN,METAL,24)
	pin(Vector3(0,1.204,3.326),Z,.561,.132,SHADE,MATTE,24)
	daisy(Vector3(0,1.204,3.413),Z,.322)
	for i in 12:ball(Vector3(0,1.204,3.417)+UP.rotated(Z,i*TAU/12.)*.465,Vector3.ONE*.074,SUN,METAL,Basis.IDENTITY,6)
	pin(Vector3(0,2.023,2.742),UP,.213,.694,TYRE,MATTE)
	for h in [1.829,2.334]:pin(Vector3(0,h,2.742),UP,.278,.102,SUN)
	ball(Vector3(0,1.851,1.831),Vector3(.421,.609,.421),GOLD,METAL)
	lamp(Vector3(0,1.936,3.175),.207)
	panel(Vector3(0,1.298,.122),Vector3(1.272,1.534,1.334),TEAL,.104)
	for side in [-1,1]:
		for k in [-1,1]:
			panel(Vector3(.646*side,1.536,.113+.272*k),Vector3(.092,.522,.428),SUN,.042)
			panel(Vector3(.688*side,1.536,.113+.272*k),Vector3(.039,.442,.361),GLASS,.018,WINDOW)
		for z in [.337,1.692,2.804,-1.629,-2.974]:
			var r:=.493 if z>0. and z<2. else .338
			var p:=Vector3(.672*side,r,z)
			loop(p,X,r*.868,r*.132,IVORY,METAL)
			for k in 8:rod(p,p+UP.rotated(X,TAU*k/8.)*r*.801,.039,RUBY,0)
			pin(p,X,r*.342,.187,GOLD)
		rod(Vector3(.779*side,.394,.337),Vector3(.779*side,.394,1.692),.05,SUN)
		rod(Vector3(.676*side,1.039,.592),Vector3(.676*side,1.039,3.231),.038,SUN)
	panel(Vector3(0,2.091,.122),Vector3(1.522,.241,1.632),TEAL,.117)
	panel(Vector3(0,2.002,.122),Vector3(1.534,.076,1.644),GOLD,.037,METAL)
	for i in range(-4,5):rod(Vector3(i*.131,.526,3.351),Vector3(i*.183,.094,3.708),.046,RUBY,0)
	rod(Vector3(0,.499,-.641),Vector3(0,.499,-1.752),.092,SHADE)
	panel(Vector3(0,.657,-2.291),Vector3(1.326,.433,2.348),RUBY,.075)
	crate(Vector3(0,.852,-2.284),Vector3(1.213,.429,2.143))

func airplane()->void:
	ball(Vector3(0,1.073,.089),Vector3(1.273,1.371,5.63),IVORY,0,Basis.IDENTITY,24)
	for side in [-1,1]:
		var s:float=side
		ball(Vector3(1.532*s,1.073,.264),Vector3(3.973,.218,1.457),IVORY,0,Basis(UP,s*.093),16)
		ball(Vector3(3.332*s,1.069,.127),Vector3(.47,.212,.79),RUBY)
		ball(Vector3(.811*s,1.232,-2.267),Vector3(2.025,.148,.959),IVORY)
		for i in 6:
			var z:=1.812-i*.507
			var x:=sqrt(1.-pow((z-.089)/2.815,2.))*.584
			ball(Vector3(x*s,1.311,z),Vector3(.088,.248,.291),GLASS,WINDOW)
		ball(Vector3(.185*s,1.451,2.198),Vector3(.401,.176,.481),GLASS,WINDOW,Basis(X,.327))
		var p:=Vector3(1.354*s,.978,.721)
		pin(p,Z,.366,1.351,RUBY,0,16)
		pin(p+Z*.676,Z,.369,.109,GOLD)
		var hub:=p+Z*.826
		for k in 4:
			var a:=TAU*k/4.+.617
			var axis:=UP.rotated(Z,a)
			ball(hub+axis*.447,Vector3(.158,.778,.078),TYRE,MATTE,Basis(Z,a))
			ball(hub+axis*.772,Vector3(.136,.161,.079),SUN,METAL,Basis(Z,a))
		ball(hub,Vector3(.385,.385,.48),SUN,METAL)
		rod(p,p-UP*.704,.056,GOLD)
		stamp(rim(false),p-UP*.732,Basis.IDENTITY,.65)
		ball(Vector3(.463*s,.913,.28),Vector3(.366,.185,4.364),RUBY)
	ball(Vector3(0,1.798,-2.127),Vector3(.254,1.793,.888),RUBY,0,Basis(X,-.493),16)
	daisy(Vector3(.134,2.038,-2.196),X,.213)
	ball(Vector3(0,1.057,2.781),Vector3(.46,.456,.434),TYRE)
	rod(Vector3(0,.664,2.021),Vector3(0,.208,2.144),.064,GOLD)
	stamp(rim(false),Vector3(0,.211,2.144),Basis.IDENTITY,.558)
