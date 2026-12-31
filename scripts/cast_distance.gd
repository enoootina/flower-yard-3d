extends RefCounted
## Distant visitors use one skinned surface. The same saved guest index,
## tailoring curves and motion weights drive both levels of detail.
const Clothes=preload("res://scripts/cast_clothes.gd")
const Cut=preload("res://scripts/cast_cut.gd")
const CLOTH:=["354b77","ffe2bd","204535","efc699","dc8e31","ef9e29","996739","bf3836","536d9d","273b63","57846b","845037"]
const LOWER:=["223961","453b39","204535","a13952","415774","697992","655131","506080","536d9d","604436","deb686","af8458"]
const SHOES:=["603433","76402a","633028","603433","76402a","f6ac30","76402a","e64339","633028","76402a","e6bc89","572d1f"]
const CREAM:=Color("#fff0cf")
const GOLD:=Color("#e79a37")

static func outfit(a,sk:Skeleton3D,v:int,skin:Color)->void:
	var id:String=Clothes.GUEST_IDS[v]
	var shirt:=Color(CLOTH[v])
	var lower:=Color(LOWER[v])
	var coat:=v in [1,5]
	var skirt:=v in [2,3,7,8]
	for side:int in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		leg(a,sk,side,suffix,v,lower,Color(SHOES[v]),skin)
		arm(a,sk,side,suffix,id,shirt,skin)
	var first:int=a.verts.size()
	var edge:=-1
	if skirt or coat:
		var hem:float=[0.,.388,.018,.183,0.,.402,0.,.421,.125,0.,0.,0.][v]
		var width:float=[0.,.433,.758,.527,0.,.407,0.,.475,.535,0.,0.,0.][v]
		var tint:=shirt if coat else lower
		var rim:=GOLD if v==2 else tint.lightened(.32)
		var rows:=[[hem,.002,.002],[hem,width,width*.761],[hem+.029,width*1.014,width*.775],[lerpf(hem,.644,.52),width*.77+.077,width*.56+.064],[.61,.354,.265],[.687,.312,.24],[.704,.301,.238]]
		if not coat:rows.insert(3,[hem+.048,width,width*.763])
		a.form(Vector3.ZERO,rows,tint,12)
		for j in range(first,a.verts.size()):
			var p:Vector3=a.verts[j]
			if j-first<12:a.colors[j]=tint.darkened(.5)
			elif j-first<36:a.colors[j]=rim
			elif v==2 and p.z>0 and absf(p.x)<.035:a.colors[j]=CREAM
			if coat or p.y>.585:
				var s:=Cut.section(Cut.CUT[id],p.y)
				var factor:=1. if coat else smoothstep(.492,.692,p.y)
				a.verts[j]=p.lerp(Vector3(p.x*s.x,p.y,p.z*s.y+maxf(0,p.z)*s.z*4.),factor)
		a.bind_to(sk,"hips")
		Cut.motion(a,sk,first,id,12)
		if v==2:
			# A rigid, low ring supports the long gown in the queue.
			# Its upper folds still turn and lift with her legs.
			var root:=sk.find_bone("root")
			for k in range(first,a.verts.size()):
				var lift:=1.-smoothstep(.068,.34,a.verts[k].y)
				a.verts[k].y-=.011*lift
				a.bone_ids[k*4+3]=root
				for w in 4:a.weights[k*4+w]*=1.-lift
				a.weights[k*4+3]+=lift
		edge=a.verts.size()-12
	else:
		a.form(Vector3.ZERO,[[.492,.053,.065],[.544,.251,.161],[.625,.267,.192],[.693,.272,.199]],lower,10)
		a.bind_to(sk,"hips")
	first=a.verts.size()
	var top:=Clothes.JACKET.slice(4) if coat or skirt else Clothes.JACKET.duplicate()
	if edge<0:top.push_front([.571,.171,.132])
	# Keep the belt and neckline crisp even on the smallest figure.
	top.insert(top.find(Clothes.JACKET[4]),[.704,.301,.238])
	top.insert(top.find(Clothes.JACKET[6]),[.794,.275,.216])
	a.form(Vector3.ZERO,top,shirt,12)
	for j in range(first,a.verts.size()):
		var p:Vector3=a.verts[j]
		if id=="sailor" and ((p.y>.85 and p.y<.975) or (p.y>1.048 and p.y<1.126) or p.y>1.16):a.colors[j]=CREAM
		elif id in ["chef","grandma","rain"] and p.y>1.145:a.colors[j]=Color("c82f31") if v==1 else (lower if v==3 else Color("4c6886"))
		elif p.y>=.716 and p.y<=.785:
			if id in ["queen","summer"]:a.colors[j]=GOLD if v==2 else Color("97adce")
			elif id in ["post","gardener","botanist","collector","sailor"]:a.colors[j]=Color("583725")
		if not coat and not skirt and p.y<.684:
			p.x*=1.059
			p.z*=1.083
			a.verts[j]=p
	if v in [0,4,6,7,10,11]:
		var insert:=[]
		for row in top:
			if row[0]<.794 or row[0]>1.18:continue
			var width:=.12 if v==0 else .282
			if row[0]>1.07:width*=1.33
			insert.append([row[0],-width,width])
		Clothes.band(a,top,CREAM if v!=11 else Color("902841"),insert,.015,2)
	if id in ["sailor","post","summer"]:
		for sign_x:int in [-1,1]:
			if id=="post" and sign_x==-1:continue
			var path:=[]
			for row in top:
				var h:float=row[0]
				if h<.62 or h>1.17:continue
				var u:float=(h-.892)*2.65 if id=="post" else sign_x*.673
				path.append([h,u-.107,u+.107])
			Clothes.band(a,top,Color("d5934b") if id!="summer" else CREAM,path,.019,1)
	Cut.shape_torso(a,id,first)
	a.bind_to(sk,"chest")
	if edge>=0:
		# Two pieces share the waist ring, including its normals and
		# skin weights, so a twist cannot expose a strip of background.
		for k in 12:
			a.verts[edge+k]=a.verts[first+k]
			a.normals[edge+k]=a.normals[first+k]
			a.bone_ids[(edge+k)*4]=sk.find_bone("chest")
			for w in 4:a.weights[(edge+k)*4+w]=1. if w==0 else .0

static func arm(a,sk:Skeleton3D,side:int,suffix:String,id:String,tint:Color,skin:Color)->void:
	var start:int=a.verts.size()
	var rot:=Basis(Vector3.BACK,-side*PI*.5)
	var long:=id in ["post","grandma","rain","girl","biker","collector"]
	var dye:=CREAM if id in ["summer","botanist"] else tint
	var hand:=CREAM if id=="queen" else skin
	var cuff:=.709 if long else .491
	a.form(Vector3.ZERO,[[.143,.058,.067],[.262,.136,.14],[.389,.127,.123],[.457,.113,.11],[.49,.112,.111],[.506,.093,.092],[.646,.085,.084],[.701,.084,.085],[.72,.056,.06],[.77,.066,.079],[.823,.063,.071],[.881,.037,.049],[.893,.002,.002]],dye,6)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		if p.y>cuff:a.colors[i]=hand
		elif id=="sailor" and (p.y<.285 or p.y>.419):a.colors[i]=CREAM
		elif cuff-p.y<.034:a.colors[i]=dye.lightened(.32)
		a.verts[i]=rot*p+Vector3(0,1.107,-.004)
		a.normals[i]=rot*a.normals[i]
	Cut.shape_arm(a,id,start,start+30,start+48)
	Cut.shape_hand(a,id,start+48,side)
	a.bind_to(sk,"lowerarm"+suffix)
	preload("res://scripts/finery26.gd").joint(a,sk,start,"upperarm"+suffix,.39,.514)
	var wrist:=sk.find_bone("hand"+suffix)
	for j in range(start+48,a.verts.size()):
		var w:=smoothstep(.717,.79,absf(a.verts[j].x))
		a.bone_ids[j*4+1]=wrist
		a.weights[j*4+1]=w
		a.weights[j*4]=1.-w
	a.shape("petal",Vector3(.778*side,1.094,.059),Vector3(.11,.069,.076),hand,Vector3(.0,-side*.36,.0))
	a.bind_to(sk,"hand"+suffix)

static func leg(a,sk:Skeleton3D,side:int,suffix:String,v:int,pants:Color,boot:Color,skin:Color)->void:
	var first:int=a.verts.size()
	var x:=.161*side
	var narrow:=v in [2,3,7,8]
	var tint:=skin if v in [2,3,8] else (Color("503b36") if v==7 else pants)
	var rows:=[[.077,.074,.081],[.153,.11,.115],[.236,.118,.123],[.325,.109,.115],[.42,.13,.142],[.55,.128,.145],[.617,.064,.071]]
	if narrow:rows=[[.075,.061,.064],[.156,.069,.069],[.281,.084,.088],[.386,.079,.089],[.526,.094,.1]]
	a.form(Vector3(x,0,0),rows,tint,8)
	var ankle:int=a.verts.size()
	a.form(Vector3(x,0,.056),[[.004,.003,.003],[.004,.122,.177],[.029,.132,.194],[.079,.126,.184],[.135,.091,.105],[.192 if v==5 else .154,.089,.096],[.199 if v==5 else .163,.058,.059]],boot,8)
	var thigh:=sk.find_bone("upperleg"+suffix)
	var foot:=sk.find_bone("foot"+suffix)
	a.bind_to(sk,"lowerleg"+suffix)
	for j in range(first,a.verts.size()):
		var p:Vector3=a.verts[j]
		if j>=ankle:
			p.z-=.055*smoothstep(.072,.138,p.y)
			# Keep the outsole planted and curve the last third of the
			# toe upward as it rolls off the paving.
			p.y+=(.022*smoothstep(.143,.247,p.z)-.002)*(1.-smoothstep(.039,.084,p.y))
			p.z-=.012*smoothstep(.166,.25,p.z)
			if p.y<.03:a.colors[j]=CREAM if v in [5,7,10] else Color("472821")
		elif v in [1,5] and p.y>.32:
			var taper:=1.-.44*smoothstep(.32,.54,p.y)
			p.z*=taper
			p.x=x+(p.x-x)*taper
		elif v in [4,6,10] and p.y<.188:a.colors[j]=pants.lightened(.4)
		if j<ankle:
			var tuck:=smoothstep(.402,.618,p.y)
			p.x*=1.-.263*tuck
			p.z*=1.-.176*tuck
		a.verts[j]=p
		var w:=smoothstep(.247,.411,p.y) if p.y>.21 else 1.-smoothstep(.075,.176,p.y)
		a.bone_ids[j*4+1]=thigh if p.y>.21 else foot
		a.weights[j*4+1]=w
		a.weights[j*4]=1.-w
		if p.y>.472:
			var hip:=smoothstep(.472,.612,p.y)
			a.bone_ids[j*4]=sk.find_bone("hips")
			a.weights[j*4]=hip
			a.weights[j*4+1]=1.-hip
