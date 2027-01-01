extends RefCounted
## Palm and three finger controls on each of the existing wrist joints.
## Bind entries share the hand's animation track. A gallery pose can bend
## the digits without copying the outfit mesh or changing a working hand.
const Cut=preload("res://scripts/cast_cut.gd")
const Finger=preload("res://scripts/finery26.gd")
const BASE:=.787007
const FOLD:=.845
const MID:=.896

static func bindings(sk:Skeleton3D)->Skin:
	var skin:=sk.create_skin_from_rest_transforms()
	for side in [".r",".l"]:
		var joint:=sk.find_bone("hand"+side)
		for j in 3:skin.add_bind(joint,skin.get_bind_pose(joint))
	return skin

static func first(sk:Skeleton3D,side:int)->int:
	return sk.get_bone_count()+(0 if side==-1 else 3)

static func hand(a,sk:Skeleton3D,side:int,skin:Color,id:String,rim:int)->void:
	var glove:=id in ["kettle","queen"]
	var suffix:=".r" if side<0 else ".l"
	var start:int=a.verts.size()
	# Share the last ring of the forearm. The cuff is a separate layer,
	# so it can fold back without cutting off the hand.
	Finger.sleeve(a,side,[[.728,.055,.057],[.749,.053,.054],[.768,.052,.054],[.783,.051,.058],[.804,.047,.067],[.824,.044,.076],[.844,.038,.074],[.857,.022,.063],[.867,.001,.003]],skin)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		var q:=smoothstep(.774,.865,absf(p.x))
		p.y-=.01*q
		p.z+=.004*smoothstep(.767,.821,absf(p.x))
		a.verts[i]=p
		a.colors[i]=skin.darkened(.038+.068*q-.047*a.normals[i].y)
	var digits:int=a.verts.size()
	var base:=Color("#ce4c42") if not glove else skin.darkened(.21)
	var rotation:=Basis(Vector3.BACK,-side*PI*.5)
	for j in 5:
		var root:int=a.verts.size()
		var thumb:=j==4
		var length:float=[.097,.105,.099,.085,.081][j]
		var width:float=[.0196,.0202,.0193,.0168,.0233][j]
		var rows:=[]
		for sample in [[0.,1.11],[.182,1.07],[.385,.979],[.502,1.01],[.681,.922],[.789,.939],[.893,.809],[.97,.45],[1.,.04]]:
			rows.append([sample[0]*length,width*sample[1],width*sample[1]*.964])
		a.form(Vector3.ZERO,rows,skin,8)
		for i in range(root,a.verts.size()):
			var p:Vector3=a.verts[i]
			var t:=p.y/length
			var offset:=Vector3(.831*side,1.097-.0011*j,.055-j*.0364)
			# Separate the knuckles in a gentle arc. Keep their contours
			# readable when the palm curls around a thin basket handle.
			offset.y-=(.012+.004*j)*t*t
			offset.y+=.003*cos((j-1.)*1.14)*sin(t*PI)
			offset.x-=side*.0025*absf(j-1.)*smoothstep(.15,.83,t)
			offset.z+=.0038*(1.5-j)*t
			var bend:=Basis(Vector3.BACK,-side*(.04+(.23+.065*j)*t))
			if thumb:
				offset=Vector3(.777*side,1.096-.057*t,.037+.046*sin(t*PI*.684))
				bend=Basis(Vector3.UP,side*(t-.758))*Basis(Vector3.BACK,-side*(.49+.16*t))
			a.verts[i]=offset+rotation*Vector3(0,p.y,0)+bend*rotation*Vector3(p.x,0,p.z)
			a.normals[i]=bend*rotation*a.normals[i]
			var tint:=.051+.16*(1.-smoothstep(.0,.32,t))+.089*smoothstep(.72,.96,t)
			var crease:=.058*(1.-smoothstep(.016,.099,absf(t-.49)))
			var web:=.085*absf(a.normals[i].z)*(1.-smoothstep(.52,.92,t))
			var nail:=smoothstep(.61,.78,t)*(1.-smoothstep(.92,.99,t))*smoothstep(.41,.96,a.normals[i].y)
			a.colors[i]=skin.lerp(base,tint).darkened(web+crease).lightened(nail*(.047 if glove else .21))
	if not glove:
		# Use the same soft skin response as the forearm. The leather
		# of the fingerless cycling glove keeps its own woven finish.
		for k in range(start,a.verts.size()):
			if id!="biker" or absf(a.verts[k].x)>=.863:
				a.paint(k,Vector2.ZERO,0.,.61)
	if id=="biker":
		for j in range(start,a.verts.size()):
			if absf(a.verts[j].x)<.863:a.colors[j]=Color("#4c362c")
		Finger.sleeve(a,side,[[.727,.002,.003],[.729,.065,.061],[.738,.073,.068],[.76,.075,.071],[.775,.068,.07],[.781,.048,.047]],Color("#503e34"))
	Cut.shape_hand(a,id,start,side)
	a.bind_to(sk,"hand"+suffix)
	var forearm:=sk.find_bone("lowerarm"+suffix)
	var wrist:=sk.find_bone("wrist"+suffix)
	var palm:=sk.find_bone("hand"+suffix)
	for n in 14:
		var b:=(n+1)%14
		a.indices.append_array(PackedInt32Array([rim+n,rim+b,start+n,rim+b,start+b,start+n]))
	for i in range(start,digits):
		var x:=absf(a.verts[i].x)
		var k:=i*4
		var t:=smoothstep(.707,.769,x) if x<=.769 else smoothstep(.769,.815,x)
		a.bone_ids[k]=forearm if x<=.769 else wrist
		a.bone_ids[k+1]=wrist if x<=.769 else palm
		a.weights[k]=1.-t
		a.weights[k+1]=t
	var controls:=first(sk,side)
	# Blend across each hinge instead of pinching an entire finger onto
	# a single hinge. The thumb opposes the other four digits.
	for i in range(digits,digits+360):
		var k:=4*i
		var j:=int((i-digits)/72)
		var x:=absf(a.verts[i].x)
		var next:=controls
		var w:=smoothstep(.834,.866,x)
		if j==4:
			next+=2
			w=smoothstep(.777,.812,x)
		elif x>.878:
			a.bone_ids[k]=controls
			next+=1
			w=smoothstep(.88,.916,x)
		a.bone_ids[k+1]=next
		a.weights[k]=1.-w
		a.weights[k+1]=w

static func at(p:Vector3,r:Basis)->Transform3D:
	return Transform3D(r,p-r*p)

static func pose(sk:Skeleton3D,skin:Skin,side:int,rig:Transform3D,hand_basis:Basis,direction:Vector3,dorsal:Vector3,span:float,fold:float,opposition:float)->void:
	var suffix:=".r" if side<0 else ".l"
	var j:=sk.find_bone("hand"+suffix)
	var centre:=sk.get_bone_global_rest(j).origin
	var f:=direction.normalized()
	var n:=dorsal.slide(f).normalized()
	var local:=Basis(f*side,n,side*f.cross(n))
	var control:=first(sk,side)
	var fixed:=skin.get_bind_pose(j)*at(centre,hand_basis.inverse()*rig.basis.inverse()*local.scaled(Vector3.ONE*span))
	skin.set_bind_pose(j,fixed)
	# Roll the existing wrist joint halfway to the posed palm, around
	# their common pivot. Interpolating directly across a half turn would
	# collapse the ring of vertices at the base of a raised hand.
	var forearm:=sk.find_bone("lowerarm"+suffix)
	var wrist:=sk.find_bone("wrist"+suffix)
	var lower:=sk.get_bone_global_pose(forearm)*skin.get_bind_pose(forearm)
	var palm:=sk.get_bone_global_pose(j)*fixed
	var a:=lower.basis.get_rotation_quaternion()
	var b:=palm.basis.get_rotation_quaternion()
	var size:=lower.basis.get_scale().lerp(palm.basis.get_scale(),.5)
	var roll:=Basis(a.slerp(b,.5))*Basis.from_scale(size*Vector3(1.,1.055,1.055))
	var bridge:=Transform3D(roll,palm*centre-roll*centre)
	skin.set_bind_pose(wrist,sk.get_bone_global_pose(wrist).affine_inverse()*bridge)
	var bend:=at(centre+Vector3((FOLD-BASE)*side,-.012,0.),Basis(Vector3.BACK,-side*fold*.57))
	var tip:=at(centre+Vector3((MID-BASE)*side,-.015,0.),Basis(Vector3.BACK,-side*fold*.43))
	skin.set_bind_pose(control,fixed*bend)
	skin.set_bind_pose(control+1,fixed*bend*tip)
	# The thumb rolls towards the index as the grip closes.
	var thumb:=Basis(Vector3.RIGHT,-opposition*.37)*Basis(Vector3.UP,side*opposition*.36)*Basis(Vector3.BACK,-side*opposition*.54)
	skin.set_bind_pose(control+2,fixed*at(centre+Vector3(0,-.013,.044),thumb))
