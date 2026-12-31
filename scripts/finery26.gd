extends RefCounted
## Low-poly portrait stamps, baked once into each expression mesh. All coordinates
## are in head bone space. Profile-following features don't float at a side view.
const INK:=Color("#361f26")
const IVORY:=Color("#fff6e3")
const GOLD:=Color("#ef9e31")
const RED:=Color("#b92d32")
const Couture=preload("res://scripts/couture28.gd")

static func join(a,first:int,n:int)->void:
	for k in n:
		var j:=first+k
		var m:=first+(k+1)%n
		a.indices.append_array(PackedInt32Array([j,m,j+n,m,m+n,j+n]))

static func line(a,at:Vector2,w:float,bend:float,r:float,tone:Color,z:float,slope:=.0)->void:
	var start:int=a.verts.size()
	for i in 9:
		var t:float=(i-4)*.25
		var x:=at.x+t*w*.5
		var y:=at.y+bend*(1.-t*t)+t*slope
		for j in 5:
			var angle:=TAU*j/5.
			var dy:=sin(angle)*r*sqrt(1.02-t*t)
			var dz:=cos(angle)*r*.69
			a.verts.append(Vector3(x,y+dy,Couture.depth(x,y+dy)+z+dz))
			a.colors.append(tone)
			a.normals.append(Vector3(x*.7,sin(angle)*.48,.78+.22*cos(angle)).normalized())
		if i:join(a,start+(i-1)*5,5)

# Swept, tapered locks with warm edges. Pick a continuous cross section
# for each lock, including the S bend at the shoulder.
static func lock(a,start:Vector3,finish:Vector3,w:float,arc:float,depth_size:float,hair:Color)->void:
	var first:int=a.verts.size()
	for i in 8:
		var t:=i/7.
		var p:=start.lerp(finish,t)
		p.x+=sin(t*TAU)*arc
		p.z+=sin(t*PI)*.035
		var r:=sqrt(maxf(.004,sin(PI*(.054+.946*t))))
		for k in 8:
			var theta:=TAU*k/8.
			var c:=cos(theta)
			var s:=sin(theta)
			a.verts.append(p+Vector3(w*c,.035*c,depth_size*s)*r)
			a.normals.append(Vector3(c,.9-1.6*t,s).normalized())
			var gloss:=.076*maxf(0.,sin(PI*t*2.6))*(.6+.4*s)
			a.colors.append(hair.darkened(.13*(1.-s)).lightened(gloss))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,-1.-.41*c)
		if i:
			# Rings proceed downward, reverse the row winding.
			for k in 8:
				var j:=first+8*(i-1)+k
				var m:=first+8*(i-1)+(k+1)%8
				a.indices.append_array(PackedInt32Array([j,j+8,m,m,j+8,m+8]))

static func portrait(a,variant:int,skin:Color,hair:Color,mood:String,blink:bool,role:String)->void:
	var farmer:=role=="farmer"
	Couture.face(a,role,variant,skin,mood,blink)
	a.puff(Vector3(0,.521,-.163),Vector3(1.023,.844,.849),hair.darkened(.12))
	a.puff(Vector3(0,.715,-.05),Vector3(1.005,.466,.926),hair)
	var smile:=mood=="joy"
	var waves:=role in ["seller","jam","mill","perfume"] or (role=="customer" and variant in [2,3,7,8,10])
	for s in [-1,1]:
		a.puff(Vector3(s*.43,.337,.06),Vector3(.16,.199,.135),skin)
		a.shape("petal",Vector3(s*.449,.332,.109),Vector3(.09,.112,.062),skin.lerp(RED,.42))
		if blink or smile:
			line(a,Vector2(.192*s,.374),.197,.039 if smile else -.014,.016,INK,.013,.008*s)
		if farmer:continue
		if waves:
			if role=="customer" and variant==3:
				for n in 3:
					var z:=.138-.186*n
					var trace:=[Vector3(.252*s,.814,z),Vector3(.472*s,.581,z),Vector3(.427*s,.316,z-.028),Vector3(.522*s,.227,z-.031),Vector3(.368*s,.106,z-.051)]
					var first_curl:int=a.verts.size()
					wave(a,trace,.127,.144,hair.darkened(.053*n))
					for i in range(first_curl,a.verts.size()):a.dye[i].x=0.
				a.puff(Vector3(.433*s,.234,.022),Vector3(.252,.25,.351),hair)
				continue
			for n in 3:
				var start:=Vector3(s*(.339+.028*n),.791,.159-.169*n)
				var end:=Vector3(s*(.394-.042*n),.024-.017*n,.192-.202*n)
				lock(a,start,end,.138+.009*n,.099*s,.163,hair.lightened(.026*(2-n)))
			a.puff(Vector3(.433*s,.137,-.025),Vector3(.334,.261,.459),hair,.34*s)
			lock(a,Vector3(.355*s,.585,.247),Vector3(.544*s,.048,.224),.076,.048*s,.091,hair.lightened(.041))
		else:
			a.puff(Vector3(.416*s,.509,.161),Vector3(.17,.359,.245),hair,-.2*s)
	if role=="seller":
		for s in [-1,1]:
			for n in 9:
				var at:=Vector3(s*(.454+.097*sin(n*.804)),.241+.064*n,.137-.063*(n%5))
				a.puff(at,Vector3(.302,.281,.306),hair.lightened(.025*(n%3)))
				if n%3==0:lock(a,at+Vector3.UP*.074,at+Vector3(0.,-.131,.1),.093,.092*s,.102,hair.lightened(.058))
	if role=="driver" or role=="customer" and variant in [1,11]:
		var silver:=(role=="driver" or variant==11)
		var wax:=Color("#e9c2a8") if silver else Color("#42221a")
		for side in [-1,1]:
			var first:int=a.verts.size()
			a.puff(Vector3(.113*side,.211,.395),Vector3(.287,.085,.097),wax,.165*side)
			for i in range(first,a.verts.size()):
				var p:Vector3=a.verts[i]
				var q:=absf(p.x)
				p.z-=.78*q*q
				p.y+=.028*smoothstep(.18,.26,q)
				a.verts[i]=p
				var tex:=Vector2(1300.+p.x*102.,82.-(p.y-.211)*54.-p.x*21.)
				if role=="customer":
					tex=Vector2(892.+p.x*74.,97.-(p.y-.211)*79.-p.x*14.) if variant==1 else Vector2(1382.+p.x*74.,576.-(p.y-.211)*56.-p.x*21.)
				a.paint(i,tex,.67,.34)
	if role=="kettle" or role=="customer" and variant in [6,9]:
		var beard:=hair.darkened(.041)
		var chin_start:int=a.verts.size()
		a.form(Vector3(0,0,.083),[[-.032,.023,.043],[.001,.164,.223],[.051,.255,.286],[.097,.306,.297],[.127,.361,.228],[.178,.396,.224],[.214,.398,.212]],beard,24)
		for i in range(chin_start,a.verts.size()):
			var p:Vector3=a.verts[i]
			p.y+=.041*absf(p.x)-.019
			p.z+=.021*cos(42.*p.x)
			a.verts[i]=p
			a.colors[i]=beard.lightened(.053+.049*cos(48.*p.x))
	if role=="customer" and variant in [3,6] or role=="perfume":
		spectacles(a,Color("#d6842d") if role=="perfume" else Color("#5b3021"))
		if role=="customer" and variant==3 and not (smile or blink):
			for side in [-1,1]:
				var x:float=.179*side+.011
				var eye:=Vector3(x,.382,Couture.depth(x,.382)+.012)
				a.shape("round",eye,Vector3(.099,.104,.033),Color("#573125"),Vector3(0,side*.365,0))
				a.shape("petal",eye+Vector3(.002,.003,.018),Vector3(.063,.074,.021),INK)
				a.shape("petal",eye+Vector3(-.011,.023,.032),Vector3(.022,.023,.015),IVORY)
	if role=="customer" and variant==3 and mood!="sad":
		guest_smile(a,smile)
	if mood=="sad":line(a,Vector2(0,.162),.184,.05,.016,Color("#a73b37"),.015)
	if farmer:
		bob(a,hair)
		return
	if waves:
		wave_guest(a,-1,hair)
		wave_guest(a,1,hair)
		return
	a.puff(Vector3(-.19,.71,.347),Vector3(.526,.223,.236),hair.lightened(.044),.388)
	a.puff(Vector3(.211,.69,.339),Vector3(.433,.198,.25),hair,-.363)

# The printed mouth on this small portrait has too few pixels for the
# gallery zoom. Fit the lip, teeth and tongue directly to the cheek curve.
static func guest_smile(a,joy:bool)->void:
	var first:int=a.verts.size()
	var bands:=[[-.125,"dc735a",.004],[-.061,"ef7862",.009],[.0,"b7443d",.009],
		[.042,"642323",.007],[.123,"ab343d",.006],[.201,"ed6d66",.006],
		[.247,"9b3341",.006],[.308,"431b22",.005],[.536,"391721",.005],
		[.584,"401e21",.006],[.607,"fce5cc",.008],[.782,"fff9e8",.009],
		[.867,"ffe6ce",.008],[.912,"742428",.008],[1.0,"a53d33",.007],[1.074,"e3785b",.004]]
	var rows:=bands.size()
	for i in 23:
		var u:float=(i-11)/11.
		var gap:=1.-.997*u*u
		var x:=u*(.146 if joy else .131)
		var upper:=.195-.024*gap
		var opening:=gap*(.083 if joy else .063)
		for j in rows:
			var band=bands[j]
			var y:float=upper+(band[0]-1.)*opening
			var z:float=Couture.depth(x,y)+.006+band[2]*gap
			var color:=Color(band[1])
			if j in [10,11,12]:color=color.lerp(Color("#602324"),smoothstep(.616,.948,absf(u)))
			elif j in [3,4,5,6]:color=color.lerp(Color("#46191d"),smoothstep(.331,.591,absf(u)))
			a.verts.append(Vector3(x,y,z))
			a.normals.append(Vector3(1.95*x,.15 if j<3 else -.06,1.).normalized())
			a.colors.append(color)
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,.83)
			if i and j:
				var v:=first+i*rows+j
				a.indices.append_array(PackedInt32Array([v,v-1,v-rows-1,v,v-rows-1,v-rows]))

static func spectacles(a,tone:Color)->void:
	for side in [-1,1]:
		var first:int=a.verts.size()
		for i in 29:
			var t:=TAU*i/28.
			var x:float=.191*side+.152*cos(t)
			var y:=.388+.133*sin(t)
			var z:=Couture.depth(x,y)+.036
			for j in 6:
				var q:=TAU*j/6.
				var n:=Vector3(cos(t)*cos(q),sin(t)*cos(q),sin(q))
				a.verts.append(Vector3(x,y,z)+n*.0115)
				a.colors.append(tone.lightened(.11+.09*sin(t)))
				a.normals.append(n)
			if i:join(a,first+(i-1)*6,6)
		var bar:=Vector3(side*.384,.402,.211)
		a.shape("round",bar,Vector3(.028,.026,.267),tone,Vector3(0,-side*.327,0))
		a.shape("petal",Vector3(.342*side,.407,.335),Vector3(.041,.032,.028),GOLD)
	line(a,Vector2(.0,.384),.093,.026,.011,tone,.048)

static func wave_guest(a,side:int,hair:Color)->void:
	var start:int=a.verts.size()
	var path:=[Vector3(.082,.737,.277),Vector3(.053*side,.628,.41),Vector3(.232*side,.569,.434),Vector3(.402*side,.497,.279),Vector3(.508*side,.378,.172)]
	wave(a,path,.108,.107,hair)
	path[0].y-=.129
	path[1].y-=.111
	path[2].y-=.102
	path[3].y-=.091
	path[3].z+=.046
	wave(a,path,.048,.061,hair.lightened(.054))
	for i in range(start,a.verts.size()):a.dye[i].x=0.

# Curved straw brim in concentric woven rows. The ribbon and piping use
# the same profile to avoid an extra material or transparent layer.
static func straw(a,style:="classic")->void:
	var rows:=[
		[.694,.02,.02],[.68,.521,.477],[.651,.845,.759],[.661,.889,.807],
		[.694,.889,.807],[.701,.84,.772],[.714,.805,.725],[.727,.766,.69],
		[.740,.728,.66],[.752,.68,.622],[.772,.619,.572],[.79,.565,.53],
		[.795,.562,.523],[.806,.562,.522],[.925,.524,.489],[.937,.514,.48],
		[.941,.506,.469],[.97,.496,.456],[1.016,.466,.437],[1.059,.436,.396],
		[1.096,.399,.364],[1.129,.35,.321],[1.159,.291,.265],[1.182,.215,.194],
		[1.201,.13,.115],[1.208,.001,.001]]
	var first:int=a.verts.size()
	# Lay out straw spirals in the same vertex stream as the ribbon.
	# Signed UV2.y values below -2 store distance across the woven rows.
	var woven:=[.0,.515,.853,.897,.925,.97,1.008,1.048,1.09,1.14,1.202,1.26,
		1.263,1.272,1.4,1.414,1.42,1.452,1.506,1.558,1.61,1.676,1.76,1.844,1.94,2.067]
	a.form(Vector3.ZERO,rows,Color("#ebb14c"),52)
	for row in rows.size():
		for k in 52:
			var idx:=first+row*52+k
			var angle:=TAU*k/52.
			var p:Vector3=a.verts[idx]
			var flex:=smoothstep(.527,.878,Vector2(p.x,p.z).length())
			p.y+=flex*(.078*sin(angle*2.+.36)+.071*sin(angle)+.016*cos(angle*3.))
			if row>=16:p.y+=.036*smoothstep(.945,1.19,p.y)
			var n:Vector3=a.normals[idx]
			var dr:=.062*sin(angle*2.+.36)+.053*sin(angle)+.022*cos(angle*3.)
			n-=Vector3(cos(angle),0,sin(angle))*n.y*dr*flex*3.4
			a.normals[idx]=n.normalized()
			a.verts[idx]=p
			var col:=Color("#df8938") if row%2==0 else Color("#f8b660")
			if row<3:col=Color("#904515") if row<2 else Color("#d58835")
			if row in [3,4]:col=Color("#ffdb84")
			if row in [12,15]:col=Color("#9a2527")
			if row in [13,14]:col=Color("#e14837") if row==14 else Color("#c22b29")
			var thread:=.028 if (k+row)%2==0 else 0.
			a.colors[idx]=col.lightened(thread)
			var tex:=Vector2(820+p.x*29.,60.+6.*p.z+4.*sin(angle*9.))
			if row in [12,13,14,15]:
				tex=Vector2(820+p.x*54.,88.-(p.y-.796)*72.)
			elif row>=16:tex.y=72.-(p.y-.941)*94.
			elif row<4:tex=Vector2(818+p.x*18.,58.+p.z*5.)
			var strength:=.157 if row<5 else .513
			var ribbon:=row in [12,13,14,15]
			match style:
				"blossom":
					tex=Vector2(350.+38.*p.x,39.-(p.y-1.024)*45.)
					if ribbon:tex=Vector2(338.+58.*p.x,70.+p.x*16.)
					a.colors[idx]=Color("#d54a64") if ribbon else col
				"marine":
					tex=Vector2(1210.+41.*p.x,43.-(p.y-1.024)*34.-p.x*12.)
					if ribbon:tex=Vector2(1227.+51.*p.x,64.-p.x*14.)
					a.colors[idx]=Color("#2f4274") if ribbon else col
				"honey":
					tex=Vector2(779.+22.*p.x,38.-(p.y-1.024)*35.)
					a.colors[idx]=Color("#ffb22d")
				"apiary":
					tex=Vector2(903.+11.*p.x,525.-(p.y-1.)*7.)
					a.colors[idx]=Color("#ffb22d")
				"olive":
					tex=Vector2(276.+30.*p.x,28.-(p.y-1.)*23.)
					a.colors[idx]=Color("#586329") if row<3 or ribbon else Color("#abb546")
				"summer":
					tex=Vector2(362.+23.*p.x,575.-(p.y-1.)*23.-p.x*9.)
					if ribbon:strength=.0
			a.paint(idx,tex,strength,-2.-woven[row])
	if style in ["honey","blossom","apiary"]:return
	var flower:=Vector3(.335,.919,.427)
	if style in ["olive","marine","summer"]:flower.x*=-1.
	for i in 8:
		var t:=TAU*i/8.
		var at:=flower+(Vector3(-.15,.948,-.23)*sin(t)+Vector3(.83,0,-.561)*cos(t))*.101
		var first_petal:int=a.verts.size()
		a.puff(at,Vector3(.148,.107,.099),Color("#fff8ef"))
		var orient:=Basis(Vector3.UP,.609)*Basis(Vector3.RIGHT,-.31)*Basis(Vector3.BACK,t)
		for n in range(first_petal,a.verts.size()):
			a.verts[n]=at+orient*(a.verts[n]-at)
			a.normals[n]=orient*a.normals[n]
			var depth:float=a.normals[n].dot(Vector3(.57,.45,.69))
			a.colors[n]=Color("#dd8c75").lerp(Color("#fffaf2"),clampf(.66+depth*.46,.0,1.))
	a.puff(flower+Vector3(.035,.011,.046),Vector3(.132,.129,.124),GOLD)
	a.shape("petal",flower+Vector3(.047,.042,.093),Vector3(.041,.045,.032),Color("#ffe576"))

# Rounded rectangle in polar coordinates. The previous parameterisation
# had a single long panel across the centre of each basket wall.
static func willow_point(angle:float)->Vector2:
	var c:=cos(angle)
	var s:=sin(angle)
	var w:=pow(c*c*c*c+s*s*s*s,-.25)
	return Vector2(c*w,s*w)

static func willow_normal(p:Vector2)->Vector3:
	return Vector3(p.x*p.x*p.x,0.,p.y*p.y*p.y*1.41).normalized()

static func weave(a)->void:
	var oak:=Color("#783e1c")
	var rim:=Color("#efab58")
	const N:=56
	for i in 8:
		var first:int=a.verts.size()
		var base:=.071+i*.057
		var rx:=.435+i*.021
		var rz:=.272+i*.014
		for row in 4:
			for k in N:
				var p:=willow_point(TAU*k/N)
				var normal:=willow_normal(p)
				var twist:=k*PI*.5+i*PI
				var offset:float=[-.019,.005,.009,-.018][row]+.012*cos(twist)
				var dy:float=[0.,.011,.05,.06][row]
				a.verts.append(Vector3(p.x*(rx+offset),base+dy+.002*sin(k*2.+i),p.y*(rz+offset)))
				a.normals.append((normal+Vector3.UP*(row-1.6)*.47+normal.cross(Vector3.UP)*.206*sin(twist)).normalized())
				var glow:float=[.01,.475,.813,.238][row]+.102*cos(twist)+.076*sin(7.*i+3.*k)
				a.colors.append(oak.lerp(rim,glow))
			if row:join(a,first+(row-1)*N,N)
	# Upright splints pass behind and in front of alternate willow rows.
	for k in range(0,N,2):
		var first:int=a.verts.size()
		for h in 8:
			for j in 4:
				var p:=willow_point(TAU*(k+(j-1.5)*.299)/N)
				var normal:=willow_normal(p)
				var q:=cos(k*PI*.5+h*PI)
				var lift:=.012-.024*q-(.016 if j in [0,3] else .0)
				var y:=.099+.057*h
				a.verts.append(Vector3(p.x*(.435+h*.021+lift),y,p.y*(.272+h*.014+lift)))
				a.normals.append((normal+normal.cross(Vector3.UP)*.356*(1.5-j)).normalized())
				a.colors.append(oak.lerp(rim,.626-.145*q if j in [1,2] else .145))
				if h and j:
					var v:=first+h*4+j
					a.indices.append_array(PackedInt32Array([v,v-1,v-5,v,v-5,v-4]))
	var edge:int=a.verts.size()
	var rim_rows:=[[.066,.001,.001],[.066,.421,.265],[.503,.523,.304],[.52,.565,.35],[.544,.599,.376],[.57,.602,.378],[.588,.585,.366],[.59,.544,.324],[.577,.519,.306],[.532,.503,.29],[.105,.381,.201],[.101,.001,.001]]
	for n in rim_rows.size():
		var row=rim_rows[n]
		for k in N:
			var p:=willow_point(TAU*k/N)
			var sense:float=[0.,.73,1.,1.,1.,1.,.6,0.,-.66,-1.,-.66,0.][n]
			var wrap:=.005 if k%4==0 else .0
			a.verts.append(Vector3(p.x*(row[1]-wrap),row[0],p.y*(row[2]-wrap)))
			var y:=sqrt(1.-sense*sense)*(-1. if n<=1 else 1.)
			a.normals.append(willow_normal(p)*sense+Vector3.UP*y)
			var hue:float=[.02,.08,.165,.09,.63,.843,.976,.876,.648,.24,.14,.12][n]
			a.colors.append(oak.lerp(rim,hue).darkened(.246 if k%4==0 else .0))
		if n:join(a,edge+(n-1)*N,N)
	for s in [-1,1]:
		# Two curved leather handles wrap from the rim into the shoulder.
		var first:int=a.verts.size()
		var strap:=[[.115,.296],[.472,.398],[.548,.393],[.589,.403],[.629,.447],[.675,.519],[.707,.613]]
		for i in strap.size():
			var p=strap[i]
			for k in 8:
				var t:=TAU*k/8.
				a.verts.append(Vector3(s*.191+.055*cos(t),p[0],p[1]+.027*sin(t)))
				a.normals.append(Vector3(cos(t),-.28*sin(t),sin(t)).normalized())
				a.colors.append(oak.lightened(.178 if k in [1,4,5,7] else .018))
			if i:join(a,first+(i-1)*8,8)
		a.shape("box",Vector3(s*.269,.299,-.35),Vector3(.077,.468,.056),oak,Vector3(-.186,0,0))
		a.puff(Vector3(s*.269,.422,-.401),Vector3(.057,.061,.029),GOLD)
		a.puff(Vector3(s*.269,.118,-.348),Vector3(.056,.059,.028),GOLD)

# Revolve the sleeve and forearm along the local X axis of the rest pose.
# A proper rotation keeps the winding identical on either side of the rig.
static func sleeve(a,side:int,rows:Array,dye:Color)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,rows,dye,14)
	var rot:=Basis(Vector3.BACK,-side*PI*.5)
	for j in range(start,a.verts.size()):
		a.verts[j]=rot*a.verts[j]+Vector3(0,1.107,-.004)
		a.normals[j]=rot*a.normals[j]

# Double skinning across the cuff and wrist keeps the hand, cloth and arm
# together as the hand-off and picking clips bend the elbow.
static func joint(a,sk:Skeleton3D,start:int,bone:String,from:float,to:float)->void:
	var other:=sk.find_bone(bone)
	for k in range(start,a.verts.size()):
		var amount:=1.-smoothstep(from,to,absf(a.verts[k].x))
		a.bone_ids[k*4+1]=other
		a.weights[k*4+1]=amount
		a.weights[k*4]=1.-amount

# The palm is a flattened continuation of the wrist. The fingers close
# towards it in successively deeper arcs, with the thumb in opposition.
static func hand_form(a,side:int,skin:Color,glove:=false)->void:
	var start:int=a.verts.size()
	var palm:=[[.741,.044,.05],[.771,.051,.056],[.793,.056,.069],[.815,.053,.077],[.837,.046,.078],[.85,.034,.069],[.858,.015,.045],[.859,.001,.006]]
	sleeve(a,side,palm,skin)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		var q:=smoothstep(.77,.855,absf(p.x))
		p.y-=.016*q
		p.z+=.01*(1.-q)
		a.verts[i]=p
		a.colors[i]=skin.darkened(.098*q).lightened(.04*maxf(0.,a.normals[i].y))
	var base:=Color("#ce4c42") if not glove else skin.darkened(.295)
	var rotation:=Basis(Vector3.BACK,-side*PI*.5)
	for j in 5:
		var first:int=a.verts.size()
		var thumb:=j==4
		var length:float=[.092,.1,.092,.075,.088][j]
		var width:float=[.021,.021,.02,.018,.026][j]
		var curve:=.033+j*.006
		var rows:=[]
		for sample in [[0.,1.26],[.22,1.08],[.43,.992],[.491,.938],[.591,.989],[.803,.906],[.912,.77],[.98,.424],[1.,.026]]:
			rows.append([sample[0]*length,width*sample[1],width*sample[1]*.964])
		a.form(Vector3.ZERO,rows,skin,8)
		for i in range(first,a.verts.size()):
			var p:Vector3=a.verts[i]
			var t:=p.y/length
			var offset:=Vector3(.833*side,1.089,.054-j*.038)
			offset.y-=curve*t*t+.004*j
			offset.z+=.008*(1.-j)*sin(PI*t*.87)
			if thumb:
				offset=Vector3(.765*side,1.084-.047*sin(t*PI*.64),.034+.056*sin(t*PI*.74))
			var bend:=Basis(Vector3.BACK,-side*(.14+.66*t))
			if thumb:bend=Basis(Vector3.UP,side*(t-.795))*Basis(Vector3.BACK,side*(t-.581))
			a.verts[i]=offset+rotation*Vector3(0,p.y,0)+bend*rotation*Vector3(p.x,0,p.z)
			a.normals[i]=bend*rotation*a.normals[i]
			var tint:=.09+.18*(1.-smoothstep(0.,.31,t))+.067*smoothstep(.72,.94,t)
			var nail:=smoothstep(.61,.78,t)*(1.-smoothstep(.912,.981,t))*smoothstep(.4,.96,a.normals[i].y)
			a.colors[i]=skin.lerp(base,tint).lightened(nail*(.05 if glove else .24))

	# A slight pronation avoids the edge-on paddle silhouette from above.
	var wrist:=Vector3(.786*side,1.107,0.)
	var twist:=Basis(Vector3.RIGHT,-side*.328)
	for i in range(start,a.verts.size()):
		var amount:=smoothstep(.767,.815,absf(a.verts[i].x))
		var v:Vector3=a.verts[i]-wrist
		a.verts[i]=wrist+v.lerp(twist*v,amount)
		a.normals[i]=twist*a.normals[i]

# Puffed gathered linen, finished with a folded cuff. Five small pleats
# are centred on the gathered edge rather than repeated along the arm.
static func blouse(a,side:int,linen:Color,edge:Color)->int:
	var arm:int=a.verts.size()
	sleeve(a,side,[[.147,.044,.042],[.173,.096,.091],[.21,.119,.118],[.256,.125,.129],[.308,.125,.132],[.354,.142,.144],[.391,.147,.145],[.423,.141,.133],[.447,.122,.11],[.453,.09,.092]],linen)
	var cuff:int=a.verts.size()
	sleeve(a,side,[[.431,.093,.1],[.436,.11,.11],[.445,.121,.121],[.456,.121,.12],[.497,.107,.107],[.505,.1,.102],[.506,.081,.082]],edge)
	for i in range(arm,a.verts.size()):
		var p:Vector3=a.verts[i]
		var t:=atan2(p.y-1.107,p.z+.004)
		var pleat:=sin(t*5.+absf(p.x)*10.)
		var fold:=.049*smoothstep(.243,.426,absf(p.x))*pleat if i<cuff else .012*pleat
		p.y+=(p.y-1.107)*fold
		p.z+=p.z*fold
		p.x+=.009*side*cos(t*2.-.4)
		a.verts[i]=p
		a.colors[i]=a.colors[i].darkened(.14-.11*pleat if i<cuff else .02)
	return cuff

# Curved braces follow the front panel, turn over the shoulder and join
# the belt at the back. A rolled seam catches light on both margins.
static func braces(a,side:int,dye:Color,wide:=false)->void:
	var first:int=a.verts.size()
	var profile:=[[.71,.105,-.2],[.816,.125,-.189],[.98,.156,-.192],[1.098,.177,-.181],[1.166,.177,-.15],[1.189,.177,-.098],[1.202,.176,.0],[1.196,.177,.09],[1.171,.174,.144],[1.124,.169,.18],[1.047,.157,.206],[.997,.15,.217],[.986,.15,.213]]
	for i in profile.size():
		var p=profile[i]
		var prev=profile[maxi(0,i-1)]
		var next=profile[mini(i+1,profile.size()-1)]
		var out:=Vector3(0,next[2]-prev[2],prev[0]-next[0]).normalized()
		var base:=Vector3(p[1]*side,p[0],p[2])
		if wide:base+=Vector3(.023*side,0.,.0)+out*.014
		for j in 8:
			var u:float=[-1.,-.91,-.76,-.57,.57,.76,.91,1.][j]
			var raise:float=[-.021,.001,.0035,.004,.004,.0035,.001,-.021][j]
			a.verts.append(base+out*raise+Vector3.RIGHT*u*.044)
			a.normals.append((out+Vector3.RIGHT*(u*.19+pow(u,7.))).normalized())
			var seam:=dye.lerp(Color("#deb072"),.34) if j in [2,5] else dye
			a.colors.append(seam.darkened(.26 if j in [0,7] else .0))
			if i and j:
				var k:=first+i*8+j
				a.indices.append_array(PackedInt32Array([k,k-1,k-9,k,k-9,k-8]))

# Tailored silhouette on the original joints. The pants overlap below the
# knees so the fabric remains continuous through running and harvesting.
static func workwear(a,sk:Skeleton3D,denim:Color,linen:Color,shoe:Color,red:Color,outfit:int,custom:Array)->void:
	var skin:=Color("#f7ad83")
	var seam:=denim.lightened(.21)
	var copper:=Color("#ffb243")
	var roll:=Color("#efd1aa") if outfit!=2 else linen.darkened(.11)
	var pants:Color=[denim,Color("#343342"),Color("#e4c49d"),denim][outfit]
	if custom[2]>=0:pants=denim
	if outfit==3 and custom[3]<0:shoe=Color("#fff0d9")
	var denim_mix:=.82 if custom[2]<0 else .19
	var shirt_mix:=.69 if custom[1]<0 else .114
	var boot_mix:=.95 if custom[3]<0 else .19
	var hand:=skin if outfit!=2 else Color("#ffb02e")
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var x:float=.171*side
		var knee:=Vector3(x,0,0)
		var upper:int=a.verts.size()
		a.form(knee,[[.146,.092,.098],[.19,.119,.125],[.239,.124,.13],[.261,.119,.127],[.279,.127,.13],[.292,.124,.132],[.317,.128,.139],[.361,.133,.139],[.414,.138,.146],[.489,.149,.161],[.533,.151,.167],[.589,.126,.136],[.624,.074,.08]],pants,18)
		a.bind_to(sk,"upperleg"+suffix)
		# One continuous shell bends over the knee. The pose lengthens
		# the lower leg, so counter its translation in rest coordinates.
		trouser(a,sk,upper,x,outfit,denim_mix,suffix)
		var cuff:int=a.verts.size()
		a.form(knee,[[.174,.116,.117],[.178,.142,.144],[.189,.147,.152],[.226,.145,.15],[.239,.138,.149],[.24,.124,.135]],roll,14)
		for i in range(cuff,a.verts.size()):
			var p:Vector3=a.verts[i]
			var u:float=(p.x-x)/.148
			var v:float=(.24-p.y)/.066
			var px:Vector2=[Vector2(758.+33.*u,772.+31.*v),Vector2(240.+28.*u,780.+27.*v+7.*u),Vector2(695.+27.*u,819.+17.*v),Vector2(1225.+37.*u,732.+32.*v)][outfit]
			a.paint(i,px,.77)
			p.y-=.062
			a.verts[i]=p
		a.bind_to(sk,"lowerleg"+suffix)
		# Rounded boot toe, stacked sole and warm leather eyelet facings.
		var toe:=Vector3(x,0,.048)
		a.form(toe,[[.003,.01,.01],[.004,.116,.174],[.012,.133,.195],[.033,.136,.2],[.043,.132,.196],[.05,.11,.15]],shoe.darkened(.46),14)
		var leather:int=a.verts.size()
		a.form(toe,[[.036,.123,.19],[.045,.136,.2],[.052,.137,.198],[.067,.135,.196],[.098,.124,.183],[.12,.107,.144],[.144,.071,.085],[.15,.016,.026]],shoe,16)
		a.form(Vector3(x,0,-.013),[[.064,.124,.121],[.134,.109,.114],[.182,.112,.118],[.203,.118,.123],[.235,.117,.123],[.237,.106,.114]],shoe,14)
		for i in range(leather,a.verts.size()):
			var p:Vector3=a.verts[i]
			var u:float=(p.x-x)/.136
			var v:float=clampf((.19-p.y)/.15,.0,1.)
			var px:=Vector2((757. if side<0 else 866.)+19.*u,806.+87.*v)
			if outfit in [1,2]:px=Vector2(694.+21.*u-10.*v,840.+85.*v)
			if outfit==3:px=Vector2(1291.+33.*u,895.+37.*v)
			a.paint(i,px,boot_mix*smoothstep(-.032,.098,p.z))
		for j in 3:
			a.shape("box",Vector3(x,.116+j*.023,.199-j*.033),Vector3(.108,.009,.014),Color("#f8eaca") if outfit==3 else Color("#d4843b"),Vector3(-.2,.47*side*(j%2-.5),0))
		a.bind_to(sk,"foot"+suffix)
		var arm:int=a.verts.size()
		var rolled:=blouse(a,side,linen,linen.darkened(.079))
		for i in range(arm,a.verts.size()):
			var p:Vector3=a.verts[i]
			var v:float=clampf((absf(p.x)-.24)/.222,0.,1.)
			var u:=clampf((p.y-1.107)/.145,-1.,1.)
			var px:Vector2=[Vector2(749.+u*12.-v*10.,293.+v*78.),Vector2(203.+u*14.-v*18.,294.+v*64.),Vector2(722.+u*18.-v*26.,287.+v*80.),Vector2(1221.+u*21.-v*46.,282.+v*76.+u*6.)][outfit]
			if i>=rolled:
				px=Vector2(743.+u*14.,359.+(v-.716)*39.+u*3.) if outfit==0 else Vector2(1181.+u*14.,356.+(v-.72)*29.+u*3.)
			a.paint(i,px,shirt_mix if outfit!=3 else minf(1.,shirt_mix*1.52))
		a.bind_to(sk,"upperarm"+suffix)
		var forearm:int=a.verts.size()
		if outfit==2:
			sleeve(a,side,[[.391,.095,.105],[.56,.123,.123],[.658,.105,.106],[.704,.096,.095]],linen)
			sleeve(a,side,[[.626,.111,.111],[.68,.112,.112],[.77,.093,.092],[.82,.095,.094]],hand)
		else:sleeve(a,side,[[.408,.05,.058],[.45,.077,.081],[.479,.081,.083],[.529,.083,.086],[.578,.076,.079],[.639,.065,.067],[.694,.054,.056],[.743,.048,.052],[.775,.049,.048]],skin)
		a.bind_to(sk,"lowerarm"+suffix)
		joint(a,sk,forearm,"upperarm"+suffix,.413,.526)
		var palm:int=a.verts.size()
		hand_form(a,side,hand,outfit==2)
		a.bind_to(sk,"hand"+suffix)
		joint(a,sk,palm,"lowerarm"+suffix,.736,.801)
	var hem:int=a.verts.size()
	a.form(Vector3.ZERO,[[.457,.028,.034],[.471,.121,.092],[.489,.221,.137],[.538,.29,.176],[.629,.302,.199],[.708,.271,.199],[.76,.241,.179]],pants,22)
	hip_seams(a,hem,outfit,denim_mix)
	a.bind_to(sk,"hips")
	var bodice:int=a.verts.size()
	a.form(Vector3.ZERO,[[.553,.246,.191],[.645,.276,.203],[.742,.236,.17],[.82,.229,.166],[.948,.259,.196],[1.,.276,.209],[1.078,.27,.198],[1.14,.246,.176],[1.199,.16,.135],[1.22,.02,.02]],linen,22)
	for i in range(bodice,a.verts.size()):
		var p:Vector3=a.verts[i]
		var u:float=p.x/.284
		var v:float=clampf((1.17-p.y)/.17,.0,1.)
		var px:Vector2=[Vector2(744.+u*13.,301.+v*48.),Vector2(300.+u*18.,317.+v*43.),Vector2(779.+u*11.,266.+v*25.),Vector2(1214.+u*20.-v*36.,290.+v*67.+u*4.)][outfit]
		a.paint(i,px,shirt_mix if outfit!=3 else minf(1.,shirt_mix*1.52))
	var waist:int=a.verts.size()
	a.form(Vector3.ZERO,[[.524,.299,.189],[.59,.316,.212],[.644,.291,.21],[.729,.252,.189],[.759,.249,.179]],pants,22)
	hip_seams(a,waist,outfit,denim_mix)
	var belt:int=a.verts.size()
	a.form(Vector3.ZERO,[[.692,.284,.228],[.699,.287,.232],[.746,.276,.218],[.753,.264,.198]],Color("#704126") if outfit==2 else denim.darkened(.136),22)
	for i in range(belt,a.verts.size()):
		var p:Vector3=a.verts[i]
		var px:Vector2=[Vector2(817.+p.x*160.,390.+(.753-p.y)*261.),Vector2(276.+p.x*120.,376.+(.756-p.y)*395.),Vector2(818.+p.x*153.,425.+(.756-p.y)*682.),Vector2(1318.+p.x*137.,413.+(.756-p.y)*360.)][outfit]
		a.paint(i,px,denim_mix)
	if outfit==1:
		kimono(a,linen,red,shirt_mix)
		waist_fit(a,bodice)
		a.bind_to(sk,"chest")
		return
	# Curved bib panels and pocket follow the chest instead of a flat block.
	for pocket in [false,true]:
		var first:int=a.verts.size()
		for j in 7:
			var t:=j/6.
			for i in 13:
				var u:float=(i-6)/6.
				var y:=.729+t*.292
				var x:=u*(.202-.035*t)
				if pocket:
					y=.767+.139*t+.036*absf(u)*(1.-t)
					x=u*.104
				var z:=.199+.036*smoothstep(.777,.99,y)-1.06*x*x+(.017 if pocket else 0.)
				a.verts.append(Vector3(x,y,z))
				a.normals.append(Vector3(2.12*x,-.128,1.).normalized())
				a.colors.append(seam if j==6 or i in [0,12] else (denim.lightened(.085) if pocket else denim))
				var px:=Vector2(817.+u*38.,388.-t*86.)
				if pocket:px=Vector2(817.+u*25.,368.-t*44.-10.*absf(u)*(1.-t))
				if outfit==2:
					px=Vector2(801.+u*35.,368.-t*69.)
					if pocket:px=Vector2(811.+u*26.,371.-t*61.)
				elif outfit==3:
					px=Vector2(1327.+u*28.,406.-t*82.)
					if pocket:px=Vector2(1333.+u*26.,400.-t*67.)
				if not pocket:
					if outfit==0:px=Vector2(786.+u*2.,381.-t*59.)
					if outfit==2:px=Vector2(774.+u*3.,362.-t*47.)
					if outfit==3:px=Vector2(1299.+u*3.,391.-t*48.)
				a.paint(a.verts.size()-1,px,minf(denim_mix*1.24,1.) if pocket else denim_mix*.76)
				if i and j:
					var v:=first+j*13+i
					a.indices.append_array(PackedInt32Array([v,v-14,v-1,v,v-13,v-14]))
	for pin in [-1,1]:
		var strap:=denim if outfit!=2 else Color("#8a4827")
		braces(a,pin,strap)
		a.puff(Vector3(.15*pin,1.003,.222),Vector3(.078,.08,.037),copper)
		a.shape("petal",Vector3(.15*pin,1.012,.238),Vector3(.038,.039,.018),Color("#ffeaa8"))
		a.shape("petal",Vector3(.21*pin,.738,.117),Vector3(.04,.04,.031),copper)
	var cord:int=a.verts.size()
	a.form(Vector3.ZERO,[[1.136,.122,.123],[1.175,.128,.129],[1.264,.122,.128],[1.335,.108,.115]],skin,16)
	a.form(Vector3.ZERO,[[1.116,.152,.14],[1.153,.209,.182],[1.182,.205,.178],[1.211,.162,.148],[1.211,.125,.127]],red,22)
	a.puff(Vector3(-.067,1.106,.215),Vector3(.084,.15,.062),red,-.75)
	a.puff(Vector3(.073,1.096,.219),Vector3(.08,.174,.061),red,.66)
	a.puff(Vector3(0,1.151,.229),Vector3(.106,.098,.099),red.lightened(.122))
	for i in range(cord+64,a.verts.size()):
		var p:Vector3=a.verts[i]
		var px:Vector2=[Vector2(817.+71.*p.x,269.+(.1+1.056-p.y)*62.),Vector2.ZERO,Vector2(778.+p.x*109.,244.+(1.16-p.y)*49.),Vector2(1309.+p.x*96.,260.+(1.156-p.y)*122.)][outfit]
		a.paint(i,px,.73 if custom[4]<0 else .08)
	waist_fit(a,bodice)
	a.bind_to(sk,"chest")

static func trouser(a,sk:Skeleton3D,first:int,x:float,outfit:int,strength:float,suffix:String)->void:
	var lower:=sk.find_bone("lowerleg"+suffix)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var u:float=(p.x-x)/.152
		var v:float=clampf((.587-p.y)/.393,0.,1.)
		var px:=Vector2(777.+u*22.-v*11.,474.+v*284.)
		if x>0.:px=Vector2(859.+u*25.+v*2.,474.+v*284.)
		if outfit==1:px=Vector2(322.+u*18.-v*76.,565.+v*192.)
		elif outfit==2:px=Vector2(744.+u*32.-v*41.,502.+v*302.)
		elif outfit==3:px=Vector2(1325.+u*26.-v*96.,479.+v*242.)
		a.paint(i,px,strength)
		var weight:=1.-smoothstep(.249,.358,p.y)
		a.bone_ids[i*4+1]=lower
		a.weights[i*4+1]=weight
		a.weights[i*4]=1.-weight
		p.y+=.108*(weight-1.+smoothstep(.277,.565,p.y))-.097*(1.-smoothstep(.16,.31,p.y))
		a.verts[i]=p

static func hip_seams(a,first:int,outfit:int,strength:float)->void:
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var v:=clampf((.722-p.y)/.22,0.,1.)
		var px:Vector2=[Vector2(816.+p.x*196.,408.+75.*v),Vector2(320.+p.x*69.,547.+32.*v),Vector2(794.+p.x*178.,459.+74.*v),Vector2(1320.+p.x*109.,435.+63.*v)][outfit]
		if p.z<0. and outfit==0:px=Vector2(1251.+p.x*143.,457.+v*44.)
		a.paint(i,px,strength*smoothstep(.061,.119,absf(p.z)))

static func waist_fit(a,first:int)->void:
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.y+=.136*(1.-smoothstep(.678,1.106,p.y))
		a.verts[i]=p

static func kimono(a,linen:Color,ribbon:Color,strength:float)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,[[.423,.395,.287],[.437,.402,.292],[.522,.378,.265],[.667,.325,.247],[.736,.288,.226],[.79,.275,.208],[.986,.284,.218],[1.095,.272,.2],[1.171,.196,.163]],linen,32)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		var px:=Vector2(295.+p.x*84.,325.+(1.-p.y)*92.)
		if p.y<.74:px=Vector2(331.+p.x*117.,534.-(p.y-.423)*345.)
		a.paint(i,px,minf(1.,strength*1.32))
	a.form(Vector3.ZERO,[[.711,.312,.24],[.717,.316,.242],[.823,.285,.221],[.836,.279,.219]],ribbon,32)
	a.bow(Vector3(-.077,.762,.256),.655,ribbon)
	a.form(Vector3.ZERO,[[1.136,.122,.123],[1.175,.128,.129],[1.264,.122,.128],[1.335,.108,.115]],Color("#ffb184"),16)
	for side in [-1,1]:
		var begin:int=a.verts.size()
		for j in 12:
			var t:=j/11.
			var x:float=side*lerpf(.143,-.138,t)
			var y:float=lerpf(1.182,.839,t)
			for k in 3:
				var u:float=x+(k-1)*.031
				var z:float=.208+.045*sin(t*PI)-1.04*u*u+.003*(1-absf(k-1))+.005*side
				a.verts.append(Vector3(u,y,z))
				a.colors.append(IVORY if k==1 else IVORY.darkened(.11))
				a.normals.append(Vector3(u*2.,.15,1.).normalized())
				if j and k:
					var v:=begin+j*3+k
					a.indices.append_array(PackedInt32Array([v,v-1,v-4,v,v-4,v-3]))

# Tangent-aligned sections sweep a tapered, ridged curl through the controls.
# The generous silhouette reads on a phone even without individual strands.
static func wave(a,path:Array,width:float,d:float,hair:Color)->void:
	if absf(path[0].x)<.19:
		for n in path.size():
			path[n].y+=.061
	var start:int=a.verts.size()
	var sections:=(path.size()-1)*4
	for i in range(sections+1):
		var t:=float(i)/sections
		var j:=mini(floori(i/4.),path.size()-2)
		var prev:Vector3=path[maxi(0,j-1)]
		var next:Vector3=path[mini(path.size()-1,j+2)]
		var p:Vector3=path[j].cubic_interpolate(path[j+1],prev,next,i/4.-j)
		var axis:Vector3=path[j].cubic_interpolate(path[j+1],prev,next,i/4.-j+.01)-p
		var tangent:=axis.normalized()
		var side:=tangent.cross(Vector3.BACK).normalized()
		var radius:=sqrt(maxf(.003,sin(PI*(.088+t*.912))))
		for k in 10:
			var angle:=TAU*k/10.
			var u:=cos(angle)
			var v:=sin(angle)
			var ridge:=.97+.045*cos(angle*3.+t*PI)
			a.verts.append(p+(side*width*u+Vector3.BACK*d*v)*radius*ridge)
			a.normals.append((side*u+Vector3.BACK*v+tangent*(t-.5)*.81).normalized())
			var sheen:=pow(maxf(0.,sin((t*3.42+.19)*PI)),2.)*(.081+.058*v)
			var strand:=hair.lerp(Color("#bb5d25"),(.079 if k%3==1 else .018)+.12*sin(PI*t))
			a.colors.append(strand.darkened(.093*(1.-v)).lightened(sheen+(.084 if k==2 else .0)))
			var tex:=Vector2(741.+u*9.+5.*sin(PI*t),167.+t*40.)
			if path[0].x>0.:tex=Vector2(894.+u*8.+5.*sin(PI*t),162.+t*45.)
			if absf(path[0].x)<.19:
				tex=Vector2(793.-t*42.,122.+t*23.+u*8.)
			a.paint(a.verts.size()-1,tex,.425,-1.-.41*u)
		if i:join(a,start+(i-1)*10,10)

static func bob(a,hair:Color)->void:
	for s in [-1,1]:
		for n in 3:
			var z:=.077-.166*n
			var x:=.437-.014*n
			wave(a,[Vector3(.289*s,.853,z),Vector3((x+.046)*s,.565,z),Vector3((x-.026)*s,.372,z-.041),Vector3((x+.074)*s,.21-.018*n,z-.064),Vector3(.407*s,.101-.012*n,z-.072),Vector3(.258*s,.136-.013*n,z-.085)],.12,.177,hair.lightened((2-n)*.032))
		wave(a,[Vector3(.15*s,.811,-.272),Vector3(.142*s,.575,-.387),Vector3(.198*s,.42,-.393),Vector3(.107*s,.18,-.411),Vector3(.152*s,.063,-.339)],.222,.192,hair)
		wave(a,[Vector3(.283*s,.778,.243),Vector3(.453*s,.527,.201),Vector3(.413*s,.38,.156),Vector3(.505*s,.232,.149),Vector3(.409*s,.106,.166)],.076,.084,hair.lightened(.039))
		wave(a,[Vector3(.389*s,.62,.282),Vector3(.476*s,.463,.241),Vector3(.428*s,.332,.201),Vector3(.527*s,.219,.209)],.032,.039,hair.lightened(.066))
	wave(a,[Vector3(.161,.765,.258),Vector3(.069,.677,.405),Vector3(-.16,.625,.439),Vector3(-.347,.519,.366),Vector3(-.482,.403,.164)],.108,.109,hair)
	wave(a,[Vector3(.142,.754,.311),Vector3(.027,.642,.431),Vector3(-.173,.58,.451),Vector3(-.345,.491,.397),Vector3(-.48,.46,.217)],.048,.052,hair.lightened(.033))
	wave(a,[Vector3(.102,.789,.232),Vector3(.197,.672,.353),Vector3(.273,.588,.385),Vector3(.409,.491,.265),Vector3(.481,.381,.092)],.091,.098,hair)
