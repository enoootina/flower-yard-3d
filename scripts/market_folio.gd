extends RefCounted
## Locations in the illustrated catalogue. Each shop owns an independent
## front counter so only actual, purchasable items fly into a customer's hand.
const Folio=preload("res://scripts/folio.gd")
const Joinery=preload("res://scripts/heirloom.gd")
const RACKS:=[10,15,17]
const WORKS:=["mill","jam","hive","kettle","perfume","coffee"]
const SIZES:=[1.92,1.66,1.56,1.85,1.87,1.43]
static var fixtures:={}

static func facade(region:int,k:int,level:int)->Mesh:
	return Folio.model(RACKS[region],k,2.52 if level==1 else 2.67)

static func checkout(region:int,k:int,lanes:int)->Mesh:
	var key:=Vector3i(region,k,lanes)
	if fixtures.has(key):return fixtures[key]
	var a:=Joinery.new()
	var oak:=Color(["#ab6438","#c08443","#945043"][region])
	var hue:=Color(Joinery.PALETTES[region][k]).darkened(.246)
	var trim:=Color("#eeb766")
	# Upper and lower trays sit under the two rows in MarketCounter.
	a.soft(Vector3(0,.115,-.339),2.72,.126,1.428,.042,oak)
	a.soft(Vector3(-.054,.433,.464),2.44,.732,.592,.054,oak.darkened(.19))
	for i in 8:
		a.soft(Vector3(-1.122+i*.305,.466,.764),.293,.686,.064,.021,hue.lightened(.041*(i%3)))
	for y in [.148,.757]:
		a.soft(Vector3(-.054,y,.801),2.47,.062,.062,.024,trim)
	for sign_x in [-1,1]:
		var x:float=-.054+1.179*sign_x
		a.soft(Vector3(x,.449,.807),.111,.71,.075,.033,oak.lightened(.173))
		for y in [.197,.685]:a.orb(Vector3(x,y,.853),.053,.052,.025,trim)
	# A gilded flower clasp and curved double ribbons echo the awning.
	var clasp:=Vector3(-.054,.443,.824)
	for side in [-1,1]:
		var start:=clasp+Vector3(.171*side,.026,0)
		for j in 6:
			var end:=clasp+Vector3(side*(.171+.145*(j+1)),.131-.173*sin(.28+.444*j),0)
			a.rod(start,end,.028,trim)
			if j%2==1:a.orb(end,.071,.071,.039,Joinery.PALE)
			start=end
	a.orb(clasp,.594,.493,.084,trim)
	a.orb(clasp+Vector3.BACK*.029,.525,.424,.075,hue.darkened(.287))
	a.rosette(posmod(k,3),clasp+Vector3.BACK*.079,.348)
	a.soft(Vector3(-.054,.906,.386),2.57,.219,.898,.048,oak.lightened(.14))
	a.soft(Vector3(-.054,.959,.842),2.49,.044,.024,.01,trim)
	a.soft(Vector3(-.279,1.034,.555),1.811,.049,.43,.018,oak)
	a.soft(Vector3(-.279,1.096,.226),1.811,.157,.266,.026,oak)
	for i in lanes:
		Joinery.Market26.checkout(a,Vector3(.976,1.033,.505-i*.31))
	if region==2:a.soft(Vector3(-.054,.956,.82),2.526,.072,.096,.031,Color("#edf7ff"))
	fixtures[key]=a.finish()
	return fixtures[key]

# Finished upgrades flank the artwork, without putting a second roof over it.
# The same geometric fixtures participate in the board-by-board construction.
static func upgrade(id:String,region:int,rank:int)->Mesh:
	var code:="%s-%d-%d"%[id,region,rank]
	if fixtures.has(code):return fixtures[code]
	var retail:=id.begins_with("open")
	var k:=id.right(1).to_int() if retail else WORKS.find(id)
	var half:float=1.317 if retail else SIZES[k]*.5-.061
	var z:=.536 if retail else .302
	var top:=1.52+.126*rank if retail else .82+.101*rank
	var paint:=Color(Joinery.PALETTES[region][k]).darkened(.186)
	var a:=Joinery.new()
	for side in [-1,1]:
		var at:=Vector3((half+.033)*side,0,z)
		a.soft(at+Vector3.UP*.142,.245,.238,.233,.041,Joinery.DARK)
		a.rod(at+Vector3.UP*.22,at+Vector3.UP*top,.091,Joinery.WOOD)
		for y in [.263,top-.162,top-.028]:
			a.orb(at+Vector3.UP*y,.159,.091,.156,Joinery.GOLD)
		a.orb(at+Vector3.UP*(top+.036),.148,.14,.148,paint)
		for j in range(rank-1):
			var p:=at+Vector3(.036*side*(-1 if j%2 else 1),top-.268-.171*j,.077)
			a.rosette(posmod(j+k,3),p,.37)
		if rank>=3:
			a.soft(at+Vector3.UP*.27,.275,.267,.256,.039,paint)
			for j in 3:
				var p:=at+Vector3(.112*sin(2.1*j),.433,.09*cos(2.1*j))
				a.orb(p,.19,.113,.154,Joinery.LEAF)
				if rank>=4:a.rosette(posmod(j+k,3),p+Vector3.UP*.065,.388,true)
		if rank==5:
			a.rod(at+Vector3.UP*top,at+Vector3.UP*(top+.417),.044,Joinery.GOLD)
			a.soft(at+Vector3(-side*.107,top+.292,0),.243,.17,.044,.02,paint)
			a.orb(at+Vector3(-side*.112,top+.292,.037),.09,.09,.037,Joinery.PALE)
	fixtures[code]=a.finish()
	return fixtures[code]

static func workshop(container:Node3D,id:String,region:int)->MeshInstance3D:
	var i:=WORKS.find(id)
	var plate:int=11 if i==5 or not region else [11,14,16][region]
	var scale_width:float=SIZES[i]+(.042*region if i==5 else 0.)
	var slot:=i if plate==11 else i+4
	var art:=Folio.place(container,plate,slot,scale_width)
	art.name=id.capitalize()
	# Leave working room for the line, its drawers and the artisan's wrists.
	var bounds:=art.get_aabb()
	art.position.z=(.39 if id in ["hive","coffee"] else .33)-bounds.end.z
	art.position.y=.044-bounds.position.y
	return art

static func seasonal_barn(view:Node3D,region:int)->void:
	var art:=Folio.place(view,14 if region==1 else 16,3,4.14)
	art.name="Barn"
	art.position=Vector3(.146,.022,.256-art.get_aabb().end.z)
	art.add_to_group("yard_roof")
	var a:=Joinery.new()
	var timber:=Color("#b7753c") if region==1 else Color("#965238")
	# Outside delivery bay. Its five products, two open crates and three
	# nursery bins retain their original bounds and visibility controls.
	a.soft(Vector3(.203,.141,.428),3.397,.24,1.198,.064,Joinery.DARK)
	for step in 2:
		a.soft(Vector3(0,.207-step*.091,1.169+step*.216),1.77,.141,.275,.022,timber)
	for x in [-1.17,1.17]:
		a.soft(Vector3(x,1.067,.659),.12,1.636,.279,.032,timber)
		for y in [.315,1.725]:
			a.soft(Vector3(x,y,.662),.142,.092,.294,.021,Joinery.GOLD)
	a.soft(Vector3(0,1.146,.372),2.345,.12,.497,.026,timber)
	for s in [-1,1]:
		var p:=Vector3(.589*s,.458,.632)
		a.soft(p,.809,.412,.603,.037,timber.darkened(.22))
		for i in 3:
			a.soft(p+Vector3(0,.092+.127*i,.301),.86,.119,.067,.017,timber.lightened(.049*i))
		for side in [-1,1]:a.soft(p+Vector3(.381*side,.193,.342),.072,.431,.046,.016,Joinery.WOOD)
	a.soft(Vector3(1.805,.503,0),.528,.162,1.674,.031,timber)
	for z in [-.624,.63]:
		a.soft(Vector3(1.805,.237,z),.352,.442,.17,.021,Joinery.DARK)
	if region==2:a.soft(Vector3(0,1.842,.648),2.513,.091,.399,.036,Color("#e5f8ff"))
	var shelf:=Joinery.instance(view,a.finish())
	shelf.name="LoadingBay"

# The anchor is shared with the dispatch animation. Its +Z axis points
# along the road, so undo that yaw for the left-facing side of the lorry.
static func delivery(vessel:Node3D)->void:
	var body:=vessel.get_child(0) as MeshInstance3D
	if not body:return
	body.mesh=Folio.model(13,7,3.10)
	body.set_surface_override_material(0,null)
	body.transform=Transform3D(Basis(Vector3.UP,-PI*.5).scaled(Vector3(1.,.763,1.14)),Vector3.UP*.021)
	var a:=Joinery.new()
	# Drop-side loading deck. The illustrated van has a closed rear wall,
	# so both rows travel beside it and the manifest remains readable.
	a.soft(Vector3(-.562,.361,.435),.625,.118,2.246,.041,Joinery.DARK)
	for i in 8:
		a.soft(Vector3(-.654,.428,-.506+i*.269),.52,.045,.264,.015,Joinery.WOOD)
	for z in [-.648,1.52]:
		a.soft(Vector3(-.662,.461,z),.526,.154,.059,.013,Joinery.GOLD)
	Joinery.instance(vessel,a.finish()).name="LoadingDeck"
