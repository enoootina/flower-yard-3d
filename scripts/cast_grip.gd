extends RefCounted
## Palm and three finger controls on each of the existing wrist joints.
## Bind entries share the hand's animation track. A gallery pose can bend
## the digits without copying the outfit mesh or changing a working hand.
const Cut=preload("res://scripts/cast_cut.gd")
const Finger=preload("res://scripts/finery26.gd")
const BASE:=.787007
const FOLD:=.845
const MID:=.887

static func bindings(sk:Skeleton3D)->Skin:
	var skin:=sk.create_skin_from_rest_transforms()
	for side in [".r",".l"]:
		var joint:=sk.find_bone("hand"+side)
		for j in 3:skin.add_bind(joint,skin.get_bind_pose(joint))
	return skin

static func first(sk:Skeleton3D,side:int)->int:
	return sk.get_bone_count()+(0 if side==-1 else 3)

# The five rays have separate starting positions, tip lengths, fans and flexion.
# Coordinates advance along the forearm, then towards the back of the hand
# and the index-finger edge. Mirror only after constructing the local frame.
const T:=[0.,.179,.341,.503,.625,.775,.881,.957,1.]
const PROFILE:=[1.025,1.069,.99,1.01,.881,.896,.825,.586,.058]
const SEGMENTS:=8
const RAY:=72

static func centreline(j:int,t:float)->Vector3:
	if j==4:
		# A broad thenar pad starts in the palm. The tip turns back towards
		# the forefinger, leaving the V between the two digits open.
		return Vector3(.792+.069*t,-.023-.029*t-.005*sin(PI*t),.047+.024*sin(1.98*t)+.002*t)
	var start:float=[.847,.851,.848,.841][j]
	var length:float=[.095,.103,.094,.076][j]
	var spread:float=[.005,.001,-.002,-.008][j]
	var flex:float=[.014,.020,.027,.033][j]
	var h:float=[-.009,-.007,-.009,-.014][j]
	var drop:=flex*(.19*t+.48*smoothstep(.285,1.16,t)+.45*smoothstep(.65,1.17,t))
	return Vector3(start+length*t-flex*.26*t*t,h-drop,.0468-.0312*j+spread*t)

static func digit(a,side:int,skin:Color,glove:bool,j:int)->void:
	var first_vertex:int=a.verts.size()
	var thumb:=j==4
	var width:float=[.0156,.0161,.0152,.0134,.0197][j]
	var root:=Vector3(0,1.107,-.004)
	var nail_color:=skin.lerp(Color("#ffd8c0"),.4)
	var tip_color:=skin.lerp(Color("#d74d43"),.137)
	var padding:=1.066 if glove else 1.
	var centers:=PackedVector3Array()
	var rows:=[]
	for r in T.size():
		var p:=centreline(j,T[r])
		centers.append(p)
		rows.append([p.x,1.,1.])
	a.form(Vector3.ZERO,rows,skin,SEGMENTS)
	for r in T.size():
		var t:float=T[r]
		var tangent:=(centers[mini(r+1,T.size()-1)]-centers[maxi(0,r-1)]).normalized()
		var up:=Vector3.UP.slide(tangent).normalized()
		if thumb:up=up.rotated(tangent,.942)
		var out:=tangent.cross(up)
		var radius:float=width*PROFILE[r]*padding
		if thumb:radius*=1.+.25*(1.-smoothstep(.0,.56,t))
		elif r==0:radius=.01494
		for ring in SEGMENTS:
			var i:=first_vertex+r*SEGMENTS+ring
			var h:float=-side*a.verts[i].x
			var z:float=a.verts[i].z
			var top:=h>.0
			var height:=h*radius*(.875 if top else 1.01)
			var p:=centers[r]+up*height+out*radius*z
			p.x*=side
			a.verts[i]=p+root
			var shade:=.036+.113*(1.-smoothstep(.05,.4,t))+.053*absf(z)
			if not top and r in [3,5]:shade+=.065
			var dye:=skin if glove else skin.lerp(tip_color,smoothstep(.45,.95,t))
			if not glove and r in [5,6,7]:
				var nail:=smoothstep(.32,.92,h)*(.56 if r==7 else .84)
				dye=dye.lerp(nail_color,nail)
			a.colors[i]=dye.darkened(shade)
	# The opposite end is joined directly to the palm.
	var last:int=first_vertex+RAY-SEGMENTS
	for k in range(1,SEGMENTS-1):
		a.indices.append_array(PackedInt32Array([last,last+k,last+k+1]))

# Stitch the back and palm to each finger, then close the three
# interdigital webs. The profile flows all the way to the fingertips.
static func metacarpals(a,last:int,base:int)->void:
	var ring:=PackedInt32Array([base+2])
	for j in 4:
		for col in [3,4,5]:ring.append(base+j*RAY+col)
	ring.append(base+3*RAY+6)
	for j in [3,2,1,0]:
		for col in [7,0,1]:ring.append(base+j*RAY+col)
	# Both sections have a different number of samples. Advance through
	# the 14 wrist vertices in the same winding as the 26 knuckle vertices.
	for k in ring.size():
		var lhs:=3+floori((.5+14.*k/ring.size()))
		var rhs:=3+floori((.5+14.*(k+1)/ring.size()))
		var p:=last+lhs%14
		var q:=last+rhs%14
		var u:=ring[k]
		var v:=ring[(k+1)%ring.size()]
		if p!=q:a.indices.append_array(PackedInt32Array([p,q,u]))
		a.indices.append_array(PackedInt32Array([q,v,u]))
	for j in 3:
		var b:=base+j*RAY
		var c:=b+RAY
		a.indices.append_array(PackedInt32Array([b+5,c+3,b+6,b+6,c+3,c+2,b+6,c+2,b+7,b+7,c+2,c+1]))

# Replace a patch of the palm with the root of the thumb. Align the
# elliptical opening to the thumb in either hand before bridging it.
static func thenar(a,start:int,digit_base:int,side:int)->void:
	var slot:=0 if side==1 else 4
	var edge:=start+3*14+slot
	var cycle:=PackedInt32Array([0,1,2,3,17,16,15,14])
	var best:=INF
	var seam:=0
	for k in 8:
		var d:=.0
		for j in 8:d+=a.verts[edge+cycle[j]].distance_squared_to(a.verts[digit_base+(k+j)%8])
		if d<best:
			best=d
			seam=k
	for j in 8:
		var x:=edge+cycle[j]
		var y:=edge+cycle[(j+1)%8]
		var p:=digit_base+(seam+j)%8
		var q:=digit_base+(seam+j+1)%8
		a.verts[p]=a.verts[p].lerp(a.verts[x].lerp(a.verts[p+8],.54),.65)
		a.indices.append_array(PackedInt32Array([x,y,p,y,q,p]))

# Smooth the connected loops directly from the final shaped surface.
static func finish_hand(a,start:int,end:int,first_index:int)->void:
	var sums:=PackedVector3Array()
	sums.resize(end-start)
	for k in range(first_index,a.indices.size(),3):
		var x:int=a.indices[k]
		var y:int=a.indices[k+1]
		var z:int=a.indices[k+2]
		var n:Vector3=(a.verts[z]-a.verts[x]).cross(a.verts[y]-a.verts[x]).normalized()
		sums[x-start]+=n
		sums[y-start]+=n
		sums[z-start]+=n
	for i in sums.size():
		if sums[i].length_squared()>.001:a.normals[start+i]=sums[i].normalized()

static func hand(a,sk:Skeleton3D,side:int,skin:Color,id:String,rim:int)->void:
	var glove:=id in ["kettle","queen"]
	var suffix:=".r" if side<0 else ".l"
	var start:int=a.verts.size()
	# Narrow the wrist, flatten the metacarpals and draw the webbing
	# back on the side of the shorter ring and little fingers.
	var first_index:int=a.indices.size()
	Finger.sleeve(a,side,[[.723,.052,.055],[.741,.047,.051],[.758,.042,.049],[.773,.037,.051],[.806,.033,.059],[.825,.027,.063]],skin)
	var opening:=first_index+6*(3*14+(0 if side==1 else 4))
	a.indices=a.indices.slice(0,opening)+a.indices.slice(opening+18)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		var x:=absf(p.x)
		var q:=smoothstep(.759,.842,x)
		var z:=(p.z+.004)/.064
		var tendons:=cos((p.z+.004)*201.385)
		p.y-=q*(.006+.008*z*z+.0015*tendons)
		if p.y<1.10:p.y-=.005*smoothstep(.0,.81,z)*q
		p.x-=side*q*(.008*z*z-.003*z)
		a.verts[i]=p
		a.colors[i]=skin.darkened(.026+.038*q-.024*a.normals[i].y)
	var digits:int=a.verts.size()
	for j in 5:digit(a,side,skin,glove,j)
	metacarpals(a,digits-14,digits)
	thenar(a,start,digits+4*RAY,side)
	finish_hand(a,start,a.verts.size(),first_index)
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
		var t:=smoothstep(.703,.758,x) if x<=.758 else smoothstep(.758,.808,x)
		a.bone_ids[k]=forearm if x<=.758 else wrist
		a.bone_ids[k+1]=wrist if x<=.758 else palm
		a.weights[k]=1.-t
		a.weights[k+1]=t
	var controls:=first(sk,side)
	# Each knuckle has its own transition band. Shorter fingers close
	# a little earlier on the handle while the index can still point.
	for j in 5:
		for r in T.size():
			var t:float=T[r]
			var hinge:=controls
			var previous:=palm
			var w:=smoothstep(.0,.246,t+.009*j)
			if j==4:
				hinge=controls+2
				w=smoothstep(.068,.499,t)
			elif t>.343:
				previous=controls
				hinge+=1
				w=smoothstep(.262,.587,t+.017*j)
			for k in SEGMENTS:
				var pos:=(digits+j*RAY+r*SEGMENTS+k)*4
				a.bone_ids[pos]=previous
				a.bone_ids[pos+1]=hinge
				a.weights[pos]=1.-w
				a.weights[pos+1]=w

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
	var roll:=Basis(a.slerp(b,.5))*Basis.from_scale(size*Vector3(1.,1.022,1.041))
	var bridge:=Transform3D(roll,palm*centre-roll*centre)
	skin.set_bind_pose(wrist,sk.get_bone_global_pose(wrist).affine_inverse()*bridge)
	var bend:=at(centre+Vector3((FOLD-BASE)*side,-.011,0.),Basis(Vector3.BACK,-side*fold*.47))
	var tip:=at(centre+Vector3((MID-BASE)*side,-.014,0.),Basis(Vector3.BACK,-side*fold*.53))
	skin.set_bind_pose(control,fixed*bend)
	skin.set_bind_pose(control+1,fixed*bend*tip)
	# The thumb rolls towards the index as the grip closes.
	var thumb:=Basis(Vector3.RIGHT,opposition*.52)*Basis(Vector3.UP,side*opposition*.54)*Basis(Vector3.BACK,-side*opposition*.31)
	skin.set_bind_pose(control+2,fixed*at(centre+Vector3(.007*side,-.018,.044),thumb))
