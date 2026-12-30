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

const Gate=preload("res://scripts/orchard_gate.gd")
const Mason=preload("res://scripts/path_mason.gd")
const STONE_SHADER=preload("res://shaders/garden_stone.gdshader")
const GATE_Z:=Gate.GATE_Z
const GATE_OFFSET:=.88
const SILL:=.58

static func gate_at(sector:int)->Vector3:
	return Vector3(EAST[sector]-GATE_OFFSET,0,GATE_Z)

# Low flower mosaic, inlaid in the two entrance courts. No traffic paint.
func rosette(at:Vector2,r:float,region:int)->void:
	var brass:=Color("#dfac54")
	var leaf:Color=[Color("#529788"),Color("#519aa6"),Color("#6186a6")][region]
	var cream:=Color("#f8e4ba")
	for i in 32:
		var a:=TAU*i/32.
		var b:=TAU*(i+1)/32.
		var u:=Vector2.from_angle(a)*r
		var v:=Vector2.from_angle(b)*r
		var centre:=Vector3(at.x,.041,at.y)
		var d:=Vector3(u.x,0,u.y)
		var e:=Vector3(v.x,0,v.y)
		triangle(centre,centre+d*.85,centre+e*.85,leaf)
		for edge in [[.85,.89,cream],[.89,1.,brass if i%2 else WARM]]:
			triangle(centre+d*edge[0],centre+d*edge[1],centre+e*edge[1],edge[2])
			triangle(centre+d*edge[0],centre+e*edge[1],centre+e*edge[0],edge[2])
	for i in 8:
		var angle:=i*PI*.25
		var centre:=Vector3(at.x,.052,at.y)
		var axis:=Vector3(cos(angle),0,sin(angle))*r
		var wing:=Vector3(-axis.z,0,axis.x)*.132
		var p:=centre+axis*.45
		triangle(centre+axis*.15,p-wing,centre+axis*.75,cream)
		triangle(centre+axis*.15,centre+axis*.75,p+wing,cream.darkened(.07))
	shape("post",Vector3(at.x,.048,at.y),Vector3(r*.36,.022,r*.36),brass)

# Flower drifts between paths, aligned with the actual available grass.
func posy(x:float,z:float,region:int,size:float)->void:
	var tone:Color=[Color("#689649"),Color("#39925c"),Color("#548a8e")][region]
	var blossom:Color=[Color("#f58a74"),Color("#ffb63a"),Color("#df5065")][region]
	for j in 3:
		var p:=Vector3(x+.08*sin(4.*j+z)*size,.14*size,z+.27*(j-1)*size)
		shape("petal",p,Vector3(.51,.42,.55)*size,tone.lightened(.09*j))
		if region==2:shape("petal",p+Vector3.UP*.141*size,Vector3(.44,.22,.48)*size,CANVAS)
		if j==1:continue
		var bud:=p+Vector3(.075,.21,.041)*size
		for i in 5:
			var a:=i*TAU/5.
			shape("petal",bud+Vector3(.075*cos(a),0,.075*sin(a))*size,Vector3(.108,.077,.11)*size,blossom if j==0 else CANVAS)
		shape("petal",bud+Vector3.UP*.021*size,Vector3.ONE*.083*size,Color("#ffc354"))

func grounds(sector:int,region:int,widths:Array,base:MeshInstance3D)->ArrayMesh:
	var plan:=Mason.new()
	var east:float=EAST[sector]-.09
	# Service road. The inside and outside of the bend share the actual
	# turning centre of the van, (-10.09, -12.15).
	plan.add(-12.53,-14.59,minf(east,25.47),-12.71)
	plan.add(-12.53,-14.59,-10.65,-4.96)
	posy(-10.28,-12.16,region,.94)
	posy(-9.74,-12.18,region,.76)
	posy(-11.98,-14.32,region,.67)
	# The northern terrace and southern forecourt now end at the live plot.
	plan.add(-12.49,1.48,east,8.65)
	plan.add(-12.05,15.46,1.56,22.26)
	plan.add(-.77,17.04,east,21.14)
	for g in GATES:
		if g+1.54>=east:continue
		plan.add(g-1.56,17.33,g+1.56,23.91)
		rosette(Vector2(g,18.42),1.24,region)
	# A smooth T junction at each open shop replaces the overlapping
	# queue deck and exit lane. Merge the surfaces at maximum width.
	for k in 8:
		var x:float=STALLS[k]
		if x+2.7>=east or widths[k]==0:continue
		var half:float=.77+.575*(widths[k]-1)
		var out:=exit_x(k)
		var apron:=out+.59 if widths[k]==3 else x+half
		plan.add(x-half,7.99,apron,17.92)
		if widths[k]<3:
			plan.add(out-.59,7.99,out+.59,17.92)
			if widths[k]==1:
				posy(x+1.31,9.87,region,.91)
				posy(x+1.30,14.18,region,.79)
	for x in PASSAGES:
		if x+1.>east:continue
		# The service aisle and the adjacent exit are one walk here.
		var k:=2 if x<10. else 5
		plan.add(exit_x(k)-.59 if widths[k]!=0 else x-.73,7.99,x+.73,17.92)
	if sector<4:
		var wall:float=EAST[sector]
		var leg:float=exit_x([1,3,4,6][sector])
		var half:=.59
		plan.add(leg-half,7.99,leg+half,GATE_Z+1.08)
		plan.add(leg-half,GATE_Z-1.08,wall+SILL,GATE_Z+1.08)
		posy(wall-.69,GATE_Z-1.76,region,.99)
		posy(wall-.75,GATE_Z+1.76,region,.86)
		if sector==0:
			posy(.49,10.26,region,1.05)
			posy(.87,10.56,region,.74)
			posy(.75,14.78,region,.91)
	for i in 9:
		var x:=2.46+i*4.12
		if x<east-.98 and absf(x-GATES[1])>2.3:shrub(x,21.88,region)
	if sector==4:
		plan.add(27.,-11.4,35.6,1.98)
		rosette(Vector2(31.3,-4.97),1.48,region)
		for i in 5:shrub(26.98+1.97*i,-13.75+.32*sin(i),region)
	# The railway sleepers are set into the forecourt.
	for i in 25:
		shape("box",Vector3(-11.84+.4*i,.045,RAIL_Z),Vector3(.17,.067,1.13),WALNUT)
	for side in [-1,1]:
		shape("box",Vector3(-7.,.085,RAIL_Z+side*.357),Vector3(10.,.082,.074),Color("#586062"))
	base.mesh=plan.build(region)
	var material:=base.material_override as ShaderMaterial
	if not material:
		material=ShaderMaterial.new()
		material.shader=STONE_SHADER
		base.material_override=material
	material.set_shader_parameter("stone",[Color("#e2c29b"),Color("#eccb9b"),Color("#bed0d5")][region])
	material.set_shader_parameter("ochre",[Color("#d08e5b"),Color("#c88153"),Color("#749ba7")][region])
	# Keep edging and furniture together in one draw, independent of rain.
	var shift:=verts.size()
	verts.append_array(plan.border.verts)
	normals.append_array(plan.border.normals)
	colors.append_array(plan.border.colors)
	for index in plan.border.indices:indices.append(index+shift)
	return finish()
