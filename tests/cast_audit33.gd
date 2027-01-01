extends "res://tests/views26.gd"
## Counts actual game geometry for the 24 standard looks, including tools.
## Live mesh estimates before rasterisation. No GPU counters or frame timings.
const Walker=preload("res://scripts/market_actor.gd")
const Rig=preload("res://scripts/cast_rig.gd")
const Travel=preload("res://scripts/cast_travel.gd")
const PropLod=preload("res://scripts/cast_prop_lod.gd")
const Gallery=preload("res://scripts/showcase27.gd")
const CEN:=Vector3(-6.48,0,18.05)
const OUT:="user://cast_audit33.json"
var report:={"looks":[],"scenes":[],"engine":Engine.get_version_info().string,
	"basis":"Visible MeshInstance3D surfaces of selected models. Shadow casters separate. No GPU counters or FPS."}
var meshes:={}
var violations:=0

func topology(mesh:Mesh)->Dictionary:
	if meshes.has(mesh):return meshes[mesh]
	var info:={"tri":0,"v":0,"surfaces":mesh.get_surface_count(),"lod_surfaces":0}
	# ArrayMesh serialises its LOD index buffers per surface. A primitive
	# mesh on a character (e.g. a plane) is a regular triangle list.
	var buffers:Array=mesh.get("_surfaces") if mesh is ArrayMesh else []
	for s in mesh.get_surface_count():
		var arrays:=mesh.surface_get_arrays(s)
		var nv:int=arrays[Mesh.ARRAY_VERTEX].size()
		var ni:int=arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX]!=null else 0
		var n:=ni if ni>0 else nv
		var mode:=Mesh.PRIMITIVE_TRIANGLES
		if mesh is ArrayMesh:
			mode=mesh.surface_get_primitive_type(s)
			if not buffers[s].get("lods",[]).is_empty():info.lod_surfaces+=1
		elif mesh is ImmediateMesh:mode=mesh.surface_get_primitive_type(s)
		if mode==Mesh.PRIMITIVE_TRIANGLES:
			check(n%3==0,"Triangle list")
			info.tri+=n/3
		elif mode==Mesh.PRIMITIVE_TRIANGLE_STRIP:info.tri+=maxi(0,n-2)
		info.v+=nv
	meshes[mesh]=info
	return info

func count_parts(nodes:Array)->Dictionary:
	var totals:={"tri":0,"v":0,"surfaces":0,"lod_surfaces":0,"casters":0,"shadow_tri":0}
	for base in nodes:
		for node in base.find_children("*","MeshInstance3D",true,false)+[base]:
			var part:=node as MeshInstance3D
			if not part or not part.is_visible_in_tree() or not part.mesh:continue
			var data:=topology(part.mesh)
			if part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				for key in data:totals[key]+=data[key]
			if part.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				totals.casters+=data.surfaces
				totals.shadow_tri+=data.tri
	return totals

func check_prop(person,row:Dictionary)->void:
	var slot:int=Travel.FOLIO[person.variant]
	if slot not in PropLod.HEAVY:return
	var part:MeshInstance3D=person.keepsake.meshes[0]
	var full:=part.mesh
	var grip:Transform3D=person.keepsake.object.transform
	var mat:=part.get_active_material(0)
	var skin:Skin=person.suit.skin
	var head:Mesh=person.face.mesh
	var clock:float=person.animator.current_animation_position
	var id:String=row.id
	PropLod.update(person,8.,0)
	check(part.mesh==full,id+" original up close")
	PropLod.update(person,18.,2)
	check(part.mesh==full,id+" full detail on high")
	PropLod.compact.erase(slot)
	PropLod.update(person,24.,2,false)
	check(part.mesh==full and not PropLod.compact.has(slot),id+" cold LOD defers over budget")
	PropLod.update(person,24.,2)
	var coarse:=part.mesh
	var reduced:=count_parts([person.keepsake.object])
	row.prop_compact=reduced
	var baseline:Dictionary=row.prop_geometry
	check(coarse!=full and reduced.tri<baseline.tri*.8 and reduced.v<baseline.v,id+" lower detail at wide angle")
	check(reduced.surfaces==baseline.surfaces and mat==part.get_active_material(0),id+" same material and surfaces")
	var box:=full.get_aabb()
	var small:=coarse.get_aabb()
	var shift:=maxf((box.position-small.position).length(),(box.end-small.end).length())
	row.prop_bbox_delta=shift
	check(shift<.012,id+" prop silhouette "+str(shift))
	var data:=coarse.surface_get_arrays(0)
	var valid:=true
	for index in data[Mesh.ARRAY_INDEX]:
		if index<0 or index>=reduced.v:
			valid=false
			break
	for slot_index in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
		for v in data[slot_index]:
			if not v.is_finite() or (slot_index==Mesh.ARRAY_NORMAL and v.length()<.87):
				valid=false
				break
	check(valid and data[Mesh.ARRAY_COLOR].size()==reduced.v,id+" valid indices, normals and tints")
	PropLod.update(person,21.,2)
	check(part.mesh==coarse,id+" zoom dead band")
	PropLod.update(person,8.,1)
	check(part.mesh==full and part.get_active_material(0)==mat,id+" restored original mesh and material")
	PropLod.update(person,18.,1,false)
	check(part.mesh==coarse,id+" medium reuses compact resource")
	PropLod.update(person,24.,3)
	check(part.mesh==full,id+" ultra keeps original")
	check(person.keepsake.object.transform==grip and person.suit.skin==skin and person.face.mesh==head and person.animator.current_animation_position==clock,id+" continuous hand, face and skeleton")
	print("PROP33 %s %s tri=%d->%d vertices=%d->%d bounds_delta=%.5f"%[id,row.prop,baseline.tri,reduced.tri,baseline.v,reduced.v,shift])

func inspect_look(person,bases:Array,id:String,label:String)->void:
	var farmer:bool=person.role=="farmer"
	var guest:bool=person.role=="customer"
	var sk:Skeleton3D=person.head_socket.get_parent()
	var skin:Skin=person.suit.skin
	var player:AnimationPlayer=person.animator
	var row:={"id":id,"name":label,"role":person.role,"bones":sk.get_bone_count(),
		"binds":skin.get_bind_count(),"clips":player.get_animation_list(),"over":[]}
	check(person.face.get_parent()==person.head_socket and person.cap.get_parent()==person.head_socket,id+" head")
	check(person.suit.get_node(person.suit.skeleton)==sk,id+" skeleton")
	for j in skin.get_bind_count():
		var bone:=skin.get_bind_bone(j)
		if bone<0:bone=sk.find_bone(skin.get_bind_name(j))
		check(bone>=0 and bone<sk.get_bone_count() and skin.get_bind_pose(j).is_finite(),id+" bind")
	for key in [&"Idle",&"Running_A",&"Interact",&"Cheer"]:
		check(player.has_animation(key),id+" clip "+key)
	var move:=&"market/Walk" if guest or farmer else &"Running_A"
	player.play(move,0.)
	player.seek(.0,true)
	var foot:=sk.find_bone("foot.l")
	var start:=sk.get_bone_global_pose(foot)
	player.seek(player.get_animation(move).length*.5,true)
	check(not sk.get_bone_global_pose(foot).is_equal_approx(start),id+" animated step")
	for j in sk.get_bone_count():check(sk.get_bone_global_pose(j).is_finite(),id+" pose")
	if guest:person.distance_detail(false)
	row.near=count_parts(bases)
	# Same strict single-surface vertex ceilings as finery26 and hero29.
	var limits:={"suit":8200 if farmer else 5400,"face":5700 if farmer else 4600,"cap":4000}
	row.vertex_limits_exclusive=limits
	row.core_tri=0
	for key in limits:
		var part:MeshInstance3D=person.get(key)
		var data:=topology(part.mesh)
		row[key]=data
		row.core_tri+=data.tri
		check(part.is_visible_in_tree() and data.tri>0 and data.surfaces==1,id+" "+key)
		if data.v>=limits[key]:
			row.over.append(key)
			violations+=1
			check(false,id+" "+key+" vertices "+str(data.v)+" >= "+str(limits[key]))
	row.extras_tri=row.near.tri-row.core_tri
	if guest:
		row.prop=String(person.keepsake.object.name)
		row.prop_geometry=count_parts([person.keepsake.object])
		var suit:Mesh=person.suit.mesh
		var current:=player.current_animation_position
		person.distance_detail(true)
		row.far=count_parts(bases)
		check(row.far.casters<row.near.casters and row.far.tri==row.near.tri,id+" distance")
		check(person.suit.mesh==suit and person.suit.skin==skin and player.current_animation_position==current,id+" continuous gait")
		person.distance_detail(false)
		check_prop(person,row)
	report.looks.append(row)
	print("CAST33 %s tri=%d suit/face/cap=%d/%d/%d extra=%d v=%d surf=%d casters=%d/%s index_lod=%d bones/binds=%d/%d over=%d"%[id,row.near.tri,row.suit.tri,row.face.tri,row.cap.tri,row.extras_tri,row.near.v,row.near.surfaces,row.near.casters,str(row.far.casters) if guest else "-",row.near.lod_surfaces,row.bones,row.binds,row.over.size()])

# Measure only the primary market bodies and their live inventory, using
# the same three camera inclusion samples as Market.sync_visible_actors.
# This intentionally excludes order labels, unrelated scenery and terrain.
func camera_sample(farm,view:String)->void:
	var market=farm.market
	var cam:Camera3D=farm.camera
	farm.position_camera()
	market.sync_visible_actors()
	farm.living15.visible_faces(-1)
	var nodes:Array=[]
	var visible_guests:=0
	var visible_staff:=0
	var reduced:=0
	var props:=[]
	var guests:=[]
	var compact:=0
	for crowd in [market.visitors,market.workers]:
		for actor in crowd:
			if not actor.skin.animator.active or not actor.skin.is_visible_in_tree():continue
			nodes.append(actor.skin)
			if actor.role=="customer":
				visible_guests+=1
				if actor.skin.distant:reduced+=1
				props.append(actor.skin.keepsake.object)
				guests.append(actor.skin)
				var slot:int=Travel.FOLIO[actor.skin.variant]
				if slot in PropLod.HEAVY and actor.skin.keepsake.meshes[0].mesh!=PropLod.Props.cache[slot]:compact+=1
			else:visible_staff+=1
	var hero:=false
	for level in [0.,1.,2.]:
		if cam.is_position_in_frustum(farm.player.global_position+Vector3.UP*level):
			hero=true
			nodes.append(farm.player.look)
			nodes.append_array(farm.player.bundles)
			break
	var est:=count_parts(nodes)
	var equipment:=count_parts(props)
	# Force a close-up LOD on these same actors, without moving the camera.
	# Count again before restoring the gameplay setting on every attachment.
	for guest in guests:PropLod.update(guest,8.,1)
	var full:=count_parts(nodes)
	var original_props:=count_parts(props)
	for guest in guests:PropLod.update(guest,cam.size,farm.living15.quality)
	check(count_parts(nodes)==est,"Repeatable market LOD")
	check(est.surfaces==full.surfaces and est.tri<=full.tri,"Actor surfaces stable")
	if compact>0:check(est.tri<full.tri,"Reduced geometry on live actors")
	check(full.tri-est.tri==original_props.tri-equipment.tri,"Only prop triangles change")
	var dims:=root.size
	var row:={"view":view,"width":dims.x,"height":dims.y,"camera":cam.size,"hero":hero,
		"guests":visible_guests,"staff":visible_staff,"distant_guests":reduced,
		"geometry":est,"guest_props":equipment,"quality":farm.graphics_level(),
		"full_geometry":full,"full_guest_props":original_props,"compact_props":compact}
	report.scenes.append(row)
	print("SCENE33 %s %dx%d zoom=%.2f guests=%d staff=%d hero=%d distant=%d tri=%d->%d props=%d->%d surf=%d casters=%d compact=%d"%[view,dims.x,dims.y,cam.size,visible_guests,visible_staff,int(hero),reduced,full.tri,est.tri,original_props.tri,equipment.tri,est.surfaces,est.casters,compact])
	check(est.tri>0 and est.surfaces>0,"Camera captures the market")

func crowd_snapshot()->void:
	seed(176)
	var bench=load("res://scenes/benchmark.tscn").instantiate()
	root.add_child(bench)
	var farm=bench.farm
	var market=farm.market
	check(market.visitors.size()==144 and market.workers.size()==12,"Benchmark crowd")
	# Freeze one identical queue and compare just the two screen aspects.
	bench.set_process(false)
	farm.set_physics_process(false)
	farm.player.set_physics_process(false)
	farm.focus=farm.player.position
	var original:=root.size
	for size in [Vector2i(1080,2520),Vector2i(1968,2184)]:
		root.size=size
		await process_frame
		farm.set_wide_view(false,true)
		camera_sample(farm,"normal")
		farm.set_wide_view(true,true)
		camera_sample(farm,"wide")
	check(report.scenes.any(func(sample):return sample.compact_props>0),"Live market uses prop LOD")
	bench.stop()
	bench.free()
	root.size=original
	await settle()

func run()->void:
	seed(29320)
	await setup_view()
	var p=g.player
	p.position=CEN
	var bases:Array=[p.look]
	bases.append_array(p.bundles)
	for i in 4:
		p.body.change_outfit(i)
		inspect_look(p.body,bases,"hero%d"%i,p.body.WARDROBE[i])
	p.hide()
	for i in 20:
		var role:String="customer" if i<12 else Rig.ROLES[i-12]
		var a:Walker
		if role in ["mill","jam","kettle","perfume"]:
			var fixture:=Node3D.new()
			fixture.position=CEN-Vector3(-1.07,0,.38)
			c.hired_artisans[role]=true
			m.staff_workshop(role,fixture)
			fixture.free()
			a=m.artisans[role].get_parent()
			m.work_gesture(role)
		else:
			a=Walker.new()
			m.add_child(a)
			a.setup(role,CEN,i)
		if role=="gatherer":
			a.bag=[0,1,0,2,0,2,0,1]
			m.crew.show_pack(a)
		var label:=Gallery.item_name(4,Travel.FOLIO[i]-8) if i<12 else Gallery.item_name(3,i-12)
		inspect_look(a.skin,[a],"actor%02d"%i,label)
		m.artisans.erase(role)
		a.free()
	await cleanup()
	await crowd_snapshot()
	check(report.looks.size()==24,"All looks")
	var file:=FileAccess.open(OUT,FileAccess.WRITE)
	check(file!=null,"write "+OUT)
	if file:
		file.store_string(JSON.stringify(report,"\t"))
		file.close()
	print("CAST33 total=%d over=%d checks=%d"%[report.looks.size(),violations,checks])
	if bad==0:print("PASS: live cast geometry, skeletons and distance continuity")
	quit(1 if bad else 0)
