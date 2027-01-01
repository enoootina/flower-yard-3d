extends "res://tests/startup.gd"
## Exercise the same waiting, handover and conversation calls as the market.
## Measure the lip edges in local space after applying the shader's morph.
const Actor=preload("res://scripts/market_actor.gd")
const STEP:=1./60.
var rims:={}

func gap(v)->float:
	var mesh:Mesh=v.face.mesh
	if not rims.has(mesh):
		var arrays:=mesh.surface_get_arrays(0)
		var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var ink:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
		var delta:PackedByteArray=arrays[Mesh.ARRAY_CUSTOM0]
		var rows:=PackedVector2Array()
		for i in points.size():
			if ink[i].y>1.05 and ink[i].y<1.20 and absf(points[i].x)<.005:
				rows.append(Vector2(points[i].y,delta.decode_half(i*8+2)))
		rims[mesh]=rows
	var drive:Vector4=v.face.material_override.get_shader_parameter("face_motion")
	var lo:=INF
	var hi:=-INF
	for row in rims[mesh]:
		var y:float=row.x+row.y*drive.w
		hi=maxf(hi,y)
		lo=minf(lo,y)
	return hi-lo

func customer(id:int)->void:
	var c:=Actor.new()
	root.add_child(c)
	c.setup("customer",Vector3.ZERO,id)
	var v:=c.skin
	var label:="customer %d "%id
	for i in 150:
		c.wait_in_line(1,STEP)
		v.play_face(STEP)
	check(gap(v)>.0005 and gap(v)<.003,label+"soft smile in queue")
	v.pause_face()
	check(gap(v)<.003,label+"distant face keeps relaxed jaw")
	c.patience=2.
	for i in 35:
		c.wait_in_line(1,STEP)
		v.play_face(STEP)
	check(v._pose=="sad" and v._weight==1.,label+"impatience")
	v._next_blink=.011
	v._blink_span=.19
	for i in 3:v.play_face(STEP)
	check(v._lid>.4 and v._lid<.9,label+"mid blink")
	c.carry_purchase(0)
	c.admire_purchase()
	var peak:=.0
	for i in 50:
		if i==4:c.position.x+=.12
		c._process(STEP)
		v.play_face(STEP)
		if i==14:check(v._attention.is_equal_approx(c.parcel.global_position),label+"tracks moving purchase")
		if i<6:peak=maxf(peak,v._lid)
	check(peak>.98 and v._lid<.17,label+"finishes blink during handover")
	check(v._pose=="joy" and gap(v)>.018,label+"smiles at purchase")
	for i in 160:
		c._process(STEP)
		v.play_face(STEP)
	check(v.mood=="welcome" and gap(v)<.003,label+"smile settles")
	if id==0:
		for rate in [15,20,24,30,60,120]:
			var worst:=1.
			for phase in 20:
				v._blink_span=.164
				v._next_blink=phase/(20.*rate)
				peak=.0
				for i in ceili(rate*.35):
					v.play_face(1./rate)
					peak=maxf(peak,v._lid)
				worst=minf(worst,peak)
			check(worst>.99,"eyelids meet at %d fps"%rate)
	c.free()

class BreakArea:
	extends Node3D
	var workers:=[]
	var campaign:={"profile":{"calm":false},"day":.0}

func conversation()->void:
	var area:=BreakArea.new()
	root.add_child(area)
	for role in ["gatherer","porter"]:
		var w:=Actor.new()
		area.add_child(w)
		w.setup(role,Vector3.RIGHT*area.workers.size())
		area.workers.append(w)
	for turn in 2:
		var low:=INF
		var high:=-INF
		var listener:=.0
		var peaks:=0
		var open:=false
		for i in 76:
			area.campaign.day=(turn+STEP*i*.69)/.69
			for worker in area.workers:
				worker.watch_break(STEP)
				worker.skin.play_face(STEP)
			if i<10:continue
			var y:=gap(area.workers[turn].skin)
			listener=maxf(listener,gap(area.workers[1-turn].skin))
			high=maxf(high,y)
			low=minf(low,y)
			if not open and y>.011:
				open=true
				peaks+=1
			elif open and y<.006:open=false
		check(peaks>=3 and high-low>.008,"varied movement in speaking turn "+str(turn))
		check(listener<.0045,"listener keeps relaxed smile "+str(turn))
		print("turn ",turn," peaks ",peaks," local gaps ",low," to ",high," listening max ",listener)
	area.free()

func run()->void:
	for id in 12:customer(id)
	conversation()
	print("PASS" if failures==0 else "FAIL",": ",checks," market reaction checks, ",failures," failures")
	quit(1 if failures>0 else 0)
