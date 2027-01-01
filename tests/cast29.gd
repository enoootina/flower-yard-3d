extends RefCounted
## Shoot the production crew and guest entries on the same sweep as the farmer.
## Measure each frozen pose once so boots, tall hats and the basket fit the frame.
const GALLERY=preload("res://scripts/showcase27.gd")
const FULL:=Vector2i(768,960)
const PROOF:=Vector2i(368,460)

static func posed_points(model:Node3D)->PackedVector3Array:
	var points:=PackedVector3Array()
	for node in model.find_children("*","MeshInstance3D",true,false):
		var part:=node as MeshInstance3D
		if not part.is_visible_in_tree() or not part.mesh or part.name=="ContactShadow":continue
		for surface in part.mesh.get_surface_count():
			var data:=part.mesh.surface_get_arrays(surface)
			var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
			if part.skin and data[Mesh.ARRAY_BONES]!=null:
				var skeleton:=part.get_node(part.skeleton) as Skeleton3D
				var ids:PackedInt32Array=data[Mesh.ARRAY_BONES]
				var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
				var poses:Array[Transform3D]=[]
				for k in part.skin.get_bind_count():
					var bone:=part.skin.get_bind_bone(k)
					if bone<0:bone=skeleton.find_bone(part.skin.get_bind_name(k))
					poses.append(skeleton.get_bone_global_pose(bone)*part.skin.get_bind_pose(k))
				for i in vertices.size():
					var p:=Vector3.ZERO
					for j in range(4*i,4*i+4):
						if weights[j]>0.:p+=(poses[ids[j]]*vertices[i])*weights[j]
					vertices[i]=p
			points.append_array(part.global_transform*vertices)
	return points

static func frame(view,points:PackedVector3Array,pose:String)->void:
	var head:MeshInstance3D=view.model.get_child(0).face
	var close:=pose=="face"
	var size:=FULL if close or pose=="full" else PROOF
	view.stage.size=size
	view.yaw=deg_to_rad({"full":.0,"face":4.,"side":-78.,"back":174.}[pose])
	view.pitch=deg_to_rad(3. if close else 4.)
	view.zoom=1.
	view.centre_y=.0
	view.frame_model()
	var camera:Camera3D=view.camera
	var project:=camera.global_basis.transposed()
	var origin:=project*points[0]
	var bounds:=Rect2(Vector2(origin.x,origin.y),Vector2.ZERO)
	for p in points:
		var q:=project*p
		bounds=bounds.expand(Vector2(q.x,q.y))
	var focus:=bounds.get_center()
	var height:=maxf(bounds.size.y/.904,bounds.size.x*float(size.y)/(size.x*.90))
	if close:
		var chin:=project*(head.global_transform*Vector3(0,.005,.088))
		var brow:=project*(head.global_transform*Vector3(0,.31,0))
		# Keep some room below the chin for the collar and shoulders.
		height=maxf((bounds.end.y-chin.y)/.655,(brow.y-chin.y)*1.88)
		focus.y=bounds.end.y-height*.446
		focus.x=lerpf(chin.x,brow.x,.48)
	view.zoom=camera.size/height
	view.centre_y=(focus.y-camera.global_position.dot(camera.global_basis.y))/cos(view.pitch)
	view.frame_model()
	camera.global_position+=camera.global_basis.x*focus.x

static func record(view,dir:String)->bool:
	var tree:SceneTree=view.get_tree()
	for sheet in [2,3,4]:
		view.sheet=sheet
		for slot in GALLERY.count(sheet):
			view.slot=slot
			view.show_item()
			var actor=view.model.get_child(0)
			actor.animator.pause()
			# Let the skeleton apply its attachments once before measuring.
			await tree.process_frame
			var points:=posed_points(view.model)
			if points.is_empty():return false
			var prefix:="look" if sheet==2 else ("crew" if sheet==3 else "guest")
			for pose in ["full","face","side","back"]:
				frame(view,points,pose)
				await RenderingServer.frame_post_draw
				var shot:Image=view.stage.get_texture().get_image()
				var path:=dir+"%s-%02d-%s.png"%[prefix,slot,pose]
				if not shot or shot.get_size()!=view.stage.size or shot.save_png(path)!=OK:
					push_error("Missing cast view "+path)
					return false
				await tree.process_frame
			if not await turntable(view,dir+"turn/","%s-%02d"%[prefix,slot],points):return false
			if not await inspect(view,dir+"details/","%s-%02d"%[prefix,slot],points):return false
			print("Cast ",prefix," ",slot,"  ",GALLERY.item_name(sheet,slot))
	return await strides(view,dir+"strides/")

# Keep the camera and timing fixed for the full loop. Rebuilding without
# the portrait pose exercises the same shared skin and clips as the square.
const STEPS:=16
const WALK_SIZE:=Vector2i(336,420)
static func strides(view,dir:String)->bool:
	var tree:SceneTree=view.get_tree()
	if DirAccess.make_dir_recursive_absolute(dir)!=OK:return false
	for sheet in [2,3,4]:
		view.sheet=sheet
		for slot in GALLERY.count(sheet):
			view.slot=slot
			view.model.free()
			view.model=GALLERY.build(view.rig,sheet,slot)
			view.model.rotation.y=.0
			view.light_model()
			var actor=view.model.get_child(0)
			if sheet==2:actor.field_gaze()
			else:actor.greet()
			if sheet==4:
				preload("res://scripts/cast_travel.gd").mount(actor)
				actor.distance_detail(true)
				view.model.rotation.y=.0
			var clip:=&"Running_A" if sheet==3 else &"market/Walk"
			actor.animator.play(clip,.0)
			actor.animator.pause()
			var period:float=actor.animator.get_animation(clip).length
			var prefix:="look" if sheet==2 else ("crew" if sheet==3 else "guest")
			view.stage.size=WALK_SIZE
			view.yaw=deg_to_rad(-19.)
			view.pitch=deg_to_rad(11.)
			view.zoom=.96
			view.centre_y=.035
			view.frame_model()
			await tree.process_frame
			for i in STEPS:
				actor.animator.seek(period*i/STEPS,true)
				await RenderingServer.frame_post_draw
				var shot:Image=view.stage.get_texture().get_image()
				var path:=dir+"%s-%02d-%02d.png"%[prefix,slot,i]
				if not shot or shot.get_size()!=WALK_SIZE or shot.save_png(path)!=OK:
					push_error("Missing stride view "+path)
					return false
				await tree.process_frame
			if sheet==4:
				# Keep the same market rig, clothing, accessories and clock at
				# distance. Only dynamic shadow casting may change.
				var target:=dir.trim_suffix("strides/")+"distance/"
				if DirAccess.make_dir_recursive_absolute(target)!=OK:return false
				actor.distance_detail(true)
				for k in 4:
					view.yaw=deg_to_rad([-7.,-100.,149.,-27.][k])
					view.pitch=deg_to_rad([6.,8.,17.,39.][k])
					view.zoom=.99 if slot!=5 else .93
					view.centre_y=.012
					view.frame_model()
					actor.animator.seek(period*[.245,.718,.07,.421][k],true)
					await tree.process_frame
					await RenderingServer.frame_post_draw
					var far:Image=view.stage.get_texture().get_image()
					var output:=target+"guest-%02d-%02d.webp"%[slot,k]
					if not far or far.get_size()!=WALK_SIZE or far.save_webp(output,true,.96)!=OK:return false
				actor.distance_detail(false)
			print("Stride ",prefix," ",slot,"  ",period)
	return true

# Use bone and mesh anchors instead of a fixed face crop: a bent elbow,
# a child and a tall hat need different framing at the same camera pitch.
const DETAIL:=Vector2i(384,480)
static func inspect(view,folder:String,label:String,points:PackedVector3Array)->bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var actor=view.model.get_child(0)
	var head:Transform3D=actor.face.global_transform
	var sk:Skeleton3D=actor.head_socket.get_parent()
	var bottom:=INF
	for p in points:bottom=minf(bottom,p.y)
	var feet:Vector3=Vector3.ZERO
	var hands:Array[Vector3]=[]
	for side in [".r",".l"]:
		feet+=.5*(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("foot"+side)).origin)
		hands.append(sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hand"+side)).origin)
	var scale:=clampf(head.basis.y.length(),.74,1.15)
	var face:=head*Vector3(0,.122,.069)
	var neck:=head*Vector3(0,-.013,.051)
	var aim:=rad_to_deg(atan2(head.basis.z.x,head.basis.z.z))
	var chest:Vector3=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("chest")).origin
	var hips:Vector3=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hips")).origin
	var poses:=[
		["eyes",aim,0.,face,.49*scale],
		["ear",aim+72.,-4.,face,.595*scale],
		["neck",aim-46.,-17.,neck,.637*scale],
		["nape",aim+142.,-14.,neck,.795*scale],
		["hat",aim-36.,42.,face,.957],
		["left",42.,13.,hands[1],.546],
		["right",-34.,12.,hands[0],.546],
		["body",21.,-12.,chest,.978],
		["waist",153.,-14.,hips,.985],
		["hem",-15.,-26.,hips.lerp(feet,.28),1.109],
		["boots",17.,13.,Vector3(feet.x,bottom+.245,feet.z),1.018],
		["heels",-150.,-13.,Vector3(feet.x,bottom+.23,feet.z),1.058]]
	view.stage.size=DETAIL
	for row in poses:
		view.yaw=deg_to_rad(row[1])
		view.pitch=deg_to_rad(row[2])
		view.zoom=1.
		view.centre_y=.0
		view.frame_model()
		var camera:Camera3D=view.camera
		var point:Vector3=row[3]
		var offset:=camera.to_local(point)
		view.zoom=camera.size/row[4]
		view.centre_y=offset.y/cos(view.pitch)
		view.frame_model()
		camera.global_position+=camera.global_basis.x*offset.x
		await RenderingServer.frame_post_draw
		var pic:Image=view.stage.get_texture().get_image()
		if not pic or pic.get_size()!=DETAIL or pic.save_webp(folder+label+"-"+row[0]+".webp",true,.965)!=OK:
			push_error("Missing detail "+label+" "+row[0])
			return false
		await view.get_tree().process_frame
	return true

# Inspect the actual posed meshes at a fixed focal length. Orbit the
# camera about the body axis, preserving foreshortening and occlusion.
const ORBIT_COUNT:=60
static func turntable(view,folder:String,label:String,points:PackedVector3Array)->bool:
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:return false
	var top:=-INF
	var bottom:=INF
	var reach:=.0
	for p in points:
		top=maxf(top,p.y)
		bottom=minf(bottom,p.y)
		reach=maxf(reach,Vector2(p.x,p.z).length())
	view.stage.size=Vector2i(424,530)
	view.pitch=deg_to_rad(5.5)
	view.zoom=1.
	view.centre_y=.0
	view.frame_model()
	var cam:Camera3D=view.camera
	view.centre_y=(top+bottom)*.5-(.895 if view.sheet==2 else .902)
	view.zoom=cam.size/maxf((top-bottom)/.873,reach*2.72)
	for i in ORBIT_COUNT:
		view.yaw=TAU*i/ORBIT_COUNT
		view.frame_model()
		await RenderingServer.frame_post_draw
		var pic:Image=view.stage.get_texture().get_image()
		if not pic or pic.get_size()!=view.stage.size or pic.save_webp(folder+label+"-%02d.webp"%i,true,.935)!=OK:
			push_error("Missing orbit "+label)
			return false
		await view.get_tree().process_frame
	return true
