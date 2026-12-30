extends "res://scripts/procedural_meshes.gd"
## Shared map units for all three regions. The first stall, flower beds, loading
## dock, treasury and workstations retain their original world coordinates.
const BOUNDS:=Rect2(-12.69,-15.69,49.09,38.40)
const STALLS:=[-9.,-3.65,1.7,8.35,13.7,19.05,25.7,31.05]
const OLD_STALLS:=[-9.,-4.65,-.30,4.35,8.70,13.05,17.4,22.64]
const EAST:=[2.925,12.6,17.75,29.65,35.65]
const PASSAGES:=[5.025,22.375]
const GATES:=[0.,22.375]
const STAFF_Z:=2.7
const HIGHWAY_Z:=-13.65
const TOWN_SQUARE:=Rect2(27.,-11.4,8.6,12.4)
const RAIL_Z:=21.4
const ENTRY_Z:=24.55
const WARM:=Color("#dbab80")
const COOL:=Color("#8fbabb")
const STONE:=Color("#dec496")
const CANVAS:=Color("#ffefd0")
const WALNUT:=Color("#956a4e")
const MOSS:=Color("#558d66")

static func stand(k:int)->Vector3:
	return Vector3(STALLS[k],0,6.272 if k<3 else (6.99 if k<7 else 7.57))

static func arrival(k:int)->float:return 17.98 if k<2 else 18.20
static func departure(k:int)->float:return 16.25 if k<2 else 20.25
static func gate(k:int)->float:return GATES[1] if k>=5 else GATES[0]
static func entry(k:int)->Vector3:return Vector3(gate(k)-.72,0,ENTRY_Z)
static func exit_x(k:int)->float:return stand(k).x+2.42
static func exit_z(k:int)->float:return stand(k).z+9.13
const EXIT_STEPS:=6
static func outgoing(k:int,stage:int,now:Vector3)->Vector3:
	# Return just the step in use. A full crowd can produce 144 exits at once.
	match stage:
		0:return Vector3(now.x,0,stand(k).z+.98)
		1:return Vector3(exit_x(k),0,stand(k).z+.98)
		2:return Vector3(exit_x(k),0,exit_z(k))
		3:return Vector3(exit_x(k),0,departure(k))
		4:return Vector3(gate(k)+.72,0,departure(k))
	return Vector3(gate(k)+.72,0,ENTRY_Z)

# Market strips, technical road, entrances and both cross aisles stay passable
# even if the player installs decorations before unlocking a particular shop.
static func reserved(p:Vector2)->bool:
	if p.y< -10.65 or p.x< -10.65 or p.y>=15.10:return true
	if p.y>=1.02 and p.y<=4.64:return true
	if TOWN_SQUARE.grow(.62).has_point(p):return true
	if p.y>=4.64:
		for x in PASSAGES:
			if absf(p.x-x)<1.02:return true
		for k in STALLS.size():
			var off:float=p.x-STALLS[k]
			if off> -2.57 and off<3.12:return true
	return false

# The station side and crop positions did not scale with the new plot. Move
# occupants of each old stall/queue by its own offset, preserving lane spacing.
static func migrate(at:Vector3)->Vector3:
	if at.z<3.98:return at
	var owner:=0
	var distance:=INF
	for i in OLD_STALLS.size():
		var dx:float=absf(at.x-OLD_STALLS[i])
		if dx<distance:
			distance=dx
			owner=i
	if distance>2.32 or at.z<stand(owner).z-2.08:return at
	return at+Vector3.RIGHT*(STALLS[owner]-OLD_STALLS[owner])

static func move_customer(c)->void:
	var k:int=c.shop_id
	var at:Vector3=c.position
	if c.leaving:
		if c.exit_step==4:
			c.exit_step=5
			at=Vector3(gate(k)+.72,0,departure(k))
		elif c.exit_step==3:
			c.exit_step=4
			at=Vector3(exit_x(k),0,departure(k))
		else:at.x+=STALLS[k]-OLD_STALLS[k]
	elif c.entry_step<2:
		at=entry(k)
		if c.entry_step==1:at.z=arrival(k)
	else:at.x+=STALLS[k]-OLD_STALLS[k]
	c.position=at

static func relocate_items(state:Dictionary,profile:Dictionary)->void:
	if not state.has("decorations"):return
	# A formerly free patch may now be earmarked for a road or a queue.
	# Restore it to inventory rather than deleting it or charging twice.
	var keep:Array=[]
	for item in state.decorations:
		var at:Vector3=item.at
		if reserved(Vector2(at.x,at.z)):
			if not profile.has("garden_v1"):profile["garden_v1"]={}
			if not profile.garden_v1.has("rewards"):profile.garden_v1["rewards"]=[]
			profile.garden_v1.rewards.append(item.id)
		else:keep.append(item)
	state.decorations=keep

func stripe(a:Vector2,b:Vector2,width:float,tone:Color,h:float)->void:
	var long:=absf(a.x-b.x)>absf(a.y-b.y)
	var mid:=a.lerp(b,.5)
	var size:=a.distance_to(b)
	slab(Vector3(mid.x,h,mid.y),size if long else width,width if long else size,.034,minf(.115,minf(width,size)*.21),tone,tone.darkened(.16))

func chevron(at:Vector3,angle:float,tint:=CANVAS)->void:
	for side in [-1,1]:
		var arm:=Vector3(0,0,.104*side).rotated(Vector3.UP,angle)
		shape("box",at+arm,Vector3(.32,.021,.075),tint,Vector3(0,angle+side*.84,0))

func promenade(a:float,b:float,z:float,tone:Color,direction:int)->void:
	if b-a<1.:return
	stripe(Vector2(a,z),Vector2(b,z),1.35,tone,.020)
	for side in [-1.,1.]:stripe(Vector2(a,z+.62*side),Vector2(b,z+.62*side),.068,CANVAS,.035)
	for i in floori((b-a)/2.6):
		var x:=a+1.4+i*2.6
		chevron(Vector3(x,.049,z),PI if direction<0 else 0.)

func shrub(x:float,z:float,region:int)->void:
	var crown:Color=[Color("#4c935e"),Color("#43a881"),Color("#73a8af")][region]
	var fruit:Color=[Color("#f68c74"),Color("#ffce54"),Color("#c54260")][region]
	var foot:=Vector3(x,.06,z)
	shape("post",foot+Vector3.UP*.3,Vector3(.21,.7,.21),WALNUT)
	for i in 3:
		var a:=i*TAU/3.+z
		var bud:=foot+Vector3(.32*cos(a),.77+.18*i,.32*sin(a))
		shape("petal",bud,Vector3(1.09,1.15,1.09),crown.lightened(i*.085))
		if region==2:shape("petal",bud+Vector3.UP*.33,Vector3(.97,.64,.97),Color("#eff7fc"))
		for j in 3:shape("petal",bud+Vector3(.35*cos(a+j),.18+.1*sin(j),.35*sin(a+j)),Vector3.ONE*.15,fruit)

func plaza()->void:
	var p:=TOWN_SQUARE
	var c:=p.get_center()
	slab(Vector3(c.x,.007,c.y),p.size.x,p.size.y,.04,.62,Color("#bc9a75"),MOSS)
	slab(Vector3(c.x,.015,c.y),p.size.x-.30,p.size.y-.30,.024,.52,Color("#fae2b9"),WALNUT)
	for i in 9:
		for j in 13:
			var pale:=Color("#e5c7a2").lightened(.028*((i*7+j)%4))
			var edge:=i==0 or i==8 or j==0 or j==12
			slab(Vector3(c.x+(i-4)*.85,.024,c.y+(j-6)*.865),.837,.852,.008,.053,Color("#e0ad77") if edge else pale,WARM)
	stripe(Vector2(31.3,.83),Vector2(31.3,1.71),1.68,STONE,.031)

func grounds(sector:int,region:int)->ArrayMesh:
	# Two strips are always distinct, including the western branch which
	# deliberately passes north of the railway station.
	var east:float=EAST[sector]-.31
	var rear:=minf(east,24.6)
	var sand:Color=[Color("#ddbd91"),Color("#f6d29f"),Color("#c7dbdc")][region]
	stripe(Vector2(-11.86,HIGHWAY_Z),Vector2(rear,HIGHWAY_Z),2.18,sand,.018)
	stripe(Vector2(-11.59,HIGHWAY_Z),Vector2(-11.59,-4.75),1.63,sand,.019)
	for i in floori((rear+10.)/1.49):
		var x:float=-10.+i*1.49
		for side in [-1.,1.]:
			shape("box",Vector3(x,.028,HIGHWAY_Z+.50*side),Vector3(1.48,.012,.16),sand.darkened(.108))
		if i%3==0:chevron(Vector3(x,.045,HIGHWAY_Z),0.,WALNUT)
	# Queue departures turn right; after the side aisle each booth has its
	# own waiting bay. Cross aisles remain clear even at 3 x 6 customers.
	for k in 8:
		if stand(k).x+2.7>=east:continue
		var z:=stand(k).z
		var sx:=exit_x(k)
		stripe(Vector2(sx,z+1.2),Vector2(sx,departure(k)),.76,sand,.012)
		for j in 3:chevron(Vector3(sx,.049,z+4.+2.75*j),-PI*.5,WALNUT)
	for x in PASSAGES:
		if x+1.>east:continue
		stripe(Vector2(x,5.25),Vector2(x,16.71),1.02,Color("#efe5c2"),.061)
		for j in 5:chevron(Vector3(x,.082,6.69+2.20*j),PI*.5,MOSS)
	promenade(-11.,.12,arrival(0),COOL,-1)
	promenade(-7.3,.72,departure(0),WARM,1)
	for g in GATES:
		if g+.72>=east:continue
		stripe(Vector2(g-.72,arrival(2)),Vector2(g-.72,23.89),1.23,COOL,.013)
		stripe(Vector2(g+.72,departure(2)),Vector2(g+.72,23.89),1.23,WARM,.013)
		chevron(Vector3(g-.72,.05,21.98),PI*.5)
		chevron(Vector3(g+.72,.05,21.98),-PI*.5)
	# The western exit has its own continuation to the common gate.
	stripe(Vector2(.72,departure(0)),Vector2(.72,departure(2)),1.28,WARM,.009)
	promenade(-.72,minf(22.375,east),arrival(2),COOL,1)
	promenade(.72,minf(22.375,east),departure(2),WARM,-1)
	if sector>=3:
		promenade(22.375,east,arrival(2),COOL,1)
		promenade(22.375,east,departure(2),WARM,-1)
	# Arriving/exiting pedestrians keep to different strips behind the queue.
	for x in [GATES[0],GATES[1]]:
		if x+.72>=east:continue
		for j in 5:
			shape("box",Vector3(x+.72,.045,arrival(2)-.51+.25*j),Vector3(.92,.018,.099),CANVAS)
	for i in 9:
		var x:=2.46+i*4.12
		if x<east-.98 and absf(x-GATES[1])>2.3:shrub(x,21.88,region)
	if sector==4:
		plaza()
		for i in 5:shrub(26.98+1.97*i,-13.75+.32*sin(i),region)
	# Short railway siding beside the souvenir platform.
	slab(Vector3(-7.,.015,20.31),9.95,4.0,.045,.36,sand,WALNUT)
	for i in 25:
		shape("box",Vector3(-11.84+.4*i,.032,RAIL_Z),Vector3(.17,.067,1.13),WALNUT)
	for side in [-1,1]:
		shape("box",Vector3(-7.,.085,RAIL_Z+side*.357),Vector3(10.,.082,.074),Color("#586062"))
	return finish()
