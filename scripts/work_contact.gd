extends SkeletonModifier3D
## Contacts are evaluated after the walk, head and interaction tracks.
## Keep the continuous sleeve, wrist and finger controls of each costume.
const Portrait=preload("res://scripts/cast_pose.gd")
const Finger=preload("res://scripts/cast_grip.gd")
const Cart=preload("res://scripts/handcart.gd")
const JOBS:=["gatherer","porter","seller","driver","mill","jam","kettle","perfume"]
const SPAN:=[.66,.84,.69,.746,.651,.752,.803,.664]
const LIP:=Vector3(0,.060,.137)
const RIM:=Vector3(0,.19,-.102)
const BITE:=Vector3(0,.102,-.108)
var actor
var pose:=Portrait.new()
var original:Skin
var private_skin:Skin
var workpiece:MeshInstance3D
var side_contact:Vector3
var base_contact:Vector3
var carrier
var relaxed:Mesh
var grasp:Mesh
var cup:MeshInstance3D
var snack:=false
var lift:=.0

static func mount(visual):
	var sk:Skeleton3D=visual.head_socket.get_parent()
	var solver=sk.get_node_or_null("WorkContact")
	if not solver:
		solver=new()
		solver.name="WorkContact"
		solver.actor=visual
		solver.pose.sk=sk
		solver.pose.actor=visual
		solver.pose.id=JOBS.find(visual.role)
		solver.original=visual.suit.skin
		solver.private_skin=solver.original.duplicate()
		sk.add_child(solver)
	elif solver.get_index()!=sk.get_child_count()-1:
		sk.move_child(solver,-1)
	visual.suit.skin=solver.private_skin
	solver.active=true
	return solver

static func work(visual,item:MeshInstance3D)->void:
	var solver=mount(visual)
	solver.workpiece=item
	solver.fit_product()

static func carry(worker)->void:
	var solver=mount(worker.skin)
	solver.carrier=worker

static func cart(worker)->void:
	carry(worker)

static func drink(worker,amount:float,lunch:bool)->void:
	var solver=mount(worker.skin)
	solver.carrier=worker
	if not solver.cup and worker.role=="porter":
		solver.private_skin=solver.original.duplicate()
		worker.skin.suit.skin=solver.private_skin
	if solver.grasp and worker.skin.suit.mesh==solver.grasp:
		worker.skin.suit.mesh=solver.relaxed
	solver.cup=worker.coffee_cup
	solver.snack=lunch
	solver.lift=amount
	solver.move_cup()

static func release(worker)->void:
	var solver=worker.skin.head_socket.get_parent().get_node_or_null("WorkContact")
	if not solver:return
	solver.cup=null
	if worker.cart_view or (worker.role=="porter" and worker.tray):return
	solver.active=false
	worker.skin.suit.skin=solver.original

# The regional bouquets, jars and flasks have different silhouettes.
# Intersect the actual triangles at the grasp height and again at the foot.
func fit_product()->void:
	var triangles:=workpiece.mesh.get_faces()
	var bounds:=workpiece.mesh.get_aabb()
	var level:=bounds.position.y+bounds.size.y*(.25 if pose.id==4 else .36)
	var foot:=bounds.position.y+.003
	var x:=0.
	var left:=0.
	var bottom:=0.
	for i in range(0,triangles.size(),3):
		for j in 3:
			var a:=triangles[i+j]
			var b:=triangles[i+(j+1)%3]
			if is_equal_approx(a.y,b.y):continue
			if (a.y-level)*(b.y-level)<=0.:
				var p:=a.lerp(b,(level-a.y)/(b.y-a.y))
				if p.x>x:
					x=p.x
					side_contact=p
			if (a.y-foot)*(b.y-foot)<=0.:
				var p:=a.lerp(b,(foot-a.y)/(b.y-a.y))
				left=minf(left,p.x)
				bottom=maxf(bottom,p.x)
	if x==0.:side_contact=Vector3(bounds.end.x,level,0.)
	side_contact.x+=(.003 if pose.id in [5,6] else .0)/workpiece.scale.x
	base_contact=Vector3(lerpf(left,bottom,.31),bounds.position.y-(.0 if pose.id==4 else .007),.004)

func move_cup()->void:
	var sk:Skeleton3D=pose.sk
	var head:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("head"))
	var lips:Vector3=carrier.to_local(head*actor.face.transform*LIP)
	var tilt:=smoothstep(.66,1.,lift)
	cup.rotation.x=(-.078 if snack else -.405)*tilt
	var target:=lips-cup.basis*(BITE if snack else RIM)
	var start:=Vector3(.228,1.03 if pose.id==1 else .955,.306)
	# Clear the chin first, then tip the cup around its rim.
	cup.position=start.lerp(target,lift)+Vector3.BACK*(.065*sin(PI*lift))

func _process_modification()->void:
	if not is_inside_tree() or not is_instance_valid(actor) or not actor.is_inside_tree():return
	var sk:=get_skeleton()
	pose.rig=actor.global_transform.affine_inverse()*sk.global_transform
	if workpiece:
		if not workpiece.is_inside_tree():return
		var frame:Transform3D=actor.global_transform.affine_inverse()*workpiece.global_transform
		var forward:=frame.basis.orthonormalized()
		# Support the bottom, wrapping the other hand around the side.
		hold(-1,frame*base_contact,forward*Vector3(.84,-.04,.55),forward*Vector3(-.07,-.99,.06),-.265,-.06)
		hold(1,frame*side_contact,forward*Vector3(.084,.04,1.),forward*Vector3(1.,.04,-.084),.29 if pose.id==4 else .01,.1)
	elif cup:
		if not cup.is_inside_tree():return
		move_cup()
		var frame:Transform3D=actor.global_transform.affine_inverse()*cup.global_transform
		var contact:=Vector3(.143,.071,.004) if snack else Vector3(.192,.095,.004)
		hold(1,frame*contact,frame.basis.z,frame.basis*Vector3(1.,-.16 if snack else .0,.0),.46 if snack else 1.61,.39)
	elif carrier and carrier.cart_view:
		if not carrier.cart_view.is_inside_tree():return
		if actor.suit.mesh!=grasp:fit_handles(sk)
		var frame:Transform3D=actor.global_transform.affine_inverse()*carrier.cart_view.global_transform
		for side in [-1,1]:
			var bar:=(Cart.GRIP+Cart.PALM)*Vector3(side,1,1)-Vector3.BACK*Cart.OFFSET
			var out:=Vector3(side*.96,.28,0)
			hold(side,frame*(bar+out*(Cart.HANDLE_RADIUS+.009)),frame.basis*Vector3(.28*side,-.96,0),frame.basis*out,.68,.0)
	elif carrier and carrier.tray and carrier.tray.is_visible_in_tree():
		# Four fingers outside each side plank (x = ±.5275), thumb
		# over the rim (y = .5125). Clear the higher rear corner posts.
		var frame:Transform3D=actor.global_transform.affine_inverse()*carrier.tray.global_transform
		for side in [-1,1]:
			var contact:=frame*Vector3(.558*side,.496,-.038)
			var elbow:=frame*Vector3(.713*side,.602,-.538)
			var fingers:=frame.basis*Vector3(-.2*side,-.13,1.)
			hold(side,contact,fingers,frame.basis*Vector3(side,.15,.0),-.4,-.17,elbow)

func hold(side:int,contact:Vector3,fingers:Vector3,back:Vector3,curl:float,thumb:float,elbow_target:=Vector3.INF)->void:
	var sk:Skeleton3D=pose.sk
	var suffix:=".l" if side==1 else ".r"
	var upper:="upperarm"+suffix
	var lower:="lowerarm"+suffix
	var hand:="hand"+suffix
	# Segment length corrections must start at the bind pose on every tick.
	for name in [upper,lower,hand]:
		var j:=sk.find_bone(name)
		private_skin.set_bind_pose(j,original.get_bind_pose(j))
	var width:float=SPAN[pose.id]
	var f:=fingers.normalized()
	var n:=back.slide(f).normalized()
	var goal:=contact+width*(n*.020-f*.058)
	var origin:=pose.rig*pose.pos(upper)
	if elbow_target.is_finite():origin+=Vector3(.026*side,-.017,.003)
	var reach:=goal-origin
	var size:=.213 if pose.id in [0,2,4,7] else .245
	# Solve the hinge in world proportions. The rigs have different X/Y/Z
	# scales. Shift the elbow outwards as the cup rises, never behind the arm.
	var axis:=reach.normalized()
	var pole:=Vector3(side*.53,-1.,-.29).slide(axis).normalized()
	var d:=reach.length()
	var a:=maxf(size,(d+.009)*.449)
	var b:=maxf(size*1.22,(d+.009)*.551)
	var along:=(a*a-b*b+d*d)/maxf(2.*d,.001)
	var elbow:=origin+axis*along+pole*sqrt(maxf(.0,a*a-along*along))
	if elbow_target.is_finite():elbow=elbow_target
	var inv:=pose.rig.affine_inverse()
	var bend:=inv*elbow
	var end:=inv*goal
	pose.segment(upper,lower,inv*origin,bend)
	var rot:=pose.segment(lower,hand,bend,end)
	pose.bone("wrist"+suffix,bend.lerp(end,.779),rot)
	var palm:=Basis(Quaternion(Vector3.RIGHT*side,(inv.basis*f).normalized()))
	pose.bone(hand,end,palm)
	Finger.pose(sk,private_skin,side,pose.rig,palm,f,n,width,curl,thumb)
	if workpiece and side>0:
		# The thumb passes behind the vessel, opposite the four fingers.
		var fixed:=private_skin.get_bind_pose(sk.find_bone(hand))
		var hinge:=pose.rest(hand)+Vector3(.007*side,-.018,.044)
		private_skin.set_bind_pose(Finger.first(sk,side)+2,fixed*Finger.at(hinge,Basis(Vector3.BACK,-1.93)))

# Porters have a wider palm and a different bind pose. Articulate the
# existing continuous web and phalanges on the actual radius of the rail.
func fit_handles(sk:Skeleton3D)->void:
	if actor.suit.mesh==relaxed and grasp:
		actor.suit.mesh=grasp
		return
	relaxed=actor.suit.mesh
	var arrays:=relaxed.surface_get_arrays(0)
	var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	for s in [-1,1]:
		var j:=sk.find_bone("hand.l" if s==1 else "hand.r")
		var index:=0
		while index<v.size() and ids[4*index]!=j:index+=1
		if index+5*Finger.RAY>v.size():continue
		var f:=Vector3(.28*s,-.96,0)
		var out:=Vector3(s*.96,.28,0)
		var wrist:=out*(Cart.HANDLE_RADIUS+.009)+SPAN[1]*(out*.020-f*.058)
		var axes:=Basis(f*s,out,Vector3.BACK).scaled(Vector3.ONE*SPAN[1])
		var inv:=Transform3D(axes,wrist).affine_inverse()
		var origin:=sk.get_bone_global_rest(j).origin
		for digit in 5:
			var first:=index+digit*Finger.RAY
			var thumb:=digit==4
			var radius:float=[.0152,.0157,.0148,.0131,.0189][digit]
			for r in Finger.T.size():
				var t:float=Finger.T[r]
				var angle:float=.146-t*[1.48,1.66,1.53,1.18,0.][digit]
				var across:float=[.0446,.0126,-.0193,-.0513,.0422][digit]
				if thumb:
					angle=1.056+t*1.35
					across+=.021*sin(t*1.87)
				var radial:=Vector3(s*cos(angle),sin(angle),0)
				var mid:=radial*(Cart.HANDLE_RADIUS+radius*.93)+Vector3.BACK*across
				for k in 8:
					var i:=first+8*r+k
					var phi:float=TAU*k/8.+(.92*s if thumb else .0)
					var normal:Vector3=-cos(phi)*s*radial+sin(phi)*Vector3.BACK*(-1. if thumb else 1.)
					var point:Vector3=mid+normal*radius*Finger.PROFILE[r]
					var distance:=Vector2(point.x,point.y).length()
					if distance<Cart.HANDLE_RADIUS:point+=radial*(Cart.HANDLE_RADIUS-distance)
					v[i]=origin+inv*point
					normals[i]=(inv.basis*normal).normalized()
					ids[i*4]=j
					weights[i*4]=1.
					weights[i*4+1]=0.
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_WEIGHTS]=weights
	arrays[Mesh.ARRAY_BONES]=ids
	var copy:=ArrayMesh.new()
	copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	copy.surface_set_material(0,relaxed.surface_get_material(0))
	grasp=copy
	actor.suit.mesh=grasp
