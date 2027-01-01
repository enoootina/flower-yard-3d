extends SkeletonModifier3D
## The IK chains move the elbows. This last pass locks the palms to the
## cart even during a lean, a corner or a change of clothes.
const Cart=preload("res://scripts/handcart.gd")
const Limbs=preload("res://scripts/hero_limbs.gd")
var actor
var frame:Node3D
var relaxed:Mesh
var grasp:Mesh

static func attach(visual,reference:Node3D,enabled:bool)->void:
	var sk:Skeleton3D=visual.suit.get_parent()
	var hands=sk.get_node_or_null("CartHands")
	if not hands:
		if not enabled:return
		hands=new()
		hands.name="CartHands"
		hands.actor=visual
		hands.frame=reference
		sk.add_child(hands)
	hands.active=enabled
	if enabled:hands.fit(sk)
	elif visual.suit.mesh==hands.grasp:visual.suit.mesh=hands.relaxed

func _process_modification()->void:
	var sk:=get_skeleton()
	if actor.suit.mesh!=grasp:fit(sk)
	var local:=sk.global_transform.affine_inverse()*frame.global_transform
	for side in [-1,1]:
		var j:=sk.find_bone("hand.l" if side==1 else "hand.r")
		var target:=Transform3D(local.basis.orthonormalized(),local*(Cart.GRIP*Vector3(side,1,1)))
		var pose:=sk.get_bone_global_pose(sk.get_bone_parent(j)).affine_inverse()*target
		sk.set_bone_pose_position(j,pose.origin)
		sk.set_bone_pose_rotation(j,pose.basis.orthonormalized().get_rotation_quaternion())

# Make a private pose only when changing the garment. Reuse its original
# topology, texture, seam colours and nail shading for the curled fingers.
func fit(sk:Skeleton3D)->void:
	if actor.suit.mesh!=relaxed or not grasp:
		relaxed=actor.suit.mesh
		var arrays:=relaxed.surface_get_arrays(0)
		var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
		var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
		var scale:float=frame.global_basis.y.length()/sk.global_basis.y.length()
		for side in [-1,1]:
			var joint:=sk.find_bone("hand.l" if side==1 else "hand.r")
			var digits:=0
			while digits<verts.size() and ids[4*digits]!=joint:digits+=1
			if digits+5*63>verts.size():continue
			var glove:bool=actor.outfit_index==2
			var palm:=digits-14*(Limbs.ARM.size()+(6 if glove else 0))
			var origin:=sk.get_bone_global_rest(joint).origin
			shape_palm(verts,weights,palm,side,origin,scale,glove)
			smooth(verts,normals,palm,14,6)
			for n in 5:
				var first:=digits+63*n
				shape_finger(verts,first,side,origin,scale,glove,n)
				smooth(verts,normals,first,7,9)
		arrays[Mesh.ARRAY_VERTEX]=verts
		arrays[Mesh.ARRAY_NORMAL]=normals
		arrays[Mesh.ARRAY_WEIGHTS]=weights
		var copy:=ArrayMesh.new()
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		copy.surface_set_material(0,relaxed.surface_get_material(0))
		grasp=copy
	actor.suit.mesh=grasp

static func smooth(v:PackedVector3Array,n:PackedVector3Array,start:int,count:int,rows:int)->void:
	for row in rows:
		var first:=start+count*row
		for i in count:
			var u:=v[first+(i+1)%count]-v[first+(i+count-1)%count]
			var t:=v[first+i+(count if row+1<rows else 0)]-v[first+i-(count if row else 0)]
			n[first+i]=t.cross(u).normalized()

static func pad(p:Vector3)->Vector3:
	var d:=Vector2(p.x-Cart.PALM.x,p.y-Cart.PALM.y)
	if d.length()>=Cart.HANDLE_RADIUS:return p
	d=d.normalized()*Cart.HANDLE_RADIUS
	return Vector3(Cart.PALM.x+d.x,Cart.PALM.y+d.y,p.z)

static func shape_palm(v:PackedVector3Array,w:PackedFloat32Array,start:int,side:int,origin:Vector3,scale:float,glove:bool)->void:
	for row in 6:
		var centre:=Vector3([.026,.028,.030,.026,.016,.005][row],[-.074,-.068,-.060,-.045,-.030,-.014][row],[.022,.021,.018,.013,.007,.002][row])
		var thickness:float=[.008,.014,.017,.020,.021,.021][row]
		var width:float=[.029,.038,.040,.040,.035,.029][row]
		var size:=1.23 if glove else 1.
		for i in 14:
			var k:=start+row*14+i
			var phi:=i*TAU/14.
			var p:=centre+size*Vector3(thickness*cos(phi)*side,.002*cos(phi)*side,width*sin(phi))
			v[k]=origin+pad(p)*Vector3(side,1,1)*scale
			# The palm is the second weight on the continuous forearm.
			w[k*4]=0.
			w[k*4+1]=1.

static func shape_finger(v:PackedVector3Array,start:int,side:int,origin:Vector3,scale:float,glove:bool,n:int)->void:
	var width:=1.225 if glove else 1.
	var radius:float=[.0101,.0104,.0098,.0089,.013][n]*width
	for row in 9:
		var j:=8-row
		var t:float=[.0,.172,.34,.46,.612,.755,.875,.961,1.][j]
		var angle:float=.29-t*[1.59,1.72,1.61,1.37,0.][n]
		var across:float=.019+width*[.030,.010,-.010,-.029,.032][n]
		if n==4:
			# The thumb passes above the bar and opposes the index finger.
			angle=.99+1.50*t
			across=.024+.038*width*sin(t*1.83)
		var outward:=Vector3(cos(angle),sin(angle),0.)
		var centre:=Cart.PALM+outward*(Cart.HANDLE_RADIUS+radius*.93)
		centre.z=across
		var thickness:float=radius*[1.073,1.08,1.01,1.025,.95,.93,.9,.677,.22][j]
		for i in 7:
			var phi:=TAU*i/7.
			var point:=centre+thickness*(cos(phi)*side*outward+sin(phi)*Vector3.BACK*(-1. if n==4 else 1.))
			v[start+row*7+i]=origin+pad(point)*Vector3(side,1,1)*scale
