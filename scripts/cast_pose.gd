extends RefCounted
## Poses for the turntable. The simulation owns the very same suits, heads,
## hands and skeletons. Only the turntable pins the hands to the display props.
const Figure=preload("res://scripts/cast_rig.gd")
# Rows follow the three gallery pages in display order: team, visitors,
# then seasonal outfits. Distances are metres in portrait space.
# Head yaw, pitch, roll, hip turn, spine lean (degrees).
const LOOK:=[
	[27.329,7.596,-17.92,19.18,-2.136], # Orchard
	[19.9,-9.14,8.744,13.65,3.71], # Porter
	[17.411,-2.5,12.68,30.6,2.02], # Seller
	[31.165,-11.4,8.68,32.35,2.23], # Driver
	[25.715,8.85,-3.32,17.88,-5.87], # Florist
	[28.46,-6.78,10.68,32.4,2.72], # Preserves
	[16.559,-11.564,10.68,22.08,-1.49], # Mead
	[38.315,-7.37,10.68,26.155,-4.03], # Perfume
	[27.055,-1.28,12.392,13.395,2.2], # Regular
	[19.825,-6.19,10.68,15.365,-5.58], # Post
	[30.075,-4.17,9.68,31.885,-4.86], # Noble
	[30.46,-13.28,14.18,24.92,5.13], # Chef
	[18.705,-6.26,10.48,26.35,1.72], # Gardener
	[28.225,-9.28,16.68,16.96,-1.28], # Rain
	[22.345,-2.07,5.32,24.055,4.94], # Botanist
	[13.99,-16.28,7.16,36.35,-10.93], # Daisies
	[21.355,-6.28,11.68,17.365,-5.72], # Shopper
	[27.29,-10.086,10.648,33.485,-1.72], # Sailor
	[17.244,-9.42,9.68,26.35,-4.66], # Cyclist
	[20,-12.18,13.68,16.695,6.72], # Collector
	[31.5,10.15,-15.35,-21.5,-6.9], # Sakura
	[16.189,-3.38,-4.12,26.83,-2.86], # Honey
	[31.109,-4.32,11.38,29.235,3.72], # Marine
]
# Body width and depth, hip drop, spine x/y and total height.
const FRAME:=[
	[1.1113,1.0424,-0.0705,0,-0.0336,1], # Orchard
	[1.1092,1.0416,-0.0242,-0.0449,0,1], # Porter
	[1.0389,1.0148,-0.0189,-0.004,-0.0336,1], # Seller
	[1.1554,1.0592,-0.024,-0.0117,-0.0336,1], # Driver
	[1.052,1.0198,-0.0557,-0.0246,-0.0336,1], # Florist
	[0.9527,0.982,-0.0419,-0.0136,-0.0336,1], # Preserves
	[1.0598,1.0228,-0.0338,0.011,-0.0157,1], # Mead
	[1.0115,1.0044,-0.0125,-0.037,-0.0157,1], # Perfume
	[1.0462,1.0176,-0.0292,0.0066,-0.0146,1], # Regular
	[1.1176,1.0448,-0.0125,-0.0356,0.0083,1], # Post
	[0.9842,0.994,-0.0582,-0.0139,-0.0336,1], # Noble
	[1,1,-0.02,0,0.0034,1], # Chef
	[1.0399,1.0152,-0.0288,0.0134,0.0039,1], # Gardener
	[1.1554,1.0592,-0.0223,0.0172,-0.0132,1], # Rain
	[1.1265,1.0482,-0.0181,-0.0246,-0.0336,1], # Botanist
	[0.959,0.9844,-0.0595,-0.0455,-0.0336,1], # Daisies
	[1.0945,1.036,-0.0125,0.0268,-0.0336,1], # Shopper
	[1.0457,1.0174,-0.0181,0,0,1], # Sailor
	[1.032,1.0122,-0.0595,0.0147,-0.0336,1], # Cyclist
	[1.1554,1.0592,-0.0217,0.0088,-0.0179,1], # Collector
	[1.064,1.017,-0.0295,0.0062,-0.0163,1], # Sakura
	[1.185,1.043,-0.0327,0,-0.0135,1], # Honey
	[1.069,1.0324,-0.0325,-0.0156,-0.0099,1], # Marine
]
# Head offset x/y, scale, width and depth.
const PROFILE:=[
	[-0.0261,-0.0144,1.0897,1.0626,1.0318], # Orchard
	[0.0205,0,1.0364,0.9366,0.9678], # Porter
	[-0.0261,-0.0144,1.0774,1.0683,1.0347], # Seller
	[0.0066,0.0013,1.0611,0.9875,0.9936], # Driver
	[-0.0261,-0.0083,1.0445,1.0772,1.0392], # Florist
	[-0.0219,-0.0083,0.9714,1.0229,1.0116], # Preserves
	[-0.0231,-0.0142,0.949,1,1], # Mead
	[-0.0229,-0.0144,1.0774,1.0062,1.0031], # Perfume
	[0.0145,-0.0151,1.0676,1.0814,1.0414], # Regular
	[-0.0178,-0.0142,1.0611,0.9771,0.9884], # Post
	[-0.0304,-0.0144,1.0774,1.0814,1.0414], # Noble
	[0.0127,-0.0083,0.9626,0.946,0.9726], # Chef
	[-0.0066,0.0015,0.9815,0.978,0.9888], # Gardener
	[0.0127,-0.0151,1.0595,1.0683,1.0347], # Rain
	[-0.0092,0.0005,1.0774,0.9317,0.9653], # Botanist
	[-0.0083,-0.0151,1.0611,0.936,0.9675], # Daisies
	[0.0043,-0.0151,1.0592,1.0573,1.0291], # Shopper
	[0.003,-0.0112,0.9226,1.0604,1.0307], # Sailor
	[-0.0355,-0.0142,1.0439,1.0579,1.0294], # Cyclist
	[-0.0191,-0.0151,0.9226,1.0491,1.025], # Collector
	[-0.0071,0.023,1.006,1.042,1.02], # Sakura
	[-0.0061,0.0144,1.0441,1.02,1.02], # Honey
	[0.0185,0.0192,.9946,1.0374,1.0214], # Marine
]
# Roll and pitch at the hatband (radians), brim width and depth.
const HAT:=[
	[0.3015,-0.2054,1.2045,1.0913], # Orchard
	[-0.0527,-0.0823,0.9002,0.9554], # Porter
	[0,0,1,1], # Seller
	[0,-0.1321,0.9655,0.9846], # Driver
	[0,0,1,1], # Florist
	[0,0,1,1], # Preserves
	[-0.0401,-0.1706,1.1065,1.0476], # Mead
	[0,0,1,1], # Perfume
	[0.0422,-0.0423,0.9775,0.9899], # Regular
	[0,-0.108,0.871,0.9424], # Post
	[0,0,1,1], # Noble
	[0.1182,-0.1344,1.0742,1.0332], # Chef
	[0,0,1,1], # Gardener
	[0,0,1,1], # Rain
	[0,0,1,1], # Botanist
	[0.1593,-0.151,1.0075,1.0033], # Daisies
	[0,0,1,1], # Shopper
	[0.1076,-0.0634,0.841,0.929], # Sailor
	[0,0,1,1], # Cyclist
	[0.0928,-0.1344,0.9145,0.9618], # Collector
	[-.078,-.127,1.087,1.067], # Sakura
	[-0.0037,-0.1582,1.085,1.0492], # Honey
	[-0.0458,-0.1416,1.058,1.0217], # Marine
]
# Left/right ankle x, depth, lift. Two toe angles (degrees), lifted foot pitch (radians).
const STEP:=[
	[-0.2708,0.113,0.044,0.1052,-0.177,0,-11.13,44.47,-0.5792], # Orchard
	[-0.3704,0.08,0,0.0992,-0.112,0,-2.16,65.07,0], # Porter
	[-0.3153,0.089,0,0.0517,-0.0859,0,-17.5,49.7,0], # Seller
	[-0.205,0.11,0,0.1826,-0.098,0,-4.13,53.69,0], # Driver
	[-0.2573,0.091,0,0.0599,-0.0956,0,-0.74,39.83,0], # Florist
	[-0.2264,0.091,0,0.0509,-0.102,0,-0.1,24.59,0], # Preserves
	[-0.2661,0.1596,0,0.126,-0.1036,0,-2.05,45.25,0], # Mead
	[-0.2119,0.087,0,0.0111,-0.1059,0,42.14,38.19,0], # Perfume
	[-0.0941,0.064,0,0.0578,-0.1062,0,3.79,42.88,0], # Regular
	[-0.2002,0.1356,.006,0.0668,-0.092,0,-15.97,54.06,0], # Post
	[-0.103,0.056,0,0.1154,-0.0399,0,8.26,48.8,0], # Noble
	[-0.207,0.1141,0,0.0933,-0.1295,0,-3.13,55.8,0], # Chef
	[-0.2611,0.1403,0,0.0417,-0.0049,0,-13.01,32.75,0], # Gardener
	[-0.2671,0.117,0,0.0355,0.0407,0,-10.8,37.35,0], # Rain
	[-0.1383,0.101,0,0.1048,-0.1425,0,1.47,53.94,0], # Botanist
	[-0.2349,0.162,0,0.0469,-0.11,0,18.79,23.11,0], # Daisies
	[-0.0474,0.0867,0,0.1571,-0.1113,0,10.5,48.56,0], # Shopper
	[-0.2088,0.091,0,0.1473,-0.1826,0,4.07,49.26,0], # Sailor
	[-0.2554,0.089,0,0.0686,-0.1365,0,-2.34,36.65,0], # Cyclist
	[-0.1778,0.1401,0,0.0518,-0.107,0,-9.8,43.6,0], # Collector
	[-.163,.372,.042,.138,-.308,0,-23.,23.,-.585], # Sakura
	[-0.1644,0.0848,0,0.1214,-0.0372,0,-2.2,22.65,0], # Honey
	[-0.187,-0.2071,0.1036,0.0121,0.162,0,30.766,47.048,0.9518], # Marine
]
# Paired knee directions (hero uses lateral distances), lateral knee offsets, shoe scales, knee lift.
const STANCE:=[
	[0.306,-0.4275,0.0895,-0.0797,1.1277,0.8723,0,0], # Orchard
	[0.225,0.0045,0.057,-0.0775,1.0034,1.0832,0,0], # Porter
	[0.216,0.009,0.0224,0.0009,0.8421,1.0034,0,0], # Seller
	[0.027,-0.4275,0.0529,-0.0195,0.9446,1.0454,0,0], # Driver
	[0.1958,-0.0765,0.0775,-0.0485,0.9924,1.0882,0,0], # Florist
	[0.1778,-0.4275,0.0655,-0.0158,1.058,1.084,0,0], # Preserves
	[0.2048,-0.2363,0.0422,-0.0504,0.9555,1.1722,0,0], # Mead
	[0.2453,0.1665,0.0813,0.028,0.795,0.8471,0,0], # Perfume
	[-0.2475,-0.1283,0.0347,-0.0501,1.042,0.9168,0,0], # Regular
	[0.4342,-0.1395,0.0583,-0.0725,0.9101,1.1394,0,0], # Post
	[0,0,0,0,0.9378,0.8211,0,0], # Noble
	[0.1305,-0.1845,0.0365,-0.0668,0.9084,1.0605,0,0], # Chef
	[0.252,-0.3982,0.0054,-0.0435,1.1991,1.1294,0,0], # Gardener
	[-0.1845,-0.4275,0.0274,-0.0372,1.0395,1.0487,0,0], # Rain
	[0.2677,-0.207,0.0384,-0.0255,1.0697,1.1495,0,0], # Botanist
	[-0.3645,-0.1958,-0.0284,-0.0614,1.1176,1.1277,0,0], # Daisies
	[0.054,-0.0158,0.0646,0.0526,1.1596,0.837,0,0], # Shopper
	[0.252,-0.4275,0.028,-0.0246,1.0084,1.0571,0,0], # Sailor
	[-0.072,-0.4838,0.0312,-0.0529,1.026,1.1714,0,0], # Cyclist
	[0.2295,-0.0855,0.0599,-0.0353,1.0361,1.1277,0,0], # Collector
	[0.0111,-0.0199,0,0,1.1029,1.0761,-0.0157,0.0473], # Sakura
	[-0.0137,0,0,0,1.0588,1,0.0029,-0.0456], # Honey
	[0.0084,-0.0699,0,0,1.1277,1.0773,-0.0029,-0.0103], # Marine
]
# Grip origin, XYZ rotations (degrees), size, width, height and swivel (rad). Both hands
# are driven by this same transform on two-handed objects.
const PROPS:=[
	[-0.319,1.2216,0.181,0,12,-1.295,1.1272,0.8611,1.0801,-0.2102], # Orchard
	[0.112,0.84,0.298,-3,23,-3.42,1.1451,1.0176,1.1366,-0.1154], # Porter
	[0.255,1.1142,0.205,1,23,-5.06,0.9698,1,1,0], # Seller
	[0.444,1.2086,0.201,11,19,3.58,1.0769,0.9743,1.0093,0.1154], # Driver
	[0.3273,0.9698,0.243,-19,19,-4.79,1.2262,0.831,1.0257,0], # Florist
	[0.1993,1.1764,0.308,-1,12,3.115,1.1983,1,1,-0.0012], # Preserves
	[0.277,1.119,0.315,-6,21,19.41,1.2188,1.0426,1.093,-0.0122], # Mead
	[0.2826,1.4567,0.211,5,10,11.35,1.0733,1,1,0], # Perfume
	[-0.2511,1.0381,0.236,0,13,5.02,1.0634,1,1,0], # Regular
	[0.1728,0.9872,0.234,-11,11,17.135,1.1682,1.0669,1.1916,0.1762], # Post
	[0,0,0,0,0,0,1,1,1,0], # Noble
	[0.4793,1.2657,0.155,-2,10,1.1,0.9682,0.8942,0.9206,-0.0061], # Chef
	[-0.201,1.0223,0.362,1,10,6.125,1.0919,1,1,-0.0036], # Gardener
	[-0.113,1.1423,0.174,9,2,2.45,1.0175,0.981,0.9485,-0.0462], # Rain
	[0.205,1.1052,0.234,-7,-19,-4.11,1.1082,0.9508,0.9521,0], # Botanist
	[0.1384,0.9704,0.233,-1,12,2.94,1.1483,1.1176,1.0694,-0.2065], # Daisies
	[0.2319,0.8543,0.275,0,21,-4.71,0.9954,0.9721,0.8942,0], # Shopper
	[-0.3303,0.778,0.244,0,24,-1.21,0.8691,0.9596,1.0343,-0.1008], # Sailor
	[0.2085,0.8741,0.257,2,10,-7.47,0.8934,1,1,-0.0049], # Cyclist
	[-0.144,0.838,0.183,0,0,0,1,1,1,0], # Collector
	[0,0,0,0,0,0,1,1,1,0], # Sakura
	[0.16,1.13,0.239,-4,23,3.99,0.9729,0.9838,0.9395,0], # Honey
	[0,0,0,0,0,0,1,1,1,0], # Marine
]
# Paired elbow landmarks. Depth carries the forearm toward the lens
# even when the wrist and elbow align in the drawing.
const ELBOW:=[
	[-0.3654,1.064,0.086,0.2214,0.972,0.041], # Orchard
	[-0.3607,0.9537,0.164,0.3141,0.9878,0.061], # Porter
	[-0.1597,0.9655,0.22,0.2342,0.9347,0.075], # Seller
	[-0.383,1.0108,0.024,0.352,0.9425,0.028], # Driver
	[-0.1006,0.9755,0.179,0.1943,0.8387,0.062], # Florist
	[-0.1575,0.9095,0.242,0.2542,1.0143,0.079], # Preserves
	[-0.3202,0.928,0.167,0.3277,0.9358,0.072], # Mead
	[-0.1834,0.9982,0.133,0.36,1.11,0.102], # Perfume
	[-0.235,0.9045,0.1,0.2886,1.0255,0.029], # Regular
	[-0.2541,0.935,0.141,0.4129,1.3575,0.082], # Post
	[-0.1976,1.07,0.141,0.2836,1.0442,0.04], # Noble
	[-0.4188,1.091,0.098,0.3771,0.9998,0.051], # Chef
	[-0.2261,1.04,0.072,0.2598,0.9813,-0.039], # Gardener
	[-0.2157,0.8952,0.1,0.2644,1.025,-0.02], # Rain
	[-0.1445,0.9942,0.123,0.2065,0.9495,0.058], # Botanist
	[-0.1259,0.892,0.131,0.1849,0.8903,0.054], # Daisies
	[-0.1266,0.9785,0.032,0.1904,0.9705,0.126], # Shopper
	[-0.32,1.0675,0.067,0.389,0.932,0.103], # Sailor
	[-0.3018,1.0525,0.04,0.3445,1.034,0.025], # Cyclist
	[-0.2904,1.0135,0.136,0.3308,1.304,0.087], # Collector
	[-0.2696,1.1442,0.044,0.2364,1.067,0.137], # Sakura
	[-0.2087,1.031,0.171,0.398,1.082,-0.101], # Honey
	[-0.2938,1.1225,0.046,0.3651,1.364,0.004], # Marine
]
# Paired upper leg, calf, upper sleeve and lower sleeve cross-sections.
const VOLUME:=[
	[1.1414,1.1414,0.9758,0.8939,0.9035,0.969,1.0981,0.8958], # Orchard
	[0.9839,1.1414,1,1.0203,1.0086,1,1.1653,1.1653], # Porter
	[1,1,1,1,1.0166,1.059,1,1.0045], # Seller
	[1.1376,1.1104,0.9649,0.9516,1,0.9006,0.9102,1.1223], # Driver
	[1.1414,1.1234,1.0125,1.0382,0.9338,1.0806,1,1], # Florist
	[1,1,1.1778,1.1443,1,1.1577,1,0.8898], # Preserves
	[1.1104,1.1166,0.9314,0.9126,1.0281,1.1505,1,0.9804], # Mead
	[1,1,1.0328,1.1498,1.0209,0.9122,1.0559,0.9615], # Perfume
	[1,1,1.0788,1.1778,0.9957,0.9345,1.0211,1.0279], # Regular
	[0.9628,1.1004,0.9126,0.9033,0.9136,0.9208,0.9894,0.8558], # Post
	[1,1,1,1,1.0648,0.9273,1.0015,1.117], # Noble
	[1.1414,1.1209,1.0686,1.0187,1.0929,0.8956,0.8701,0.9336], # Chef
	[0.9634,1.0081,1,1,1,1.0137,1.0506,0.88], # Gardener
	[0.9764,0.8611,0.9103,1.0172,1.0216,1.0137,1,0.9962], # Rain
	[1.0856,1.0868,0.8721,0.8448,1,1.0425,1,1], # Botanist
	[1.0955,1.0583,1.0632,1.007,1.0504,1.1138,1,0.994], # Daisies
	[1,1,1,1.1115,0.9143,0.987,1.111,1.0891], # Shopper
	[1.1414,1.1414,1.0421,1.0546,1.0648,0.9122,0.9517,0.9902], # Sailor
	[1.0236,1.0155,0.9665,1.0047,1.1102,0.8985,0.8845,1.0921], # Cyclist
	[0.9107,1.0322,1.0655,1.0632,1.0288,0.8848,0.9774,0.8777], # Collector
	[1.0961,.978,1.0374,1,1.0748,1,1.,1], # Sakura
	[1.0756,1.0756,1.0078,0.9516,1,0.9892,1.0377,1], # Honey
	[1.0872,1.0794,1.1685,1.0866,1.06,1.0652,1,.9958], # Marine
]

var sk:Skeleton3D
var actor
var base:Node3D
var rig:Transform3D
var tall:float
var hero:bool
var parcel_arm:=false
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
	worker.scale*=Vector3(frame[0],frame[5],frame[1])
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
	if id!=19:item.basis=item.basis.rotated(Vector3.UP,p[9])
	if id==19:
		item.origin=Vector3(-.158,.838*ratio,.273)
		item.basis=Basis(Vector3(.99,0,.0),Vector3(.078,1.,-.119),Vector3(0,0,1.)).scaled(Vector3.ONE*ratio)
	if id in [0,1,3,4,6,9,11,13,14,15,16,17,21]:
		item.basis=item.basis*Basis.from_scale(Vector3(p[7],p[8],1.))
	objects()
	hands()
	sk.force_update_all_bone_transforms()

func objects()->void:
	const Props=preload("res://scripts/cast_props.gd")
	if id==20:
		var petal:=preload("res://scripts/procedural_meshes.gd").new()
		petal.shape("round",Vector3(-.36,1.527,.147),Vector3(.105,.035,.053),Color("#ffb0bc"),Vector3(.71,.12,.438))
		petal.shape("round",Vector3(-.364,1.521,.153),Vector3(.091,.018,.036),Color("#f68c9d"),Vector3(.39,.17,.48))
		var fall:=MeshInstance3D.new()
		fall.position=Vector3(-.031,.022,0.)
		fall.mesh=petal.finish()
		base.add_child(fall)
	if id==21:
		base.get_child(1).position+=Vector3(-0.0658,0.0611,0.)
	if hero and id!=21:
		var basket:=base.find_child("PackMount",true,false) as Node3D
		basket.position+=Vector3(.017,.029,.0) if id==20 else Vector3(0.0475,-0.0107,.0)
		return
	prop=Props.make(6 if id==21 else id)
	base.add_child(prop)
	prop.transform=item
	if id==0:
		var secateurs:=Props.extra(0)
		base.add_child(secateurs)
		secateurs.position=Vector3(0.353,1.1761*tall,.246)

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
			20:knee=Vector3(-.068,.529,.204) if side==-1 else Vector3(.048,.449,-.094)
			21:knee=Vector3(.142*side,.508,.038)
			22:knee=Vector3(-.089,.455,.196) if side==-1 else Vector3(.204,.558,-.018)
		var upper:="upperleg"+f
		var shin:="lowerleg"+f
		knee.x+=stance[0 if side==-1 else 1]
		knee.y+=stance[6 if side<0 else 7]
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

func grip(side:int,p:Vector3,pole:Vector3,palm:=Vector3.ZERO,turn:=.0,dorsal:=Vector3.ZERO,span:=1.,fold:=.0,thumb:=.0)->void:
	var f:=".l" if side==1 else ".r"
	var lower:="lowerarm"+f
	var tip:="hand"+f
	var goal:=rig.affine_inverse()*p
	var start:=pos("upperarm"+f)
	var finger:=palm if palm.length_squared()>.01 else p-rig*start
	var toward:=(rig.basis.inverse()*finger).normalized()
	var offset:=.074 if hero else .0
	var direction_in_bind:=Vector3(.32*side,-.947,.0) if hero else Vector3.RIGHT*side
	var k:=0 if side==-1 else 3
	var marks:Array=ELBOW[id]
	var hinge:=rig.affine_inverse()*Vector3(marks[k],marks[k+1]*tall,marks[k+2])
	if parcel_arm:
		# A hat-tip, open book or wave may start with a raised elbow.
		# On receiving the order, drop that elbow alongside the ribs.
		var shoulder:=rig*start
		var lateral:=maxf(absf(shoulder.x)+.048,absf(p.x)*.91)
		hinge=rig.affine_inverse()*Vector3(side*lateral,shoulder.y-.288*tall,.068)
	# Set the bend in 3D. A forearm can move toward the lens even
	# when the wrist and elbow align in the illustration.
	var arm:="upperarm"+f
	var end:=goal-toward*offset

	var size:=.238 if not hero else .225
	var reach:=rig.basis*(hinge-start)
	var elbow:=start+rig.basis.inverse()*(reach.normalized()*clampf(reach.length(),size*.75,size*1.27))
	hinge=hinge.lerp(elbow,.79)
	var mid:=start.lerp(end,.46)
	var delta:=hinge-mid
	if delta.length_squared()<.003:hinge+=pole*.04
	if not hero:
		# Allow the shoulder on the unloaded side to settle below the collar.
		var broad:=id in [1,5,6,11,17]
		start.x+=side*(.033 if broad else .009)
		start.y-=(.024 if broad else .014)*(1.-smoothstep(-.105,.075,hinge.y-start.y))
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
	if hero:
		# Orient the back of a hand by the object touching its palm.
		# Keep the normal orthogonal to the line of the long finger.
		var back:=Vector3.ZERO
		if id==20 and side==1:back=Vector3(.10,.09,1.)
		elif id==22 and side==1:back=Vector3(.03,.13,.98)
		elif id==22 and side==-1:back=Vector3(-.65,.132,1.)
		elif id==21:back=item.basis*Vector3(.448*side,.03,.91)
		if not back.is_zero_approx():
			var posed:=(rig.basis.inverse()*back).slide(toward).normalized()
			var presented:=(wrist*Vector3(.947*side,.32,0.)).slide(toward).normalized()
			var roll:=presented.signed_angle_to(posed,toward)
			wrist=Basis(toward,roll)*wrist
	if hero:
		# The forearm turns with the hand. Carry axial rotation down to
		# the elbow so the skin does not collapse across the wrist seam.
		var forearm:=(end-hinge).normalized()
		var base_axis:=(rest(tip)-rest(lower)).normalized()
		var knuckle_back:=Vector3(.947*side,.32,0.)
		var current:=(rot*knuckle_back).slide(forearm).normalized()
		var local_arm:=(wrist*base_axis).normalized()
		var next:=Basis(Quaternion(local_arm,forearm))*wrist
		var preferred:=(next*knuckle_back).slide(forearm).normalized()
		var roll:=current.signed_angle_to(preferred,forearm)
		bone(lower,hinge,Basis(forearm,roll*.66)*rot)
	bone(tip,end,wrist)
	if not hero:
		preload("res://scripts/cast_grip.gd").pose(sk,actor.suit.skin,side,rig,wrist,finger,dorsal,span,fold,thumb)

func segment(n:String,child:String,origin:Vector3,target:Vector3)->Basis:
	var span:=rest(child)-rest(n)
	var axis:=span.normalized()
	var length:=clampf((target-origin).length()/span.length(),.45,2.2) if n.begins_with("lowerarm") else clampf((target-origin).length()/span.length(),.55,1.58)
	var rotation:=Basis(Quaternion(axis,(target-origin).normalized()))
	if not hero and n.begins_with("lowerarm"):
		# Use the orientation inherited from the shoulder to resolve roll.
		# Independent shortest arcs can differ by a half turn at the elbow.
		var parent:=sk.get_bone_parent(sk.find_bone(n))
		var roll:=sk.get_bone_global_pose(parent).basis*sk.get_bone_global_rest(parent).basis.inverse()
		rotation=Basis(Quaternion(roll*axis,(target-origin).normalized()))*roll
	bone(n,origin,rotation)
	# Separate seam length from sleeve circumference. The pose has its
	# own inverse binds, leaving all shared locomotion clips untouched.
	# Keep each sleeve or trouser leg round as the seam stretches.
	var k:=0 if n.ends_with(".r") else 1
	var radius:float=1.
	if n.begins_with("upperleg"):radius=VOLUME[id][0+k]
	if n.begins_with("lowerleg"):radius=VOLUME[id][2+k]
	if n.begins_with("upperarm"):radius=VOLUME[id][4+k]
	if n.begins_with("lowerarm"):radius=VOLUME[id][6+k]
	var stretch:=Basis.from_scale(Vector3.ONE*radius)
	for i in 3:stretch[i]+=axis*axis[i]*(length-radius)
	var pivot:=rest(n)
	var j:=sk.find_bone(n)
	var skin:Skin=actor.suit.skin
	skin.set_bind_pose(j,skin.get_bind_pose(j)*Transform3D(stretch,pivot-stretch*pivot))
	return rotation

# The contact point is the ridge of the knuckles. The next two axes give
# finger direction and the back of the hand. Curl and thumb opposition
# are authored separately for a flat letter, a round handle and a jar.
func hold(side:int,contact:Vector3,fingers:Vector3,back:Vector3,curl:float,thumb:float,space:=Transform3D.IDENTITY)->void:
	var direction_world:Vector3=(space.basis*fingers).normalized()
	var back_world:Vector3=(space.basis*back).normalized()
	var width:float=[.66,.84,.69,.746,.651,.752,.803,.664,.687,.713,.663,.825,.757,.635,.743,.551,.686,.834,.671,.735][id]
	var centre:Vector3=space*contact+back_world*(.012*width)
	var wrist:=centre-direction_world*.058*width
	grip(side,wrist,Vector3(side,-1.,0.),direction_world,.0,back_world,width,curl,thumb)

# Apply the same handle contact in the portrait and in motion. The
# opposite arm still swings with the walking clip on the market path.
func carry_handle(side:int)->void:
	# Fingers cross the crown of the handle before curving underneath.
	var ridge:Vector3
	match id:
		0:ridge=Vector3(.001,.023,.012)
		8:ridge=Vector3(0,.034,.025)
		16:ridge=Vector3(0,.018,.032)
		17:ridge=Vector3(0,.031,.049)
		19:ridge=Vector3(-.007,.035,.038)
	var pitch:=.57 if id==17 else .46
	if id==0:
		# Carry the handle on the curled fingers, wrist behind its crown.
		hold(side,ridge,Vector3(.17,.22,1.),Vector3(.13,1.,-.21),1.65,.43,item)
	else:
		# The tote rides higher than the other handles. Its owner's
		# forearm rises, so send the fingers over the handle first.
		var sweep:=-.08*side
		if id==8:
			pitch=-.11
			sweep=-.11
		elif id==19:sweep=.27
		hold(side,ridge,Vector3(sweep,-pitch,1.),Vector3(0,1.,pitch),2.33 if id==8 else 1.97,.83 if id==19 else .28,item)

func hands()->void:
	var down:=Vector3.DOWN
	var front:=Vector3.BACK
	var height:=Vector3(1.,tall,1.)
	match id:
		0,8,16,17,19:
			var side:=1 if id==16 else -1
			carry_handle(side)
			match id:
				0:hold(1,Vector3(.358,1.16,.295)*height,Vector3(-.43,.57,.79),Vector3(.84,.01,.46),1.59,.46)
				8:hold(1,Vector3(.187,1.204,.244)*height,Vector3(-.63,.69,.32),Vector3(.11,.08,1.),.86,.42)
				16:hold(-1,Vector3(-.251,.751,.12)*height,Vector3(-.37,-.95,.19),Vector3(-.89,.11,.58),.45,.21)
				17:hold(1,Vector3(.249,.797,.289)*height,Vector3(-.49,-.82,.313),Vector3(.46,.0,.97),.99,.43)
				19:brim()
		1:
			# Cup the lower corners while the wrists follow the forearms.
			hold(-1,Vector3(-.319,-.096,.169),Vector3(.41,-.27,.77),Vector3(-.81,-.27,.34),1.14,.42,item)
			hold(1,Vector3(.319,-.095,.161),Vector3(-.23,-.32,.94),Vector3(.91,-.21,.16),1.37,.56,item)
		2:
			hold(-1,Vector3(-.066,-.086,.081),Vector3(.91,.18,.43),Vector3(-.27,-.52,.83),.61,.02,item)
			hold(1,Vector3(.126,-.063,.044),Vector3(-.18,.58,.84),Vector3(.88,-.25,.27),.97,.16,item)
		3:
			hold(-1,Vector3(-.166,.89,.169)*height,Vector3(.85,-.13,.37),Vector3(-.48,.04,.89),1.67,.82)
			hold(1,Vector3(.026,.01,.035),Vector3(-.48,.84,.21),Vector3(.38,.07,.87),.69,.11,item)
		4:
			hold(-1,Vector3(-.159,.148,.096),Vector3(.73,.59,.56),Vector3(-.65,.21,.73),.83,.06,item)
			hold(1,Vector3(.034,-.14,.033),Vector3(-.28,-.04,.96),Vector3(.97,.03,.37),1.64,.52,item)
		5:
			# One hand under the jar, one steadying the far side.
			hold(-1,Vector3(-.07,-.105,.108),Vector3(.83,.07,.52),Vector3(-.55,-.59,.78),.56,.127,item)
			hold(1,Vector3(.125,-.034,.093),Vector3(-.39,.28,.85),Vector3(.78,.02,.56),.88,.12,item)
		6:
			# Brace the lower rail with one glove, the opposite stile with the other.
			hold(-1,Vector3(-.151,-.11,.047),Vector3(.9,-.27,.13),Vector3(-.1,-.06,.92),.43,.04,item)
			hold(1,Vector3(.215,.063,.033),Vector3(-.32,.42,.90),Vector3(.87,.03,.38),1.32,.41,item)
		7:
			hold(-1,Vector3(.111,1.18,.289)*height,Vector3(.70,.72,.01),front,.95,.31)
			hold(1,Vector3(.063,.007,.033),Vector3(.49,.89,.32),Vector3(.88,-.52,.29),1.12,.33,item)
		9:
			hold(-1,Vector3(.003,.012,.024),Vector3(.96,-.16,.33),front,.32,.49,item)
			brim()
		10:
			hold(-1,Vector3(.101,.899,.24)*height,Vector3(.71,-.68,.22),front,.52,.21)
			hold(1,Vector3(.093,.865,.279)*height,Vector3(-.55,-.77,.35),front,.46,.39)
		11:
			hold(-1,Vector3(-.242,.926,.252)*height,Vector3(.81,-.43,.34),Vector3(-.44,.14,.93),1.53,.81)
			hold(1,Vector3(-.055,-.023,.011),Vector3(.66,.09,.75),down,.11,.02,item)
		12:
			hold(-1,Vector3(.015,.002,.006),Vector3(.65,.21,.83),Vector3(-.51,.0,.94),.87,.69,item)
			hold(1,Vector3(.192,.79,.119)*height,Vector3(-.37,-.91,.24),Vector3(.39,.05,.93),.89,.48)
		13:
			hold(-1,Vector3(-.014,.005,.047),Vector3(.73,.632,.351),Vector3(-.37,-.3,.97),1.96,.79,item)
			hold(1,Vector3(.428,1.3,.194)*height,Vector3(.89,.37,.295),Vector3(.24,-.93,-.33),.14,.11)
		14:
			# The far edge of the open book turns away from the torso.
			hold(-1,Vector3(-.17,-.007,.029),Vector3(.79,.36,.56),Vector3(-.52,.08,1.),.68,.64,item)
			hold(1,Vector3(.18,-.045,.009),Vector3(.19,.25,.96),Vector3(.96,.04,.57),1.49,.62,item)
		15:
			# Stagger the palms above and below the same narrow bunch.
			hold(-1,Vector3(-.032,.007,.035),Vector3(.93,.21,.5),Vector3(-.49,.01,.9),1.07,.59,item)
			hold(1,Vector3(.03,-.05,.023),Vector3(-.42,.09,.91),Vector3(.87,.07,.45),1.55,.65,item)
		18:
			hold(-1,Vector3(-.12,.903,.153)*height,Vector3(.83,-.31,.45),front,.69,.39)
			hold(1,Vector3(.082,.045,.14),Vector3(-.19,-.74,.61),front,1.6,.68,item)
		20:
			grip(-1,Vector3(-.44,1.392,.177),Vector3(-.8,-1.,-.18),Vector3(-.97,.316,.145),-2.46)
			grip(1,Vector3(.090,1.243,.167),Vector3(1.19,-1.23,-.45),Vector3(-.96,.21,-.19),.51)
			var skin:Skin=actor.suit.skin
			var pivot:=Vector3(.194,1.203,-.014)
			var roll:=Basis(Quaternion(Vector3.DOWN,Vector3(-.61,-.33,.84).normalized()))
			# Remove the hanging cuff's slant as it rolls toward the camera.
			roll.x-=.31*roll.y
			var sleeve:=Transform3D(roll,pivot-roll*pivot+Vector3(.01,.006,.009))
			skin.set_bind_pose(sk.get_bone_count(),skin.get_bind_pose(sk.find_bone("upperarm.l"))*sleeve)
		21:
			grip(-1,item*Vector3(-.212,-.035,.030),Vector3(-1.19,-1.23,-.45),item.basis*Vector3(.89,-.12,.46),-.81)
			grip(1,item*Vector3(.213,-.005,.027),Vector3(1.19,-1.23,-.45),item.basis*Vector3(-.89,.079,.46),.91)
		22:
			grip(-1,Vector3(-.080,.938,.076),Vector3(-1.19,-1.23,-.45),Vector3(.53,-.665,-.614),-.55)
			grip(1,head+direction*Vector3(.209,.259,.194),Vector3(1.,-.61,.18),Vector3(-.823,.6,-.08),-.95)

func brim()->void:
	if id==9:
		var visor:=head+direction*Vector3(.133,.282,.213)
		hold(1,visor,Vector3(-.76,.81,.07),Vector3(.07,.035,.94),1.42,.51)
	else:
		var edge:=head+direction*Vector3(.15,.275,.185)
		hold(1,edge,Vector3(-.771,.77,.081),Vector3(.082,.012,.94),1.43,.45)
