extends "res://tests/startup.gd"
## Verify the model that ships, including the default outfit and the saved
## combinations. The centre view on sheet 01 measures 870 px hat to soles.
const Gallery=preload("res://scripts/showcase27.gd")
const Visual=preload("res://scripts/character_visual.gd")

func check_bob(mesh:Mesh)->void:
	# Check the actual head in local space, independent of hat and camera.
	# The hair material has a negative strand coordinate in UV2.y.
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ink:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var width:=.0
	var depth:=.0
	var tucked:=Vector2i.ZERO
	for i in points.size():
		var p:=points[i]
		if ink[i].y>=-.5 or p.y>.15:continue
		width=maxf(width,absf(p.x))
		depth=maxf(depth,-p.z)
		if p.y>.038 and p.y<.079 and absf(p.x)>.075 and absf(p.x)<.121 and p.z>.042:
			if p.x<0:tucked.x+=1
			else:tucked.y+=1
	check(width>.17 and width<.21 and depth>.15 and depth<.205,"bob follows the head behind the ears")
	check(tucked.x>=3 and tucked.y>=3,"inner curl below each ear")

func mouth_gap(mesh:Mesh,resting:=false)->float:
	var arrays:=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var ink:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var high:=-INF
	var low:=INF
	var front:=INF
	var back:=INF
	var teeth:=-INF
	var tongue:=false
	var left:=-INF
	var right:=-INF
	check(mesh.get_surface_count()==1 and points.size()<5700,"head stays within one surface and the vertex budget")
	for i in points.size():
		var p:=points[i]
		var shadow:=ink[i].y-1.
		if ink[i].y>2.85:
			check(normals[i].is_finite() and ink[i].x<.001 and ink[i].y<=4.05,"dedicated iris surface")
			continue
		if shadow<.05:continue
		check(normals[i].is_finite() and ink[i].x<.001,"mouth uses its own shading without the painted smile")
		if shadow>.98:back=minf(back,p.z)
		if shadow>.70 and shadow<.74:teeth=maxf(teeth,p.z)
		if shadow>.90 and shadow<.93:tongue=true
		if shadow<.20:
			if p.x<-.028:left=maxf(left,p.y)
			if p.x>.028:right=maxf(right,p.y)
		if shadow<.20 and absf(p.x)<.005:
			high=maxf(high,p.y)
			low=minf(low,p.y)
			front=minf(front,p.z)
	var gap:=high-low
	check(is_finite(gap) and gap>0. and front-back>.025,"recess behind the lips")
	if gap>.005:
		check(teeth>.11 and teeth<front-.002 and tongue,"teeth and tongue recessed during cheer")
	else:
		check(teeth==-INF and not tongue,"no visible teeth or tongue with the lips together")
	if resting:
		check(minf(left,right)>high+.005 and absf(right-left)<.003,"both corners lift gently")
	return gap

func check_skin(v,rig:Skeleton3D)->void:
	var arrays:Array=v.suit.mesh.surface_get_arrays(0)
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var count:int=arrays[Mesh.ARRAY_VERTEX].size()
	check(count<8200 and ids.size()==count*4,"single skinned outfit")
	var extra:=rig.get_bone_count()
	var arm:=rig.find_bone("upperarm.l")
	var skin:Skin=v.suit.skin
	check(skin.get_bind_count()==extra+1 and skin.get_bind_bone(extra)==arm,"kimono sleeve joint")
	check(skin.get_bind_pose(extra)==skin.get_bind_pose(arm),"neutral sleeve in the field")
	var cuff:=false
	for i in count:
		var total:=0.
		for k in range(4*i,4*i+4):
			var folded:bool=ids[k]==extra and v.outfit_index==1
			if folded and weights[k]>.2:cuff=true
			if (ids[k]>=extra and not folded) or ids[k]<0 or not is_finite(weights[k]):
				check(false,"invalid skin binding")
				return
			total+=weights[k]
		if absf(total-1.)>.0002:
			check(false,"non-normalised skin")
			return
	check(cuff==(v.outfit_index==1),"only the kimono uses the extra bind")
	var t:Vector3=v.suit.mesh.get_aabb().size
	check(t.y>1.63 and t.y<1.67 and t.x<.79,"body bounds")

func inspect()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var npc:=Visual.new()
	holder.add_child(npc)
	npc.dress("customer",3)
	var model:=Gallery.build(holder,1,0)
	var actor=model.get_child(0)
	var rig:Skeleton3D=actor.head_socket.get_parent()
	var mount:=actor.find_child("PackMount",true,false) as Node3D
	check(mount!=null and mount.get_parent() is BoneAttachment3D and mount.get_parent().bone_name=="chest","load follows chest")
	check(mount.get_child_count()==2 and mount.get_child(0).position==Visual.PACK_ORIGIN,"basket and flowers share rest pose")
	var wicker:MeshInstance3D=mount.get_child(0)
	var posy:MeshInstance3D=mount.get_child(1)
	var rim:float=(wicker.transform*wicker.mesh.get_aabb()).end.y
	var flowers:AABB=posy.transform*posy.mesh.get_aabb()
	check(flowers.position.y<rim and flowers.end.y>rim+.055 and flowers.end.y<rim+.19,"flowers rest on the rim")
	check(actor.face.material_override.get_shader_parameter("gardener")==true and npc.face.material_override.get_shader_parameter("gardener")==false,"separate portrait materials")
	var open:Mesh=actor.face.mesh
	check_bob(open)
	var rest:String=actor.mood
	var gap:=mouth_gap(open,true)
	check(gap>.0005 and gap<.0025,"lips just touching at rest")
	actor.blink(true)
	check(actor.face.mesh!=open,"closed lids replace the open lashes")
	check_bob(actor.face.mesh)
	check(is_equal_approx(mouth_gap(actor.face.mesh,true),gap),"blinking preserves the smile")
	actor.blink(false)
	check(actor.face.mesh==open,"open eye geometry is cached")
	actor.expression("joy")
	var cheer:=mouth_gap(actor.face.mesh)
	check(cheer>.019 and cheer<.026,"open smile only during cheer")
	actor.expression("sad")
	check(mouth_gap(actor.face.mesh)<.004,"closed lips when sad")
	actor.expression(rest)
	check(actor.face.mesh==open,"cached smile after expression change")
	check(actor.suit.skin!=npc.suit.skin,"independent bind poses")
	check(rig.get_bone_count()==17,"farmer joints")
	check(actor.animator.get_animation_library(&"market")!=npc.animator.get_animation_library(&"market"),"independent strides")
	var skull:=rig.find_bone("head")
	var facing:=rig.get_bone_global_pose(skull).basis
	check(absf(model.rotation.y)<.001 and facing.z.x>.12 and facing.z.x<.29 and facing.x.y<-.05,"tilted head with square shoulders")
	var top:float=actor.cap.mesh.get_aabb().end.y+rig.get_bone_global_rest(rig.find_bone("head")).origin.y
	var heel:float=actor.suit.mesh.get_aabb().position.y
	var chin:float=rig.get_bone_global_rest(rig.find_bone("head")).origin.y+actor.face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX][0].y
	var ref:float=(top-chin)/(top-heel)
	check(ref>.21 and ref<.227,"head to height ratio "+str(ref))
	var band:=0.
	var dots:=0
	var points=actor.suit.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in points:
		if p.y>1.15 and p.y<1.211:
			band+=p.y
			dots+=1
	var belt:float=(top-band/maxi(dots,1))/(top-heel)
	check(dots>100 and belt>.396 and belt<.42,"belt height")
	print("hat to chin ",ref," belt ",belt," samples ",dots)
	for outfit in 4:
		actor.change_outfit(outfit)
		check_skin(actor,rig)
		check(actor.cap.mesh.get_aabb().end.y<.56,"scaled headwear")
		actor.separate([outfit,outfit,outfit,outfit,outfit])
		check_skin(actor,rig)
		actor.separate([-1,-1,-1,-1,-1])
	for key in [&"Idle",&"market/Walk",&"Running_A",&"Interact",&"Cheer"]:
		var clip:Animation=actor.animator.get_animation(key)
		actor.animator.play(key,.0)
		for frame in 17:
			actor.animator.seek(clip.length*frame/17.,true)
			for i in rig.get_bone_count():
				var g:=rig.get_bone_global_pose(i)
				check(g.is_finite() and absf(g.basis.determinant()-1.)<.003,"rigid bone in "+String(key))
	holder.free()

func knee_swing(anim:Animation,sk:Skeleton3D)->float:
	# Rotation in an unscaled mesh overstates the swing of a slim leg.
	# Compare the actual thigh directions in the scaled costume.
	var axis:=sk.get_bone_rest(sk.find_bone("lowerleg.l")).origin
	var path:=NodePath("Rig/Skeleton3D:upperleg.l")
	var tr:=anim.find_track(path,Animation.TYPE_ROTATION_3D)
	if tr<0:return .0
	var peak:=.0
	for k in 16:
		var t:=anim.length*k/16.
		var a:=sk.global_basis*(anim.rotation_track_interpolate(tr,t)*axis)
		var b:=sk.global_basis*(anim.rotation_track_interpolate(tr,fmod(t+anim.length*.5,anim.length))*axis)
		peak=maxf(peak,a.angle_to(b))
	return peak

func inspect_cast()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	var faces:={}
	var clothes:={}
	var gait:={}
	for page in [3,4]:
		for slot in Gallery.count(page):
			var model:=Gallery.build(holder,page,slot)
			var actor=model.get_child(0)
			var name:=Gallery.item_name(page,slot)
			var clip:=&"market/Walk" if page==4 else &"Running_A"
			gait[Vector2i(page,slot)]=knee_swing(actor.animator.get_animation(clip),actor.head_socket.get_parent())
			if page==4:
				var carry:=knee_swing(actor.animator.get_animation(&"market/Carry"),actor.head_socket.get_parent())
				check(is_equal_approx(carry,gait[Vector2i(page,slot)]),name+" steady legs with parcel")
			var head:Mesh=actor.face.mesh
			var outfit:Mesh=actor.suit.mesh
			check(head.surface_get_array_len(0)<4600 and outfit.surface_get_array_len(0)<5400,name+" crowd budget")
			check(actor.face.material_override.get_shader_parameter("cast_face")==true,name+" cast skin")
			check(not faces.has(head) and not clothes.has(outfit),name+" owns a complete outfit")
			faces[head]=true
			clothes[outfit]=true
			var gap:=mouth_gap(head,true)
			check(gap>=.0005 and gap<.0025,name+" resting smile")
			actor.blink(true)
			check(is_equal_approx(mouth_gap(actor.face.mesh,true),gap),name+" steady lips when blinking")
			actor.blink(false)
			actor.expression("joy")
			check(mouth_gap(actor.face.mesh)>.019,name+" cheer")
			actor.expression("sad")
			check(mouth_gap(actor.face.mesh)<.004,name+" sad")
			actor.expression("smile")
			check(actor.face.mesh==head,name+" cached head")
			if page==4:
				var locks:Mesh=actor.cap.mesh
				var binding:Skin=actor.suit.skin
				var fabric:Material=actor.suit.material_override
				actor.greet()
				var greeting:Mesh=actor.face.mesh
				actor.blink(true)
				var closed:Mesh=actor.face.mesh
				actor.distance_detail(true)
				check(actor.face.mesh==closed and actor.blinking,name+" blink survives distance")
				actor.blink(false)
				check(actor.face.mesh==greeting and greeting!=head,name+" same greeting")
				check(actor.cap.mesh==locks and actor.suit.mesh==outfit,name+" original hair and clothes")
				check(actor.suit.skin==binding and actor.suit.material_override==fabric,name+" same skin and fabric")
				var reduced:Mesh=actor.suit.mesh
				var count:int=reduced.surface_get_array_len(0)
				check(reduced.get_surface_count()==1 and count<5400,name+" one surface")
				actor.expression("joy")
				var cheerful:Mesh=actor.face.mesh
				var arrays:=reduced.surface_get_arrays(0)
				var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
				var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
				var bound:={}
				var stable:=true
				for point in count:
					var sum:=0.
					for k in range(point*4,point*4+4):
						if weights[k]>.05:bound[ids[k]]=true
						sum+=weights[k]
					stable=stable and absf(sum-1.)<.002
				check(stable,name+" normalized distant weights")
				var skeleton:Skeleton3D=actor.head_socket.get_parent()
				for bone in ["chest","hips","hand.l","hand.r","upperarm.l","upperarm.r","lowerarm.l","lowerarm.r"]:
					check(bound.has(skeleton.find_bone(bone)),name+" distant "+bone)
				actor.distance_detail(false)
				check(actor.face.mesh==cheerful and actor.suit.mesh==outfit,name+" joy survives return")
				actor.expression("smile")
				check(actor.face.mesh==greeting,name+" back to greeting")
			var sk:Skeleton3D=actor.head_socket.get_parent()
			check(sk.get_bone_global_rest(sk.find_bone("head")).origin.y>1.5,name+" body proportions")
			model.free()
	# Check both creation orders: a gatherer precedes the porter, and
	# the visitor sequence switches from a skirt to a suit and back.
	for page in [3,4]:
		var open:float=gait[Vector2i(page,1)]
		for slot in ([0,2,4,5,6,7] if page==3 else [0,2,3,5,7,8]):
			var covered:float=gait[Vector2i(page,slot)]
			check(covered>open*.42 and covered<open*.85,Gallery.item_name(page,slot)+" garment stride")
	check(faces.size()==20 and clothes.size()==20,"all eight jobs and twelve guests")
	holder.free()

# Inspect the actual palm after the costume and the private grip bind
# have been applied. Checking hand bone rotation alone misses grip roll.
func check_wrists(actor,sk:Skeleton3D,hero:bool,label:String)->void:
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var j:=sk.find_bone("hand"+suffix)
		var parent:=sk.find_bone("lowerarm"+suffix)
		var pose:=sk.global_transform*sk.get_bone_global_pose(j)
		var arm:=pose.origin-sk.global_transform*sk.get_bone_global_pose(parent).origin
		var axis:Vector3=Vector3(.32*side,-.947,.0) if hero else Vector3.RIGHT*side
		var back:=Vector3(.947*side,.32,.0) if hero else Vector3.UP
		var transform:Transform3D=pose*actor.suit.skin.get_bind_pose(j)
		var finger:=transform.basis*axis
		var dorsal:=transform.basis*back
		check(finger.length()>.3 and dorsal.length()>.3,label+" palm volume "+suffix)
		check(arm.angle_to(finger)<deg_to_rad(60.),label+" wrist bend "+suffix)

func check_grip(actor,sk:Skeleton3D,shared:Skin,label:String)->void:
	var posed:Skin=actor.suit.skin
	var count:=sk.get_bone_count()
	check(posed.get_bind_count()==count+6 and shared.get_bind_count()==count+6,label+" finger controls")
	var arrays:Array=actor.suit.mesh.surface_get_arrays(0)
	var ids:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
	var active:={}
	for j in range(0,ids.size(),4):
		var total:=0.
		for k in range(j,j+4):
			if ids[k]<0 or ids[k]>=count+6 or not is_finite(weights[k]) or weights[k]<0.:
				check(false,label+" invalid suit skin")
				return
			total+=weights[k]
			if ids[k]>=count and weights[k]>.01:active[ids[k]]=true
		if absf(total-1.)>.0002:
			check(false,label+" unbalanced suit weights")
			return
	for j in range(count,count+6):
		var hand:=sk.find_bone("hand.r" if j<count+3 else "hand.l")
		check(active.has(j) and posed.get_bind_bone(j)==hand and shared.get_bind_bone(j)==hand,label+" active finger control")
		check(shared.get_bind_pose(j)==shared.get_bind_pose(hand),label+" relaxed walking hand")
		check(not posed.get_bind_pose(j).is_equal_approx(posed.get_bind_pose(hand)),label+" finger articulation")

# Check the rendered sole and hem rather than the ankle joint, which
# can be well above the paving while the toe has already gone through.
func check_floor(actor,label:String,tags:Array)->void:
	var suit:MeshInstance3D=actor.suit
	var sk:Skeleton3D=actor.head_socket.get_parent()
	var surface:=suit.mesh.surface_get_arrays(0)
	var points:PackedVector3Array=surface[Mesh.ARRAY_VERTEX]
	var ids:PackedInt32Array=surface[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=surface[Mesh.ARRAY_WEIGHTS]
	var low:=PackedInt32Array()
	for i in points.size():
		if points[i].y<.075:low.append(i)
	var player:AnimationPlayer=actor.animator
	var transforms:Array[Transform3D]=[]
	transforms.resize(suit.skin.get_bind_count())
	for tag in tags:
		player.play(tag,0.)
		var nearest:=INF
		var highest:=-INF
		for sample in 32:
			player.seek(player.current_animation_length*sample/32.,true)
			player.pause()
			sk.force_update_all_bone_transforms()
			for k in transforms.size():
				transforms[k]=suit.global_transform*sk.get_bone_global_pose(suit.skin.get_bind_bone(k))*suit.skin.get_bind_pose(k)
			var floor_y:=INF
			for i in low:
				var y:=0.
				for k in range(i*4,i*4+4):
					if weights[k]>0.:y+=(transforms[ids[k]]*points[i]).y*weights[k]
				floor_y=minf(y,floor_y)
			nearest=minf(nearest,floor_y)
			highest=maxf(highest,floor_y)
		check(nearest>=-.0001 and nearest<.012,label+" "+tag+" sole contact "+str(nearest))
		if tag!="Running_A":check(highest<.032,label+" "+tag+" grounded "+str(highest))

func inspect_stand()->void:
	var holder:=Node3D.new()
	root.add_child(holder)
	# Exercise the posed gallery itself, including alternate outfits. Keep
	# an identically dressed walker alive to check shared mesh and skin state.
	for page in [2,3,4]:
		for slot in Gallery.count(page):
			var label:=Gallery.item_name(page,slot)
			var model:=Gallery.build(holder,page,slot)
			var actor=model.get_child(0)
			var shared:Skin=actor.suit.skin
			var bind:=shared.get_bind_pose(1)
			var live:=Gallery.build(holder,page,slot)
			var walker=live.get_child(0)
			preload("res://scripts/cast_pose.gd").stage(model,page,slot)
			check(actor.suit.skin!=shared and shared.get_bind_pose(1)==bind,label+" private binds")
			check(walker.suit.mesh==actor.suit.mesh and walker.mood!="portrait",label+" shared wardrobe, separate expressions")
			var sk:Skeleton3D=actor.head_socket.get_parent()
			check_wrists(actor,sk,page==2,label)
			if page!=2:check_grip(actor,sk,shared,label)
			elif slot==0:
				var upper:=sk.find_bone("upperarm.l")
				var sleeve:=sk.get_bone_count()
				check(shared.get_bind_pose(sleeve)==shared.get_bind_pose(upper),label+" relaxed cuff")
				check(actor.suit.skin.get_bind_pose(sleeve)!=actor.suit.skin.get_bind_pose(upper),label+" turned cuff")
			check(not actor.animator.is_playing() and walker.animator.is_playing(),label+" isolated pose")
			check(actor.face.transform.is_finite() and actor.cap.transform.is_finite(),label+" millinery")
			for j in sk.get_bone_count():
				var g:=sk.get_bone_global_pose(j)
				check(g.is_finite() and absf(g.basis.determinant()-1.)<.003,label+" rigid bone "+sk.get_bone_name(j))
			for j in actor.suit.skin.get_bind_count():
				var f:Transform3D=actor.suit.skin.get_bind_pose(j)
				check(f.is_finite() and f.basis.determinant()>.29,label+" intact skin")
			for suffix in [".l",".r"]:
				var ankle:=sk.global_transform*sk.get_bone_global_pose(sk.find_bone("foot"+suffix)).origin
				check(ankle.y>.005 and ankle.y<.34,label+" ankle height")
			var tags:=["Idle","Interact","Cheer","market/Walk" if page==4 else "Running_A"]
			if page==4:tags.append_array(["market/Carry","market/Hold"])
			if page==2:tags.append("market/Walk")
			check_floor(walker,label,tags)
			if page==4:
				walker.distance_detail(true)
				check_floor(walker,label+" distant",tags)
			elif page==2 and slot==0:
				walker.change_outfit(0)
				check_floor(walker,"Default farmer",tags)
			live.free()
			model.free()
	holder.free()

func capture(view,label:String,viewport:=false)->void:
	await settle(4)
	await RenderingServer.frame_post_draw
	var pic:Image=view.stage.get_texture().get_image() if viewport else root.get_texture().get_image()
	check(pic and pic.save_png("res://build/hero29-"+label+".png")==OK,label)
	# Geometry can be present in depth but invisible if obscured by a
	# UI layer. Require warm hat/skin and coloured garment pixels.
	if viewport and label in ["front","side","back"]:
		var warm:=0
		var denim:=0
		for row in range(0,pic.get_height(),8):
			for col in range(0,pic.get_width(),8):
				var color:=pic.get_pixel(col,row)
				if color.r>color.b+.19 and color.r>.51:warm+=1
				if color.r<.34 and color.b>color.r+.058 and color.g>color.r+.035:denim+=1
		check(warm>140 and denim>95,"visible head and clothing "+label+" "+str([warm,denim]))

func inspect_visitors()->void:
	var market:=Node3D.new()
	root.add_child(market)
	for variant in 12:
		var guest:=preload("res://scripts/market_actor.gd").new()
		market.add_child(guest)
		guest.setup("customer",Vector3.ZERO,variant)
		var model=guest.skin
		var carry=model.keepsake
		var before:Mesh=model.suit.mesh
		var first:Skin=model.suit.skin
		var label:="visitor %d "%variant
		check(carry and carry.object and carry.object.visible and carry.joints.size()>=4,label+"attachments")
		check((variant==2)==carry.meshes.is_empty(),label+"props")
		check(model.mood=="welcome",label+"expression")
		var sk:Skeleton3D=model.head_socket.get_parent()
		model.locomotion(.94)
		for frame in 8:
			model.animator.advance(.06)
			model.distance_detail(frame%2==0)
			carry._process_modification()
			check(model.suit.mesh==before and model.suit.skin==first,label+"stable clothing")
			for j in carry.joints.size():
				if carry.is_cane:
					var item:Transform3D=carry.object.global_transform
					check(sk.get_bone_pose(carry.joints[j]).is_finite(),label+"solved arm")
					check(absf((item*Vector3(0,-.838,0)).y-.009)<.0001,label+"cane tip planted")
				else:check(sk.get_bone_pose(carry.joints[j]).is_equal_approx(carry.poses[j]),label+"holding pose")
			check(carry.object.transform.is_finite(),label+"grip transform")
			for part in carry.meshes:check((part.cast_shadow==0)==model.distant,label+"shadow")
		for reason in ["acting","has_package","purchased","drinking","Stroller","Puppy","Junior","rain"]:
			var extra:Node3D
			if reason in ["acting","has_package"]:model.set(reason,true)
			elif reason in ["purchased","drinking"]:guest.set(reason,true)
			elif reason=="rain":guest.set_meta(&"rain_canopy",true)
			else:
				extra=Node3D.new()
				extra.name=reason
				guest.add_child(extra)
			carry._process_modification()
			var keep:bool=reason in ["acting","has_package","purchased"] or (reason=="rain" and not carry.needs_left)
			check(carry.object.visible==keep and (model.suit.skin in carry.grips if keep else model.suit.skin==carry.normal),label+reason)
			if extra:extra.free()
			elif reason=="rain":guest.remove_meta(&"rain_canopy")
			elif reason in ["acting","has_package"]:model.set(reason,false)
			else:guest.set(reason,false)
			carry._process_modification()
			check(carry.object.visible and model.suit.skin in carry.grips,label+"resumed pose")
		guest.free()
	market.free()

func run()->void:
	inspect_visitors()
	inspect()
	inspect_cast()
	inspect_stand()
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute("res://build")
		change_scene_to_file("res://scenes/title.tscn")
		await settle()
		current_scene.open_studio()
		await settle()
		var view=current_scene.popup
		await capture(view,"gallery")
		var actor=view.model.get_child(0)
		actor.animator.play("Idle")
		actor.animator.seek(.2,true)
		actor.animator.pause()
		for pose in [[0,3,"front"],[-81,3,"side"],[-151,7,"back"],[-21,9,"portrait"]]:
			view.yaw=deg_to_rad(pose[0])
			view.pitch=deg_to_rad(pose[1])
			view.frame_model()
			await capture(view,pose[2],true)
		view.reset_view()
		for clip in [["market/Walk",.041,"walk"],["Running_A",.179,"run"],["Interact",.31,"pick"]]:
			actor.animator.play(clip[0],.0)
			actor.animator.seek(clip[1],true)
			actor.animator.pause()
			await capture(view,clip[2],true)
		for i in 3:
			view.sheet=2
			view.slot=i
			view.show_item()
			await capture(view,"outfit"+str(i),true)
		view.back()
		await settle()
	if failures==0:print("PASS: ",checks," checks, new farmer, wardrobe, locomotion and actions")
	quit(1 if failures>0 else 0)
