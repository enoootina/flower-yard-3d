extends RefCounted
## Compact cut peonies for the travelling basket. Each individual petal
## rolls over its crest and returns down inside the bowl so the silhouette
## stays round from below as well as from the top of the player camera.
const Model=preload("res://scripts/procedural_meshes.gd")
const Flora=preload("res://scripts/flora26.gd")
static var cuts:Dictionary={}

# Radial distance, height, span, radial normal, vertical normal, colour.
const PETAL:=[
	[.23,.02,.57,.53,-.85,Color("#802c40")],
	[.849,.32,1.015,.67,-.56,Color("#ae3454")],
	[1.,.75,1.142,1.,.17,Color("#cf506e")],
	[.885,.982,1.016,.72,.74,Color("#df7085")],
	[.826,1.,.953,-.04,1.,Color("#ed8496")],
	[.741,.933,.903,-.82,.38,Color("#d55876")],
	[.52,.403,.87,-.71,.69,Color("#a93456")]
]

static func cup(a,p:Vector3,frame:Basis,r:float,h:float,phase:float,n:int,pale:float,detail:bool)->void:
	var columns:=7 if detail else 5
	var up:=frame.y
	for i in n:
		var az:=phase+i*TAU/n
		var variation:=cos(az*3.47+phase*.75)
		var height:=h*(1.+variation*.077)
		var radius:=r*(1.+.037*sin(az*3.))
		var start:int=a.verts.size()
		for row in PETAL.size():
			var profile=PETAL[row]
			var dye:Color=profile[5].lerp(Color("#efafb3"),pale+.034*variation)
			for j in columns:
				var u:=j*2./(columns-1)-1.
				var angle:float=az+u*profile[2]*PI/n+.10*profile[1]
				var d:=frame*Flora.axis(angle)
				var side:=frame*Flora.axis(angle+PI*.5)
				var lip:=1.-.225*u*u+.024*u-.017*cos(5.1*u+variation)
				var edge:float=profile[1]*lip
				var reach:float=radius*profile[0]*(1.-.095*u*u-.063*u)
				var normal:Vector3=d*profile[3]+up*profile[4]+side*(.41*u-.09)
				Flora.point(a,p+d*reach+up*height*edge,normal,dye.darkened(.16*u*u))
				if row and j:
					var v:=start+row*columns+j
					a.indices.append_array(PackedInt32Array([v-columns-1,v-columns,v,v-columns-1,v,v-1]))

static func flower(a,p:Vector3,aim:Vector3,r:float,seed:float,detail:bool)->void:
	var frame:=Basis(Quaternion(Vector3.UP,aim.normalized()))*Basis(Vector3.UP,seed)
	var blush:=.118+.096*sin(seed*2.7)
	cup(a,p,frame,r,r*.871,seed,7 if detail else 6,blush,detail)
	cup(a,p+frame.y*r*.12,frame,r*.707,r*.932,seed+.39,6 if detail else 5,blush*.68,detail)
	if detail:cup(a,p+frame.y*r*.315,frame,r*.425,r*.779,seed+.14,4,blush*.46,true)
	Flora.peony_heart(a,p,frame,r*3.43,.213)

# Fold the leaf under the cut flower. Add a darker underside so it is still
# visible when looking up at the basket from the other side of the rim.
static func leaves(a,p:Vector3,az:float,r:float)->void:
	for j in 4:
		var angle:=az+(j-1.5)*1.32
		var start:int=a.verts.size()
		var base:int=a.indices.size()
		Flora.garden_leaf(a,p,angle,r*(1.62+.155*cos(3.12*angle)),r*.50,r*(.035+.31*sin(2.77*angle)),Color("#425422"))
		var count:int=a.verts.size()-start
		var end:int=a.indices.size()
		for i in range(start,start+count):
			Flora.point(a,a.verts[i]-Vector3.UP*.001,-a.normals[i],a.colors[i].darkened(.245))
		for k in range(base,end,3):
			a.indices.append_array(PackedInt32Array([a.indices[k]+count,a.indices[k+2]+count,a.indices[k+1]+count]))

static func arrangement()->Mesh:
	var a:=Model.new()
	# Stagger the outer flowers towards the shoulders. The shorter pair
	# against the wearer leaves space for the hair at the nape.
	for row in [
		[-.190,1.363,-.219,-.29,.17,.069],
		[.181,1.377,-.222,.17,.398,.073],
		[-.060,1.351,-.223,.01,-.32,.061],
		[.067,1.354,-.227,.11,-.23,.062],
		[-.176,1.363,-.334,-.53,-.42,.068],
		[.185,1.367,-.327,.58,-.44,.067],
		[-.059,1.370,-.336,-.13,-.78,.075],
		[.065,1.373,-.327,.15,-.49,.067]]:
		var p:=Vector3(row[0],row[1],row[2])
		var aim:=Vector3(row[3],1.,row[4])
		var phase:=atan2(aim.z,aim.x)
		var r:float=row[5]
		var base:=Vector3(p.x*.854,1.333,-.25+(p.z+.25)*.874)
		a.shape("round",base,Vector3(1.95,1.27,1.86)*r,Color("#33401b"))
		leaves(a,Vector3(p.x,1.349,p.z),phase,r)
		flower(a,p,aim,r,phase,true)
	return a.finish()

# Bake each stem around the existing inventory origin. The lower rows
# use longer stems so the heads clear the rim, while the stalks converge
# inside it. Sale and flight animations continue to use their normal slots.
static func picked(i:int,offset:Vector3,tilt:Basis)->Mesh:
	if cuts.has(i):return cuts[i]
	var a:=Model.new()
	var row:=floori(i/5.)
	var column:=i%5-2
	var depth:float=[-.086,.055,-.032][row]
	var height:float=[.395,.404,.459][row]+.014*cos(i*2.7)
	var p:=Vector3(.098*column+.008*sin(3.21*i),height,depth+.009*cos(2.73*i))
	var low:=Vector3(.071*column,.133,depth*.62)
	var chord:=p-low
	var aim:=Vector3(column*.24+.21*sin(2.18*i),1.,depth*6.7+.17*cos(3.5*i))
	var r:=.057+.003*sin(4.44*i)
	a.shape("stalk",low+chord*.5,Vector3(.014,chord.length(),.014),Color("#48702d"),Quaternion(Vector3.UP,chord.normalized()).get_euler())
	var nest:=low.lerp(p,.85)
	a.shape("petal",nest,Vector3(.092,.079,.084),Color("#456422"))
	leaves(a,p-Vector3.UP*.035,atan2(aim.z,aim.x),r)
	flower(a,p,aim,r,2.4*i,false)
	var local:=tilt.transposed()
	for j in a.verts.size():
		a.verts[j]=local*(a.verts[j]-offset)
		a.normals[j]=local*a.normals[j]
	cuts[i]=a.finish()
	return cuts[i]
