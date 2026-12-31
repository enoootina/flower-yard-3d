extends SceneTree
## Inspect the final vertex arrays and run the original rig and hand off.
const Visual=preload("res://scripts/character_visual.gd")
const Cat=preload("res://scripts/kitten26.gd")
var bad:=0
var checks:=0
var seen:={}
var max_vertices:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		bad+=1
		push_error(what)

func audit(mesh:Mesh,budget:int)->void:
	if seen.has(mesh):return
	seen[mesh]=true
	var data:=mesh.surface_get_arrays(0)
	var count:int=mesh.surface_get_array_len(0)
	check(mesh.get_surface_count()==1 and count<budget and count>0,"One bounded mesh per attachment")
	max_vertices=maxi(max_vertices,count)
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
		for v in data[slot]:
			if not v.is_finite() or (slot==Mesh.ARRAY_NORMAL and v.length()<.87):
				check(false,"Invalid vertex or normal")
				break
	check(data[Mesh.ARRAY_COLOR].size()==count,"Vertex gradients")
	var indices:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	check(indices.size()%3==0 and indices.size()>0,"Indexed triangle list")
	for index in indices:
		if index<0 or index>=count:
			check(false,"Vertex bounds")
			break

func model(role:String,variant:int)->void:
	var v:=Visual.new()
	root.add_child(v)
	v.dress(role,variant)
	var skeleton:=v.head_socket.get_parent()
	check(v.cap.get_parent()==v.head_socket and v.face.get_parent()==v.head_socket,"Socket")
	var regular:=v.face.mesh
	for mood in ["sad","joy","smile"]:
		v.expression(mood)
		audit(v.face.mesh,5700 if role=="farmer" else 4600)
	v.blink(true)
	check(v.face.mesh!=regular,"Blink")
	v.blink(false)
	check(v.face.mesh==regular,"Cached face")
	audit(v.cap.mesh,4000)
	audit(v.suit.mesh,8200 if role=="farmer" else 5400)
	if role=="farmer":
		for n in 4:
			v.change_outfit(n)
			v.separate([n,n,n,n,n])
			audit(v.cap.mesh,4000)
			audit(v.suit.mesh,8200 if role=="farmer" else 5400)
		v.locomotion(.35)
		check(v.animator.current_animation==&"market/Walk","Walk after changing")
	if role=="customer":
		var uniform:Mesh=v.suit.mesh
		var coiffure:Mesh=v.cap.mesh
		v.distance_detail(true)
		check(v.face.mesh==regular and v.cap.mesh==coiffure and v.suit.mesh==uniform,"Queue keeps full costume")
		v.vip_attire(true)
		v.distance_detail(false)
		v.vip_attire(false)
		check(v.cap.visible and not v.vip_hat.visible and v.face.mesh==regular and v.cap.mesh==coiffure and v.suit.mesh==uniform,"VIP and distance")
		v.has_package=true
		v.locomotion(.82)
		check(v.animator.current_animation==&"market/Carry","Parcel gait")
	if role in ["gatherer","seller","porter"]:
		v.staff_style(1,2,true)
		check(v.stars==2 and v.supervisor,"Career clothing")
	v.animator.advance(.2)
	check(v.head_socket.get_parent()==skeleton and v.face.global_transform.is_finite(),"Animation intact")
	v.free()

func run()->void:
	for role in ["farmer","jam","mill","kettle","seller","porter","perfume","gatherer"]:model(role,-1)
	for variant in 12:model("customer",variant)
	for key in [false,true]:audit(Visual.basket_model(key),4000)
	var cat:=Cat.new()
	root.add_child(cat)
	var game:={"focus":Cat.WALK,"player":{"position":Cat.WALK+Vector3.RIGHT*3.5}}
	var before:=cat.position
	cat.tick(game,.07,2,true)
	check(cat.position==before and cat.visible,"Reduced movement")
	for i in 200:
		cat.tick(game,.08,2,false)
		check(cat.position.y==Cat.WALK.y and cat.position.z<3.6 and cat.position.z>1.5,"Remains on promenade")
	check(cat.position!=before,"Movement")
	cat.tick(game,.07,0,false)
	check(not cat.visible,"Hidden on low quality")
	cat.free()
	print("Finery checks ",checks,", meshes ",seen.size(),", largest ",max_vertices)
	if bad==0:print("PASS: wardrobe, faces, moods, pose, LOD, willow, ginger cat")
	quit(1 if bad else 0)
