extends RefCounted
## Patterns use the neutral rig's measurements. Panels, applied embroidery
## and the placket receive the same fit before the pose is baked.
# From left to right: seat, waist, stomach, ribs, chest, shoulder,
# sleeve head, forearm, thigh, shin, skirt sweep, collar, forward ease.
const CUT:={
	"gatherer":[1.09,.82,.862,.956,.993,.94,.98,.868,1.012,.92,1.13,.888,.034],
	"porter":  [1.02,1.035,1.117,1.177,1.215,1.18,1.134,1.086,1.025,.98,1.,1.18,.043],
	"seller":  [1.08,.808,.844,.972,1.045,.966,1.016,.86,.89,.86,1.23,.89,.037],
	"driver":  [.99,.92,.99,1.10,1.17,1.15,1.039,1.036,.93,.91,1.,.96,.008],
	"mill":    [1.06,.78,.85,.974,1.018,.923,.99,.837,.948,.884,1.175,.912,.029],
	"jam":     [1.23,1.135,1.218,1.226,1.187,1.106,1.117,1.137,.98,.90,1.22,1.113,.072],
	"kettle":  [1.11,1.05,1.18,1.22,1.23,1.27,1.24,1.12,1.03,.96,1.22,1.19,.055],
	"perfume": [1.03,.72,.81,.94,1.03,.91,1.15,.85,.83,.83,1.31,.86,.021],
	"post":    [.97,.89,.97,1.02,1.11,1.09,.94,.98,.94,.93,1.,.93,.009],
	"chef":    [1.19,1.19,1.36,1.337,1.233,1.18,1.111,1.20,1.00,.955,1.17,1.17,.109],
	"queen":   [1.11,.71,.83,1.02,1.11,.96,1.085,.85,.83,.75,1.31,.89,.045],
	"grandma": [1.22,1.11,1.23,1.26,1.18,1.09,1.18,1.23,.87,.86,1.15,1.15,.067],
	"gardener":[.93,.86,.95,1.04,1.14,1.14,1.,1.13,.91,.85,1.,.95,.002],
	"rain":    [1.12,.97,1.,1.03,1.06,.99,1.04,1.02,.92,.88,1.24,.86,.017],
	"botanist":[1.04,.98,1.06,1.12,1.13,1.08,1.03,1.01,1.05,1.01,1.,.96,.039],
	"girl":    [1.02,.92,.98,.97,.92,.96,1.02,.95,.82,.75,1.09,.88,.021],
	"summer":  [1.09,.73,.83,.95,1.01,.92,.968,.86,.77,.78,1.19,.84,.033],
	"sailor":  [1.14,1.20,1.345,1.32,1.261,1.23,1.28,1.204,1.035,.951,1.,1.215,.096],
	"biker":   [1.013,.88,.963,1.012,1.03,.984,.976,.941,1.097,.961,1.,.913,.033],
	"collector":[1.05,1.05,1.15,1.15,1.11,1.08,1.06,.94,1.,.91,1.,1.01,.065]
}

# Width, back depth, amount of fullness forward of the waist seam.
static func section(c:Array,y:float)->Vector3:
	var w:float
	if y<.584:w=lerpf(c[10],c[0],smoothstep(.249,.634,y))
	elif y<.716:w=lerpf(c[0],c[1],smoothstep(.584,.716,y))
	elif y<.798:w=lerpf(c[1],c[2],smoothstep(.716,.798,y))
	elif y<.884:w=lerpf(c[2],c[3],smoothstep(.798,.884,y))
	elif y<1.035:w=lerpf(c[3],c[4],smoothstep(.884,1.035,y))
	elif y<1.15:w=lerpf(c[4],c[5],smoothstep(1.035,1.15,y))
	else:w=lerpf(c[5],c[11],smoothstep(1.15,1.24,y))
	var roundness:=smoothstep(.046,.09,c[12])
	var level:=lerpf(1.014,.859,roundness)
	var spread:=lerpf(.147,.388,roundness)
	var t:float=c[12]*(1.-smoothstep(.025,spread,absf(y-level)))
	if c[2]<.92:t-=.025*(1.-smoothstep(.0,.118,absf(y-.726)))
	return Vector3(w,lerpf(1.,w,.61),t)

static func shape_torso(a,id:String,first:int)->void:
	var c:Array=CUT[id]
	var neck_drop:float={"porter":.049,"seller":.036,"jam":.028,"summer":.038,"queen":.043,"gatherer":.021,"mill":.020,"kettle":.021,"sailor":.017,"biker":.016}.get(id,.008)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var n:Vector3=a.normals[i]
		var s:=section(c,p.y)
		var d:=(section(c,p.y+.021)-section(c,p.y-.021))/.042
		var forward:=smoothstep(-.089,.168,p.z)
		if id=="jam":
			# The wrist crosses the bib below the jar. Recess every layer
			# together, leaving the collar, waist seam and hand rig intact.
			var ease:=smoothstep(.72,.875,p.y)*(1.-smoothstep(1.055,1.187,p.y))
			s.z-=.073*ease
		if id in ["porter","chef","sailor","jam","grandma"] and p.y>1.08:
			var fullness:=smoothstep(1.09,1.166,p.y)*(1.-smoothstep(1.19,1.34,p.y))
			s.x+=.086*fullness
			s.y+=.076*fullness
		# Shape the neck opening through every layer. Leave the throat
		# at its own height while the front edge and ribbing sit lower.
		if p.y>1.004 and not (i<a.dye.size() and a.dye[i].y>.59):
			var radius:=1.-smoothstep(.049,.244,absf(p.x))
			var dip:=neck_drop*radius*smoothstep(-.037,.105,p.z)*smoothstep(1.006,1.195,p.y)
			p.y-=dip
			n.x-=signf(p.x)*dip*3.1
		var body:=p.y>.536 and p.y<1.185
		if body:
			var u:=atan2(p.x,p.z)
			var pull:=smoothstep(.648,.744,p.y)*(1.-smoothstep(.806,1.078,p.y))
			var fold:=sin(u*8.0+.9*sin(u*3.)+p.y*9.5)
			var tuck:=.023*fold*pull
			p.x*=1.+tuck
			p.z*=1.+tuck
			p.y+=.008*sin(3.*u-.65)*pull
			a.colors[i]=a.colors[i].darkened(.103*pull*(1.-fold))
			n.x-=.148*cos(u*8.0+.9*sin(u*3.)+p.y*9.5)*pull*cos(u)
			n.z+=.148*cos(u*8.0+.9*sin(u*3.)+p.y*9.5)*pull*sin(u)
		# Broad contact shadows on the fabric beneath the belt,
		# under the arms, at the collar and below a hanging overskirt.
		# Apply before animation so the shadows follow the clothing.
		var overlap:=.0
		if p.y>.46:
			var side:=smoothstep(.129,.297,absf(p.x))*(1.-smoothstep(.047,.231,absf(p.z)))
			var armpit:=1.-smoothstep(.011,.207,absf(p.y-.963))
			var belt:=(1.-smoothstep(.007,.074,absf(p.y-.697)))*(1.-smoothstep(.24,.278,Vector2(p.x,p.z).length()))
			var neck:=smoothstep(1.055,1.213,p.y)*(1.-smoothstep(.014,.205,absf(p.x)))
			overlap=.182*side*armpit+.125*belt+.153*neck
		if id=="queen":
			overlap+=.219*smoothstep(.356,.51,p.y)*(1.-smoothstep(.51,.647,p.y))*(1.-smoothstep(.417,.602,absf(p.x)))
		a.colors[i]=a.colors[i].darkened(overlap)
		n.x/=s.x
		n.z/=s.y
		n.y-=.53*(n.x*p.x*d.x+n.z*(p.z*d.y+d.z*forward))
		a.normals[i]=n.normalized()
		a.verts[i]=Vector3(p.x*s.x,p.y,p.z*s.y+forward*s.z)

const SLEEVE:={"biker":.889,"driver":.986,"rain":.966,"perfume":.922,"queen":.922}

# The upper arm and wrist retain their original pivots. A full balloon
# sleeve has a gathered cuff while a short work shirt exposes the forearm.
static func shape_arm(a,id:String,first:int,elbow:int,hand:int)->void:
	var c:Array=CUT[id]
	for i in range(first,hand):
		var p:Vector3=a.verts[i]
		var n:Vector3=a.normals[i]
		var x:=absf(p.x)
		var t:=atan2(p.y-1.107,p.z+.004)
		var size:=lerpf(c[6],c[7],smoothstep(.38,.53,x))
		var fabric:=i<elbow or id in ["post","grandma","girl","kettle","rain","biker","perfume","collector"]
		if SLEEVE.has(id):
			var trim:float=SLEEVE[id]
			size*=lerpf(trim,1.,smoothstep(.57,.715,x))
		if i<elbow:
			if id in ["sailor","porter"]:
				# Leave the curved leather braces visible above the shoulder.
				size*=lerpf(.69,1. if id=="sailor" else 1.084,smoothstep(.204,.349,x))
			elif id in ["queen","summer","perfume"]:
				size*=1.+.035*(1.-smoothstep(.021,.116,absf(x-.292)))-.24*smoothstep(.376,.462,x)
			elif id in ["driver","gardener","botanist","chef"]:
				size*=1.045-.175*smoothstep(.239,.423,x)
			elif id in ["seller","gatherer","mill","jam"]:
				size*=1.032-.164*smoothstep(.24,.42,x)
				if id=="jam":size*=lerpf(.73,1.,smoothstep(.198,.334,x))
		elif not fabric:
			size*=1.-.067*smoothstep(.558,.69,x)+.041*(1.-smoothstep(.017,.089,absf(x-.538)))
		if fabric and i<elbow:
			# Round the sleeve head over the shoulder, then gather
			# it gently above the cuff. The arm sockets stay fixed.
			var ridge:=1.-smoothstep(.008,.113,absf(x-.29))
			var puff:=.126 if id in ["summer","perfume","seller","jam","queen","gatherer","mill"] else .036
			size*=1.+puff*ridge
		if id=="sailor":
			size*=1.-.119*smoothstep(.22,.348,x)*(1.-smoothstep(.495,.63,x))
		if fabric:
			var gather:=1.-smoothstep(.0,.129,absf(x-.361))
			var pleat:=sin(t*5.0+sin(x*18.+t))*.59+sin(57.*x+sin(t+.13)*1.8)*.41
			var edge:=smoothstep(.197,.34,x)*(1.-smoothstep(.679,.717,x))
			size*=1.+edge*(.046+.041*gather)*pleat
			n.x-=signf(p.x)*.138*cos(57.*x+sin(t+.13)*1.8)*edge
			n.y-=.162*edge*cos(5.*t+sin(18.*x+t))*cos(t)
			n.z+=.162*edge*cos(5.*t+sin(18.*x+t))*sin(t)
			a.colors[i]=a.colors[i].darkened(.145*edge*(1.-pleat))
		var under_arm:=(1.-smoothstep(.064,.217,absf(x-.313)))*(1.-smoothstep(.968,1.118,p.y))
		var sleeve_shadow:=.0 if fabric else 1.-smoothstep(.396,.56,x)
		a.colors[i]=a.colors[i].darkened(.174*under_arm+.176*sleeve_shadow)
		size=lerpf(size,hand_scale(id),smoothstep(.64,.752,x))
		p.y=(p.y-1.107)*size+1.107
		p.z=(p.z+.004)*size-.004
		a.verts[i]=p
		a.normals[i]=Vector3(n.x*size,n.y,n.z).normalized()

static func shape_leg(a,id:String,first:int,last:int,side:int)->void:
	var c:Array=CUT[id]
	var wide:=id in ["porter","kettle","gardener","botanist","biker","sailor"]
	var boot:=id in ["gatherer","driver","rain","kettle","botanist","girl","mill","gardener","porter","chef"]
	for i in range(first,last):
		var p:Vector3=a.verts[i]
		var n:Vector3=a.normals[i]
		var h:=p.y
		var dx:=p.x-.161*side
		var angle:=atan2(dx,p.z)
		var scale:=lerpf(c[9],c[8],smoothstep(.254,.428,h))
		if h>.416:scale=lerpf(scale,maxf(1.,c[8]),smoothstep(.416,.551,h))
		var wave:=h*66.+1.42*sin(angle*1.37+.4*side)
		var pinch:=(1.-smoothstep(.0,.123,absf(h-.26)))*smoothstep(.197,.249,h)
		var ridge:=sin(wave)
		if wide:scale*=1.+.102*pinch*ridge
		else:scale*=1.+.055*pinch*ridge
		n.y+=.385*pinch*cos(wave)
		if id=="girl":scale*=.87
		if id in ["post","collector","sailor","gardener","biker"]:
			p.y+=.013*(1.-smoothstep(.136,.218,h))
		if id=="mill":scale*=.967
		if id in ["rain","kettle","chef","mill"]:
			scale*=1.-.41*smoothstep(.327,.551,h)
		if id=="rain":p.y+=.019*(1.-smoothstep(.217,.28,h))
		if id=="gatherer":
			# Narrow only the part behind the flared apron, so the thigh
			# stays inside the back pleat on the long walking stride.
			scale*=1.-.39*smoothstep(.35,.52,h)
		if boot:
			var rise:=.063 if id in ["gatherer","mill","girl","rain"] else .039
			p.y+=rise*(1.-smoothstep(.219,.343,h))
		p.z*=scale
		p.x=.161*side+dx*scale
		a.normals[i]=Vector3(n.x,n.y*scale,n.z).normalized()
		a.verts[i]=p
		a.colors[i]=a.colors[i].darkened(.12*pinch*(1.-ridge))

static func shape_hand(a,id:String,first:int,side:int)->void:
	var factor:=hand_scale(id)
	var pivot:=Vector3(.774*side,1.107,-.004)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]-pivot
		p.y*=factor
		p.z*=factor
		p.x*=1.+.51*(factor-1.)
		a.verts[i]=p+pivot

static func hand_scale(id:String)->float:
	match id:
		"porter","chef","sailor":return 1.22
		"driver","jam","kettle","grandma":return 1.137
		"gardener","botanist","post","collector":return 1.076
		_:return .995

# Pleat the lace, embroidered hems and cloth together. The fabric holds
# more of its shape near a pocket than at the edge of a walking skirt.
static func pleat(a,first:int,last:int,id:String,hem:float)->void:
	var sweep:=.112 if id in ["queen","summer"] else .0
	var depth:=.063 if id in ["queen","summer","perfume","seller","jam"] else .039
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var angle:=atan2(p.x,p.z)
		var u:=angle*8.+p.y*2.+.27*sin(angle*3.)
		var crease:=sin(u)
		if id in ["seller","jam","summer","queen","perfume","mill","gatherer"]:
			# Direct longer folds downward from the waist darts.
			var line:=angle*10.+.62*sin(angle*3.)+.9*(p.y-hem)
			var top:=smoothstep(hem,.532,p.y)*(1.-smoothstep(.583,.73,p.y))
			p.x*=1.+.037*top*sin(line)
			p.z*=1.+.037*top*sin(line)
			var roll:=.34*top*cos(line)
			a.normals[i]=(a.normals[i]+Vector3(-roll*cos(angle),.018*roll,roll*sin(angle))).normalized()
			a.colors[i]=a.colors[i].darkened(.114*top*(1.-sin(line)))
		var flare:=1.-smoothstep(hem,.674,p.y)
		var stride:float=(sweep+depth*crease)*flare
		p.x*=1.+stride
		p.z*=1.+stride
		p.y+=.007*flare*cos(5.*angle+.7)
		if id=="gatherer":
			p.z+=.092*smoothstep(.04,.31,p.z)*flare
		a.verts[i]=p
		var d:=.388*flare*cos(u)
		a.normals[i]=(a.normals[i]+Vector3(-d*cos(angle),0.,d*sin(angle))).normalized()
		var tone:=.168 if i<last else .109
		a.colors[i]=a.colors[i].darkened(tone*flare*(1.-crease))


# Adjust the finished hem, including lace, pockets, piping and embroidery,
# after the shared foot weights have lifted the fabric for walking.
static func drape(a,first:int,id:String)->void:
	var lift:float={"girl":.151,"mill":.028,"jam":.018,"perfume":.04,"grandma":.037,"queen":-.037,"gatherer":.015}.get(id,.0)
	var short_skirt:=id in ["girl","mill","gatherer"]
	var base:=.35 if short_skirt else .218
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var free:=1.-smoothstep(base,.683,p.y)
		var right:=smoothstep(-.223,.232,p.x)
		if id=="girl":
			free=lerpf(1.,.392,clampf((p.y-.342)/.362,.0,1.))
			p.x*=1.+.022*free
			p.x+=.019*free
		elif id=="gatherer":
			p.x*=1.-(.018+.123*right)*free
			p.z*=1.-.037*free
		elif id=="mill":
			p.x*=1.-.041*free
			p.x+=.019*free
		elif id=="summer":
			p.x*=1.-(.023+.068*right)*free
		elif id=="perfume":
			p.x*=1.+.106*smoothstep(.292,.554,p.y)*(1.-smoothstep(.567,.707,p.y))
		elif id=="queen":
			p.x*=1.-.056*smoothstep(.103,.264,p.y)*(1.-smoothstep(.274,.402,p.y))
		if id in ["gatherer","mill"]:
			p.z+=.049*free*smoothstep(.006,.33,p.z)
		p.y+=lift*free
		a.verts[i]=p

# Weight the whole panel (including trim, pockets and embroidery) together.
# The shorter pieces ride on the leading knee. A floor-length train must
# follow the thigh gently instead of flipping up with a rising heel.
static func motion(a,sk:Skeleton3D,first:int,id:String,centre_count:=0)->void:
	var coat:=id in ["chef","kettle","rain"]
	var folded:=id in ["perfume","seller","summer","jam"]
	var short:=id in ["gatherer","mill","girl"]
	var left:=sk.find_bone("foot.l" if folded else "upperleg.l")
	var right:=sk.find_bone("foot.r" if folded else "upperleg.r")
	var chest:=sk.find_bone("chest")
	var frame:=sk.find_bone("root")
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var side:=smoothstep(-.184,.184,p.x)
		var lower:=1.-smoothstep(.41,.686,p.y)
		var front:=smoothstep(-.12,.286,p.z)
		var amount:=lower*lerpf(.15 if short else .121,.518 if short else .29,front)
		if id in ["gatherer","mill"]:
			amount=lower*lerpf(.103,.251,front)
		if coat:
			front=smoothstep(-.112,.205,p.z)
			side=smoothstep(-.167,.167,p.x)
			amount=lerpf(.183,.48,front)*(1.-smoothstep(.451,.675,p.y))
			p.z+=.023*front*lower
		elif folded:
			# A boot rolling onto its toe should lift the leading pleat
			# without dragging the entire hem around the ankle.
			side=smoothstep(-.24,.24,p.x)
			amount=lerpf(.314,.207,front)*(1.-smoothstep(.228,.558,p.y))
		elif id=="queen":
			amount*=.52
		# All vertices of the centre ring meet at one point. Keeping
		# different heights here would open the pleats on a side view.
		if not coat and i-first<(centre_count if centre_count else (48 if id=="grandma" else 32)):
			p=Vector3(0.,a.verts[first].y+(.046 if i==first else 0.),0.)
			side=.5
			amount=.0
		elif id=="girl":
			# Tuck the high rear seam into the hem of the cardigan.
			var tuck:=smoothstep(.692,.777,p.y)*(1.-smoothstep(-.183,.07,p.z))
			p.z*=1.-.207*tuck
			p.x*=1.-.125*tuck
		a.verts[i]=p
		# Anchor the apron high on the shirt. At the back of a skirt,
		# follow the belt to keep the waist closed during a long stride.
		var back:=1.-smoothstep(-.217,-.082,p.z)
		if id=="mill":back*=.13
		var seam:=smoothstep(.497,.697,p.y) if coat else smoothstep(.643,.733,p.y)*back
		if id=="jam":
			# Tie the smock and its waistband to the same part of
			# the chest as the shirt when the cook leans into a stride.
			seam=maxf(seam,smoothstep(.57,.696,p.y)*front)
		var k:=i*4
		a.bone_ids[k+1]=left
		a.bone_ids[k+2]=right
		var anchor:=chest
		if folded and p.y<.471:
			anchor=frame
			seam=.225*(1.-smoothstep(.191,.471,p.y))
		elif id=="queen" and p.y<.404:
			# The full-length hem stays near the floor as she leans.
			anchor=frame
			seam=lerpf(.53,.718,smoothstep(-.19,.224,p.z))*(1.-smoothstep(.078,.404,p.y))
		a.bone_ids[k+3]=anchor
		amount*=1.-seam
		a.weights[k]=1.-amount-seam
		a.weights[k+1]=amount*side
		a.weights[k+2]=amount*(1.-side)
		a.weights[k+3]=seam
