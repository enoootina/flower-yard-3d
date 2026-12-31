extends Node3D
## Farmer and porter face local +Z. Both hold the rear of the same wooden
## chassis. The wheels are separate meshes, driven by ground distance.
const A=preload("res://scripts/machine_art.gd")
const OFFSET:=1.045
const RADIUS:=.212
const GRIP:=Vector3(.326,.655,.302)
var wheels:Array[MeshInstance3D]=[]
var body:MeshInstance3D
var resting:MeshInstance3D
static var frames:={}

func build(heavy:=false)->void:
	name="Handcart"
	if not frames.has(heavy):
		var a=A.new()
		var enamel:Color=a.MARINE if heavy else a.CHERRY
		a.soft(Vector3(0,.419,0),.88,.103,1.,.04,a.DARK)
		for s in [-1,1]:
			for row in 2:
				var y:=.525+.126*row
				a.soft(Vector3(.419*s,y,0),.068,.115,.996,.013,a.WOOD)
				a.soft(Vector3(0,y,.477*s),.816,.115,.046,.014,a.WOOD)
			a.soft(Vector3(.42*s,.725,0),.097,.064,1.034,.022,enamel)
			a.soft(Vector3(0,.725,.477*s),.875,.064,.08,.019,enamel)
			for z in [-.374,.374]:
				a.soft(Vector3(.458*s,.571,z),.052,.296,.092,.012,a.DARK)
				a.axle(.485*s,.635,z,.05,.024,a.PALE)
			var grip:=Vector3(s*GRIP.x,GRIP.y,GRIP.z-OFFSET)
			a.rod(Vector3(s*.341,.39,-.27),grip+Vector3.BACK*.105,.078,a.DARK)
			a.rod(grip+Vector3.BACK*.128,grip-Vector3.BACK*.126,.11,enamel)
			a.rod(grip-Vector3.BACK*.122,grip-Vector3.BACK*.151,.12,a.GOLD)
		for z in [-.297,.297]:
			a.axle(0,RADIUS,z,.088,1.044,a.IRON)
			for s in [-1,1]:
				a.soft(Vector3(.297*s,.302,z),.087,.176,.094,.014,a.IRON)
		frames[heavy]=a.finish()
	body=A.instance(self,frames[heavy])
	for z in [-.297,.297]:
		for s in [-1,1]:
			var wheel:=A.instance(self,A.model("wheel"),Vector3(s*.47,RADIUS,z))
			wheel.scale=Vector3.ONE*(2.*RADIUS)
			wheels.append(wheel)

# Raising the folded handle changes the outline when the cart is parked.
# The same visible cargo nodes remain on the bed after it is set down.
func park(idle:bool)->void:
	if idle and not resting:
		resting=preload("res://scripts/folio.gd").place(self,12,2,1.228,Vector3.ZERO,-.163)
		resting.material_override=A.equipment_paint(true)
	if resting:resting.visible=idle
	body.visible=not idle
	for wheel in wheels:wheel.visible=not idle

func roll(distance:float,turn:float)->void:
	for w in wheels:
		w.rotation.x=fmod(w.rotation.x+(distance-w.position.x*turn)/RADIUS,TAU)
