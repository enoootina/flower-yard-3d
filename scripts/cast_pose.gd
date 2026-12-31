extends RefCounted
## Poses for the turntable. The simulation owns the very same suits, heads,
## hands and skeletons. Only the turntable pins the hands to the display props.
const Figure=preload("res://scripts/cast_rig.gd")
# Rows follow the three gallery pages in display order: team, visitors,
# then seasonal outfits. Distances are metres in portrait space.
# Head yaw, pitch, roll, hip turn, spine lean (degrees).
const LOOK:=[
	[29.66,7.74,-13.52,25.23,-2.28], # Orchard
	[19.315,-13.14,11.864,13.65,3.71], # Porter
	[10.9,-1.5,19.68,30.6,2.44], # Seller
	[33.165,-13.8,12.68,33.35,3.23], # Driver
	[20.715,19.28,-4.32,18.65,-8.87], # Florist
	[29.46,-5.78,14.68,32.4,2.72], # Preserves
	[14.54,-12.28,16.68,16.24,-0.71], # Mead
	[37.46,-7.37,14.68,28.155,-4.03], # Perfume
	[20.395,1.28,16.68,13.395,1.9], # Regular
	[14.54,-7.19,13.68,12.65,-9.58], # Post
	[27.275,-3.17,14.68,28.135,-10.72], # Noble
	[32.875,-15.28,18.68,21.17,7.13], # Chef
	[20.875,-8.26,15.48,26.35,0.72], # Gardener
	[28.225,-9.28,16.68,14.65,-1.28], # Rain
	[18.47,-1.07,-1.32,24.055,6.94], # Botanist
	[13.99,-16.28,7.16,36.35,-10.93], # Daisies
	[18.355,-7.28,15.68,16.65,-9.72], # Shopper
	[31.085,-13.37,14.76,34.35,-1.72], # Sailor
	[14.54,-10.28,13.68,27.635,-4.66], # Cyclist
	[20.585,-15.28,17.68,15.65,9.72], # Collector
	[27.35,6.26,-17.72,-14.65,-5.39], # Sakura
	[16.47,-2.98,-5.12,11.18,0.16], # Honey
	[22.085,-3.32,12.68,21.52,1.72], # Marine
]
# Body width and depth, hip drop, spine x and y.
const FRAME:=[
	[1.1113,1.0424,-0.0705,0.0194,-0.0336], # Orchard
	[1.1092,1.0416,-0.0242,-0.0392,0], # Porter
	[1.0389,1.0148,-0.0189,-0.004,-0.0336], # Seller
	[1.1554,1.0592,-0.024,-0.0117,-0.028], # Driver
	[1.052,1.0198,-0.0557,-0.0246,-0.0336], # Florist
	[0.9527,0.982,-0.0419,-0.0136,-0.0336], # Preserves
	[1.0598,1.0228,-0.0338,0.011,-0.0157], # Mead
	[1.0115,1.0044,-0.0125,-0.037,-0.0157], # Perfume
	[1.0462,1.0176,-0.0292,0.0066,-0.0146], # Regular
	[1.1176,1.0448,-0.0125,-0.0356,0.0083], # Post
	[0.9842,0.994,-0.0582,-0.0139,-0.0336], # Noble
	[1,1,-0.02,0,0.0034], # Chef
	[1.0399,1.0152,-0.0288,0.0134,0.0039], # Gardener
	[1.1554,1.0592,-0.0223,0.0172,-0.0132], # Rain
	[1.1265,1.0482,-0.0181,-0.0246,-0.0336], # Botanist
	[0.9748,0.9904,-0.0595,-0.0455,-0.0336], # Daisies
	[1.0945,1.036,-0.0125,0.0268,-0.0336], # Shopper
	[1.0457,1.0174,-0.0181,0,0], # Sailor
	[1.032,1.0122,-0.0595,0.0022,-0.0336], # Cyclist
	[1.1554,1.0592,-0.0217,0.0088,-0.0235], # Collector
	[1.1113,1.0424,-0.0553,0.0062,-0.0239], # Sakura
	[1.1207,1.046,-0.0447,0,-0.0235], # Honey
	[1.1113,1.0424,-0.0295,-0.0246,-0.0105], # Marine
]
# Head offset x/y, scale, width and depth.
const PROFILE:=[
	[-0.0261,-0.0142,1.0774,1.0601,1.0305], # Orchard
	[0.0261,0,1.0364,0.9366,0.9678], # Porter
	[-0.0261,-0.0142,1.0774,1.0683,1.0347], # Seller
	[0.0066,0.0097,1.0611,0.9832,0.9915], # Driver
	[-0.0261,-0.0083,1.0445,1.0683,1.0347], # Florist
	[-0.0219,-0.0083,0.9714,1.0229,1.0116], # Preserves
	[-0.0261,-0.0142,0.949,1,1], # Mead
	[-0.0261,-0.0142,1.0774,1.0259,1.0132], # Perfume
	[0.0083,-0.0151,1.0676,1.0683,1.0347], # Regular
	[-0.0261,-0.0142,1.0611,0.9765,0.9881], # Post
	[-0.0261,-0.0151,1.0774,1.0683,1.0347], # Noble
	[0.0127,-0.0083,0.9626,0.9698,0.9847], # Chef
	[-0.0066,0.0015,0.9815,0.982,0.9909], # Gardener
	[0.0127,-0.0151,1.0595,1.0683,1.0347], # Rain
	[-0.0124,0.0005,1.0774,0.9317,0.9653], # Botanist
	[-0.0099,-0.0151,1.0611,0.9317,0.9653], # Daisies
	[0.0043,-0.0151,1.0592,1.0573,1.0291], # Shopper
	[0.0066,-0.0112,0.9285,1.0561,1.0285], # Sailor
	[-0.0261,-0.0142,1.0439,1.0448,1.0228], # Cyclist
	[-0.0191,-0.0151,0.9226,1.0363,1.0184], # Collector
	[-0.0261,-0.0142,1.015,1.0616,1.0313], # Sakura
	[-0.0261,-0.0151,1.0341,1,1], # Honey
	[0.0102,-0.0142,0.9626,1.0683,1.0347], # Marine
]
# Roll and pitch at the hatband (radians), brim width and depth.
const HAT:=[
	[0.2912,-0.0211,1.2775,1.124], # Orchard
	[-0.0527,-0.0823,0.9145,0.9618], # Porter
	[0,0,1,1], # Seller
	[0,-0.1321,0.9722,0.9876], # Driver
	[0,0,1,1], # Florist
	[0,0,1,1], # Preserves
	[0,-0.0423,1.126,1.0563], # Mead
	[0,0,1,1], # Perfume
	[0.0422,-0.0423,0.9775,0.9899], # Regular
	[0,-0.0793,0.9145,0.9618], # Post
	[0,0,1,1], # Noble
	[0.1182,-0.0929,1.084,1.0375], # Chef
	[0,0,1,1], # Gardener
	[0,0,1,1], # Rain
	[0,0,1,1], # Botanist
	[0.1593,-0.151,1,1], # Daisies
	[0,0,1,1], # Shopper
	[0.0928,0.0113,0.9145,0.9618], # Sailor
	[0,0,1,1], # Cyclist
	[0.0928,-0.1344,0.9145,0.9618], # Collector
	[-0.0527,-0.0604,1.0788,1.0352], # Sakura
	[0,-0.083,0.958,0.9812], # Honey
	[-0.0527,-0.1019,1.117,1.0523], # Marine
]
# Left/right ankle x, depth, lift. Two toe angles (degrees), lifted foot pitch (radians).
const STEP:=[
	[-0.2708,0.163,0.044,0.1052,-0.127,0,-9.8,41.81,-0.5792], # Orchard
	[-0.3704,0.08,0,0.0992,-0.112,0,-2.16,65.07,0], # Porter
	[-0.3153,0.089,0,0.0517,-0.099,0,-16.8,48.02,0], # Seller
	[-0.205,0.11,0,0.1826,-0.098,0,-3.22,51.59,0], # Driver
	[-0.2573,0.091,0,0.0599,-0.101,0,-0.74,39.83,0], # Florist
	[-0.2214,0.091,0,0.0509,-0.102,0,-0.8,24.59,0], # Preserves
	[-0.2661,0.131,0,0.126,-0.106,0,-2.05,44.69,0], # Mead
	[-0.2119,0.087,0,0.0111,-0.119,0,40.25,40.15,0], # Perfume
	[-0.0941,0.064,0,0.0578,-0.064,0,3.79,38.89,0], # Regular
	[-0.2002,0.107,0,0.0668,-0.092,0,-5.82,56.44,0], # Post
	[-0.103,0.056,0,0.1154,-0.097,0,11.62,46,0], # Noble
	[-0.207,0.057,0,0.0933,-0.064,0,-0.33,55.8,0], # Chef
	[-0.2611,0.148,0,0.0417,-0.021,0,-10.35,32.75,0], # Gardener
	[-0.2671,0.117,0,0.0355,-0.045,0,-10.8,29.65,0], # Rain
	[-0.1383,0.101,0,0.1048,-0.127,0,1.47,51.42,0], # Botanist
	[-0.2349,0.162,0,0.0469,-0.154,0,21.38,22.2,0], # Daisies
	[-0.0474,0.098,0,0.1521,-0.122,0,9.94,49.4,0], # Shopper
	[-0.2088,0.091,0,0.1473,-0.11,0,3.65,48.28,0], # Sailor
	[-0.2554,0.089,0,0.0686,-0.058,0,-3.81,36.65,0], # Cyclist
	[-0.1778,0.083,0,0.0518,-0.107,0,-8.47,42.69,0], # Collector
	[-0.1844,0.332,0.0104,0.1167,-0.223,0,-23.63,34.7,-0.4128], # Sakura
	[-0.1784,0.061,0,0.1034,-0.061,0,-1.2,26.19,0], # Honey
	[-0.143,-0.197,0.0994,-0.011,0.162,0,37.36,44.36,0.8116], # Marine
]
# Paired knee directions (hero uses lateral distances), lateral knee offsets, shoe scales.
const STANCE:=[
	[0.4275,-0.4275,0.0775,-0.0677,1.1277,0.8874], # Orchard
	[0.243,0.2205,0.057,-0.0775,1.0034,1.0832], # Porter
	[0.1215,0.009,0.0224,0.0009,0.8421,1.0151], # Seller
	[0.027,-0.3982,0.0529,-0.0195,0.958,1.0538], # Driver
	[0.378,-0.0765,0.0775,-0.0485,1.0034,1.0966], # Florist
	[0.3623,-0.1935,0.0775,-0.0277,1.058,1.084], # Preserves
	[0.2048,-0.2655,0.0422,-0.0504,0.9513,1.1739], # Mead
	[0.027,-0.0023,0.0737,0.0687,0.8068,0.8555], # Perfume
	[0,-0.0653,0,-0.0176,1.042,0.9647], # Regular
	[0.2745,-0.0855,0.0583,-0.0725,0.984,1.0916], # Post
	[0,0,0,0,0.9042,0.8211], # Noble
	[0.378,-0.1935,0.0365,-0.0668,1.0294,1.0605], # Chef
	[0.1935,-0.3982,0.0054,-0.0435,1.1772,1.0916], # Gardener
	[-0.045,-0.4275,0.0274,-0.0372,1.0395,1.1268], # Rain
	[0.4275,-0.2295,0.0384,-0.0277,1.0538,1.1856], # Botanist
	[-0.018,-0.1958,-0.0284,-0.0614,1.1277,1.1277], # Daisies
	[0.1193,-0.0113,0.0646,0.0542,1.1277,0.8589], # Shopper
	[0.4275,-0.4275,0.0529,-0.0246,1.0084,1.0798], # Sailor
	[-0.0495,-0.3982,0.0312,-0.0529,1.058,1.168], # Cyclist
	[0.4275,0.1193,0.0599,-0.0353,1.0395,1.1277], # Collector
	[-0.0471,0.0483,0,0,1.1932,0.9202], # Sakura
	[-0.0137,0,0,0,1.0588,1], # Honey
	[0.0084,-0.0426,0,0,1.1277,1.0714], # Marine
]
# Grip origin, XYZ rotations (degrees), size, width, height. Both hands
# are driven by this same transform on two-handed objects.
const PROPS:=[
	[-0.3308,1.2216,0.181,0,12,0.74,1.1272,0.9015,1.0801], # Orchard
	[0.173,0.8633,0.311,-3,23,-5.07,1.1616,1.0176,1.1201], # Porter
	[0.255,1.1142,0.205,1,23,-5.06,0.9698,1,1], # Seller
	[0.481,1.2086,0.158,11,13,3.58,1.0497,0.9743,1.0093], # Driver
	[0.3273,0.9698,0.243,-19,19,-4.79,1.2262,0.831,1.0257], # Florist
	[0.1993,1.1487,0.221,-1,12,2.07,1.1681,1,1], # Preserves
	[0.277,1.119,0.255,-6,21,19.41,1.2132,1.0456,1.093], # Mead
	[0.2826,1.4567,0.115,5,10,11.35,1.0733,1,1], # Perfume
	[-0.2511,1.0381,0.236,0,13,5.02,1.0634,1,1], # Regular
	[0.1948,0.9622,0.211,-11,11,19,1.2074,1.039,1.1644], # Post
	[0,0,0,0,0,0,1,1,1], # Noble
	[0.4793,1.264,0.155,-2,10,1.1,0.9682,0.8942,0.9049], # Chef
	[-0.201,1.0223,0.217,1,10,6.125,1.0919,1,1], # Gardener
	[-0.0761,1.1423,0.174,9,2,2.845,1.0175,0.9772,0.9485], # Rain
	[0.205,1.1052,0.234,-7,-19,-4.11,1.1135,0.9434,0.9521], # Botanist
	[0.1384,1.0065,0.211,-1,12,-3,1.1173,1.1249,1.0286], # Daisies
	[0.2139,0.8723,0.096,0,21,-4.16,1.0007,0.9721,0.8942], # Shopper
	[-0.3303,0.778,0.244,0,24,-1.21,0.8691,0.9816,1.0343], # Sailor
	[0.2153,0.8741,0.118,2,10,-8.24,0.8949,1,1], # Cyclist
	[-0.149,0.838,0.183,0,0,0,1,1,1], # Collector
	[0,0,0,0,0,0,1,1,1], # Sakura
	[0.164,1.182,0.214,-6,26,6.07,0.9649,0.9838,0.9314], # Honey
	[0,0,0,0,0,0,1,1,1], # Marine
]
# Paired elbow landmarks. Depth carries the forearm toward the lens
# even when the wrist and elbow align in the drawing.
const ELBOW:=[
	[-0.3654,1.067,0.086,0.2214,0.977,0.041], # Orchard
	[-0.352,0.979,0.164,0.2754,0.9918,0.033], # Porter
	[-0.1597,0.9842,0.22,0.2194,0.912,0.044], # Seller
	[-0.3488,1.014,0.024,0.3475,0.9547,0.095], # Driver
	[-0.1006,1.0042,0.179,0.1943,0.8363,0.062], # Florist
	[-0.1575,0.9197,0.242,0.2614,0.9993,0.079], # Preserves
	[-0.3124,0.9432,0.167,0.3557,0.9062,0.032], # Mead
	[-0.1876,0.9977,0.133,0.3325,1.0758,0.084], # Perfume
	[-0.235,0.9325,0.1,0.2886,1.0105,0.029], # Regular
	[-0.222,0.9465,0.141,0.3306,1.3423,0.115], # Post
	[-0.1976,1.07,0.141,0.2836,1.02,0.04], # Noble
	[-0.3084,1.0337,0.137,0.3507,0.995,0.051], # Chef
	[-0.2291,1.0345,0.072,0.2598,0.9955,-0.039], # Gardener
	[-0.2127,0.8977,0.1,0.2044,1.0197,-0.033], # Rain
	[-0.1445,0.9942,0.123,0.2086,0.962,0.058], # Botanist
	[-0.1349,0.9273,0.131,0.1849,0.8998,0.054], # Daisies
	[-0.1266,0.988,0.032,0.1604,0.9925,0.042], # Shopper
	[-0.32,1.064,0.067,0.3109,0.9367,-0.042], # Sailor
	[-0.3018,1.062,0.04,0.3346,1.0388,0.025], # Cyclist
	[-0.2904,1.0135,0.136,0.2724,1.3205,0.083], # Collector
	[-0.3056,1.1215,0.067,0.2235,1.057,0.128], # Sakura
	[-0.1977,1.083,0.11,0.1809,1.04,0.05], # Honey
	[-0.2498,1.1185,0.021,0.3161,1.3745,-0.029], # Marine
]
var sk:Skeleton3D
var actor
var base:Node3D
var rig:Transform3D
var tall:float
var hero:bool
var id:int
var item:Transform3D
var prop:Node3D
var direction:Basis
var head:Vector3

static func stage(model:Node3D,sheet:int,slot:int)->void:
	var pose:=new()
	pose.mount(model,slot+(20 if sheet==2 else (0 if sheet==3 else 8)))

func mount(model:Node3D,entry:int)->void:
	id=entry
	base=model
	actor=model.get_child(0)
	sk=actor.head_socket.get_parent()
	hero=id>=20
	actor.animator.pause()
	actor.suit.skin=actor.suit.skin.duplicate()
	base.rotation=Vector3.ZERO
	base.scale=Vector3.ONE
	sk.reset_bone_poses()
	var worker:Node3D=sk.get_parent()
	var frame:Array=FRAME[id]
	worker.scale*=Vector3(frame[0],1.,frame[1])
	rig=base.global_transform.affine_inverse()*sk.global_transform
	tall=1. if hero else rig.basis.y.length()/.9
	var look:Array=LOOK[id]
	# Turn the hips less than the ribcage. Keep the garment seams in contact.
	var turn:float=deg_to_rad(look[3])
	var lean:float=deg_to_rad(look[4])
	var hips:=pos("hips")
	hips.y+=frame[2]
	bone("hips",hips,Basis(Vector3.UP,turn*.85))
	var chest_rot:=Basis(Vector3.BACK,lean*.39)*Basis(Vector3.UP,turn)
	bone("spine",pos("spine")+Vector3(frame[3],frame[4],0.),chest_rot)
	bone("chest",pos("chest"),Basis(Vector3.BACK,lean)*Basis(Vector3.UP,turn))
	leg(-1)
	leg(1)
	var profile:Array=PROFILE[id]
	head=rig*pos("head")+Vector3(profile[0],profile[1],0.)
	if not hero:head.y+=Figure.neckline(actor.role,actor.variant)
	direction=Basis.from_euler(Vector3(deg_to_rad(look[1]),deg_to_rad(look[0]),deg_to_rad(look[2])))
	var socket:=rig*sk.get_bone_global_pose(sk.find_bone("head"))
	# Counteract the armature's nonuniform scale at the skull.
	var mount:=socket.affine_inverse()*Transform3D(direction,head)
	var s:=.936*1.038 if hero else Figure.build(actor.role,actor.variant).z
	s*=profile[2]
	actor.face.transform=mount*Transform3D(Basis.IDENTITY.scaled(Vector3(profile[3],1.,profile[4])*s),Vector3.ZERO)
	if hero:
		actor.cap.transform=mount*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*s),Vector3.ZERO)
	else:
		var hat:=Basis(Vector3.RIGHT,-.041)*Basis.from_scale(Vector3(.323,.34,.33)*s)
		actor.cap.transform=mount*Transform3D(hat,Vector3.UP*.013)
		if actor.vip_hat:actor.vip_hat.transform=actor.cap.transform
	# Fit the brim around the face. Pivot at the hatband.
	if id in [0,1,3,6,8,9,11,15,17,19,20,21,22]:
		var style:Array=HAT[id]
		var brim:=Basis(Vector3.BACK,style[0])*Basis(Vector3.RIGHT,style[1])*Basis.from_scale(Vector3(style[2],1.,style[3]))
		var band:=Vector3.UP*(.271 if hero else .79)
		actor.cap.transform=actor.cap.transform*Transform3D(brim,band-brim*band)
	actor.expression("portrait")
	var p:Array=PROPS[id]
	var ratio:=clampf(tall,.867,1.035)
	ratio*=p[6]
	item=Transform3D(Basis.from_euler(Vector3(p[3],p[4],p[5])*PI/180.).scaled(Vector3.ONE*ratio),Vector3(p[0],p[1]*tall,p[2]))
	if id==19:
		item.origin.y=.838*ratio
		item.basis=Basis.IDENTITY.scaled(Vector3.ONE*ratio)
	if id in [0,1,3,4,6,9,11,13,14,15,16,17,21]:
		item.basis=item.basis*Basis.from_scale(Vector3(p[7],p[8],1.))
	objects()
	hands()
	sk.force_update_all_bone_transforms()

func objects()->void:
	const Props=preload("res://scripts/cast_props.gd")
	if id==20:
		var petal:=preload("res://scripts/procedural_meshes.gd").new()
		petal.shape("round",Vector3(-.36,1.527,.147),Vector3(.073,.027,.039),Color("#ffb0bc"),Vector3(.71,.12,.438))
		petal.shape("round",Vector3(-.364,1.521,.153),Vector3(.062,.014,.026),Color("#f68c9d"),Vector3(.39,.17,.48))
		var fall:=MeshInstance3D.new()
		fall.mesh=petal.finish()
		base.add_child(fall)
	if hero and id!=21:
		var basket:=base.find_child("PackMount",true,false) as Node3D
		basket.position+=Vector3(0.0152,0.0607,.0) if id==20 else Vector3(0.0475,0,.0)
		return
	prop=Props.make(6 if id==21 else id)
	base.add_child(prop)
	prop.transform=item
	if id==0:
		var secateurs:=Props.extra(0)
		base.add_child(secateurs)
		secateurs.position=Vector3(.36,1.192*tall,.155)

func pos(n:String)->Vector3:
	return sk.get_bone_global_pose(sk.find_bone(n)).origin
func rest(n:String)->Vector3:
	return sk.get_bone_global_rest(sk.find_bone(n)).origin
func bone(n:String,p:Vector3,rotation:Basis)->void:
	var i:=sk.find_bone(n)
	var pose:=Transform3D(rotation*sk.get_bone_global_rest(i).basis,p)
	var parent:=sk.get_bone_parent(i)
	if parent>=0:pose=sk.get_bone_global_pose(parent).affine_inverse()*pose
	sk.set_bone_pose_position(i,pose.origin)
	sk.set_bone_pose_rotation(i,pose.basis.orthonormalized().get_rotation_quaternion())

func solve(first:String,second:String,tip:String,goal:Vector3,pole:Vector3,ext:float)->Basis:
	var origin:=pos(first)
	var ray:=goal-origin
	var a:=rest(second)-rest(first)
	var b:=rest(tip)-rest(second)
	var d:=clampf(ray.length(),absf(a.length()-b.length())+.005,a.length()+b.length()-.001)
	var axis:=ray.normalized()
	var t:=(a.length_squared()-b.length_squared()+d*d)/(2.*d)
	var hinge:=origin+axis*t+pole.slide(axis).normalized()*sqrt(maxf(.0,a.length_squared()-t*t))
	var error:=(ray-axis*d).limit_length(ext)
	hinge+=error*.46
	var end:=origin+axis*d+error
	bone(first,origin,Basis(Quaternion(a.normalized(),(hinge-origin).normalized())))
	var rotation:=Basis(Quaternion(b.normalized(),(end-hinge).normalized()))
	bone(second,hinge,rotation)
	bone(tip,end,rotation)
	return rotation

func leg(side:int)->void:
	var f:=".l" if side==1 else ".r"
	var row:Array=STEP[id]
	# The uniformed sailor crosses her trailing leg behind the front calf.
	var leading:=-side if id==22 else side
	var k:=3 if leading==1 else 0
	var ankle:="foot"+f
	var target:=Vector3(row[k],(rig*rest(ankle)).y+.004+row[k+2],row[k+1])
	var stance:Array=STANCE[id]
	var aim:=Vector3(side*.14,.0,1.)
	var pitch:float=row[8] if leading<0 else .0
	if id==0 and side==-1:aim=Vector3(.27,.0,.93)
	var twist:=deg_to_rad(row[7 if leading==1 else 6])
	var yaw:=Basis(Vector3.UP,twist)
	var point:=rig.affine_inverse()*target
	if hero:
		var knee:=Vector3(.098*side,.49,.033)
		match id:
			20:knee=Vector3(-.018,.541,.249) if side==-1 else Vector3(-.01,.44,-.056)
			21:knee=Vector3(.104*side,.508,.038)
			22:knee=Vector3(-.081,.455,.196) if side==-1 else Vector3(.178,.564,-.035)
		var upper:="upperleg"+f
		var shin:="lowerleg"+f
		knee.x+=stance[0 if side==-1 else 1]
		var bend:=rig.affine_inverse()*knee
		segment(upper,shin,pos(upper),bend)
		segment(shin,ankle,bend,point)
	else:
		aim.x+=stance[0 if side==-1 else 1]
		solve("upperleg"+f,"lowerleg"+f,ankle,point,yaw*aim,.022)
		var upper:="upperleg"+f
		var shin:="lowerleg"+f
		var bend:=pos(shin)
		bend.x+=stance[2 if side<0 else 3]
		segment(upper,shin,pos(upper),bend)
		segment(shin,ankle,bend,point)
	bone(ankle,point,yaw*Basis(Vector3.RIGHT,pitch))
	var toe:float=stance[4 if leading<0 else 5]
	var pivot:=rest(ankle)
	var j:=sk.find_bone(ankle)
	var skin:Skin=actor.suit.skin
	var stretch:=Basis.from_scale(Vector3(toe,1.,toe))
	skin.set_bind_pose(j,skin.get_bind_pose(j)*Transform3D(stretch,pivot-stretch*pivot))

func grip(side:int,p:Vector3,pole:Vector3,palm:=Vector3.ZERO,turn:=.0)->void:
	var f:=".l" if side==1 else ".r"
	var lower:="lowerarm"+f
	var tip:="hand"+f
	var goal:=rig.affine_inverse()*p
	var start:=pos("upperarm"+f)
	var finger:=palm if palm.length_squared()>.01 else p-rig*start
	var toward:=(rig.basis.inverse()*finger).normalized()
	var offset:=.074 if hero else .043
	var direction_in_bind:=Vector3(.32*side,-.947,.0) if hero else Vector3.RIGHT*side
	var k:=0 if side==-1 else 3
	var marks:Array=ELBOW[id]
	var hinge:=rig.affine_inverse()*Vector3(marks[k],marks[k+1]*tall,marks[k+2])
	# Set the bend in 3D. A forearm can move toward the lens even
	# when the wrist and elbow align in the illustration.
	var arm:="upperarm"+f
	var end:=goal-toward*offset
	if side==1 and id in [9,19]:end.x+=.053
	var size:=.238 if not hero else .225
	var reach:=rig.basis*(hinge-start)
	var elbow:=start+rig.basis.inverse()*(reach.normalized()*clampf(reach.length(),size*.75,size*1.27))
	hinge=hinge.lerp(elbow,.79)
	var mid:=start.lerp(end,.46)
	var delta:=hinge-mid
	if delta.length_squared()<.003:hinge+=pole*.04
	if not hero:
		var shoulder:=Vector3(.042 if id in [1,5,6,11,17] else .011,0.,0.)
		start+=shoulder*side
	var rot:=segment(arm,lower,start,hinge)
	rot=segment(lower,tip,hinge,end)
	if not hero:bone("wrist"+f,hinge.lerp(end,.779),rot)
	bone(tip,end,rot)
	var neutral:=Basis(Quaternion(direction_in_bind.normalized(),toward))
	# Use the nearest wrist roll instead of a half turn across the cuff.
	var wrist:=Basis(toward,turn)*neutral
	if hero:
		var knuckle:=wrist*Vector3.BACK
		var forward:=(rot*Vector3.BACK).slide(toward).normalized()
		if forward.length_squared()>.01:
			var twist:=knuckle.slide(toward).normalized().signed_angle_to(forward,toward)
			wrist=Basis(toward,twist*(.38 if id==20 and side==-1 else .81))*wrist
	bone(tip,pos(tip),wrist)

func segment(n:String,child:String,origin:Vector3,target:Vector3)->Basis:
	var span:=rest(child)-rest(n)
	var axis:=span.normalized()
	var length:=clampf((target-origin).length()/span.length(),.55,1.58)
	var rotation:=Basis(Quaternion(axis,(target-origin).normalized()))
	bone(n,origin,rotation)
	# Scale along the seam, not across the sleeve. The pose has its
	# own inverse binds, leaving all shared locomotion clips untouched.
	var stretch:=Basis.IDENTITY
	for i in 3:stretch[i]+=axis*axis[i]*(length-1.)
	var pivot:=rest(n)
	var j:=sk.find_bone(n)
	var skin:Skin=actor.suit.skin
	skin.set_bind_pose(j,skin.get_bind_pose(j)*Transform3D(stretch,pivot-stretch*pivot))
	return rotation

func hands()->void:
	var r:=Vector3(-1.19,-1.23,-.45)
	var l:=Vector3(1.19,-1.23,-.45)
	var up:=Vector3(.0,1.,.1)
	var right:=Vector3(.9,.2,.4)
	var left:=Vector3(-.9,.2,.4)
	var h:=item.origin
	var reach:=Vector3(1.,tall,1.)
	match id:
		0:
			grip(-1,h,r,Vector3(.15,.83,-.22),-1.42)
			grip(1,Vector3(.36,1.192,.155)*reach,l,up,1.12)
		1:
			grip(-1,item*Vector3(-.29,-.06,.105),r,Vector3(.61,-.3,1.),-.91)
			grip(1,item*Vector3(.29,-.06,.105),l,Vector3(-.6,.1,1.),.86)
		2:
			grip(-1,item*Vector3(-.085,-.055,.084),Vector3(-.55,-1.,-.1),right,-1.23)
			grip(1,item*Vector3(.091,-.05,.053),l,up,.4)
		3:
			grip(-1,Vector3(-.135,.865,.127)*reach+Vector3(-0.046,-0.0209,0.),r,Vector3(.4,.13,1.),-.73)
			grip(1,h,l,up,.39)
		4:
			grip(-1,item*Vector3(-.106,.084,.085),Vector3(-1.,-1.,-.2),right,-.94)
			grip(1,item*Vector3(.035,-.086,.034),l,left,.63)
		5:
			grip(-1,item*Vector3(-.105,-.027,.073),r,Vector3(1.,.27,.1),-.66)
			grip(1,item*Vector3(.105,-.039,.064),l,left,1.14)
		6,21:
			grip(-1,item*Vector3(-.179,-.015,.026),r,right,-.81)
			grip(1,item*Vector3(.179,.015,.026),l,left,.91)
		7:
			grip(-1,Vector3(.106,1.079,.243)*reach+Vector3(0.0166,-0.048,0.),r,Vector3(.41,.9,-.22),-.94)
			grip(1,h,Vector3(.81,-.77,.04),up,.53)
		8:
			grip(-1,h,r,Vector3(.75,.2,.8),-1.23)
			grip(1,Vector3(.194,1.113,.124)*reach+Vector3(0.046,-0.0079,0.),l,Vector3(-.21,.9,-.2),.84)
		9,19:
			grip(-1,h,r,right if id==9 else Vector3(.26,-.53,.81),-.82)
			grip(1,head+direction*Vector3((0.122 if id==9 else 0.122),.238,.166),Vector3(1.1,-.68,.22),Vector3(-.52,.62,-.54),1.1)
		10:
			grip(-1,Vector3(.088,.88,.205)*reach,r,Vector3(.57,-.77,.2),-.78)
			grip(1,Vector3(.052,.873,.239)*reach,l,Vector3(-.53,-.68,.17),1.05)
		11:
			grip(-1,Vector3(-.214,.894,.249)*reach+Vector3(0.0363,0.035,0.),r,Vector3(-.19,-.46,.92),-.81)
			grip(1,h,Vector3(1.,-1.,-.47),Vector3(.93,.05,.22),-1.28)
		12:
			grip(-1,h,r,right,-.79)
			grip(1,Vector3(.182,.82,.127)*reach+Vector3(0.0313,0.0295,0.),l,Vector3(-.2,-1.,-.62))
		13:
			grip(-1,h,r,Vector3(.15,1.,.0),-.34)
			grip(1,Vector3(.478,1.29,.108)*reach+Vector3(-0.046,0.048,0.),l,Vector3(.94,.72,.26),-1.79)
		14:
			grip(-1,item*Vector3(-.112,-.046,.026),r,Vector3(.59,.87,.0),-.95)
			grip(1,item*Vector3(.112,-.046,.026),l,Vector3(-.6,.77,.1),1.13)
		15:
			grip(-1,item*Vector3(-.048,0,.026),r,right,-.82)
			grip(1,item*Vector3(.048,0,.026),l,left,1.05)
		16:
			grip(-1,Vector3(-.277,.792,.084)*reach+Vector3(-0.0007,-0.0348,0.),r,Vector3(-.3,-1.,.25),-.5)
			grip(1,h,l,Vector3(-.16,-.71,.7),.94)
		17:
			grip(-1,h,r,Vector3(.22,-.86,.19),-1.62)
			grip(1,Vector3(.323,.829,.164)*reach+Vector3(-0.0232,-0.048,0.),l,Vector3(-.36,-.81,.14),.41)
		18:
			grip(-1,Vector3(-.161,.823,.151)*reach+Vector3(0.046,0.048,0.),r,Vector3(.38,-.88,-.08),-.7)
			grip(1,h,l,Vector3(-.23,-.76,.11),.88)
		20:
			grip(-1,Vector3(-.431,1.373,.176)+Vector3(0.0294,0.035,0.),Vector3(-.8,-1.,-.18),Vector3(-.93,.415,.08),-2.46)
			grip(1,Vector3(.149,1.268,.189)+Vector3(0.0099,0.0151,0.),l,Vector3(-.26,.97,-.23),.51)
		22:
			grip(-1,Vector3(-.115,1.017,.125),r,Vector3(.51,-.89,-.42),-.55)
			grip(1,head+direction*Vector3(0.2464,.209,.112),Vector3(1.,-.61,.18),Vector3(-.9,.33,-.43),-.95)
