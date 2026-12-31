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
	var oak:=Color("#6b3115")
	var rim:=Color("#da934f")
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
				var offset:float=[-.021,.001,.012,.0][row]+.008*cos(twist)
				var dy:float=[0.,.011,.05,.06][row]
				a.verts.append(Vector3(p.x*(rx+offset),base+dy+.002*sin(k*2.+i),p.y*(rz+offset)))
				a.normals.append((normal+Vector3.UP*(row-1.6)*.47+normal.cross(Vector3.UP)*.206*sin(twist)).normalized())
				var glow:float=[.01,.425,.830,.213][row]+.097*cos(twist)+.053*sin(7.*i+3.*k)
				a.colors.append(oak.lerp(rim,glow))
			if row:join(a,first+(row-1)*N,N)
	# Upright splints pass behind and in front of alternate willow rows.
	for k in range(0,N,2):
		var first:int=a.verts.size()
		for h in 8:
			for j in 4:
				var p:=willow_point(TAU*(k+(j-1.5)*.505)/N)
				var normal:=willow_normal(p)
				var q:=cos(k*PI*.5+h*PI)
				var lift:=.006-.019*q-(.014 if j in [0,3] else .0)
				var y:=.099+.057*h
				a.verts.append(Vector3(p.x*(.435+h*.021+lift),y,p.y*(.272+h*.014+lift)))
				a.normals.append((normal+normal.cross(Vector3.UP)*.356*(1.5-j)).normalized())
				a.colors.append(oak.lerp(rim,.579-.152*q if j in [1,2] else .067))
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
			var wrap:=.006 if k%3==0 else .0
			a.verts.append(Vector3(p.x*(row[1]-wrap),row[0],p.y*(row[2]-wrap)))
			var y:=sqrt(1.-sense*sense)*(-1. if n<=1 else 1.)
			a.normals.append(willow_normal(p)*sense+Vector3.UP*y)
			var hue:float=[.02,.08,.165,.09,.63,.843,.976,.876,.648,.24,.14,.12][n]
			a.colors.append(oak.lerp(rim,hue).darkened(.304 if k%3==0 else .0))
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
		# A leather band follows the taper and wraps over the top of
		# the rim. Brass rivets sit against the band at both ends.
		first=a.verts.size()
		var leather:=[[.106,-.262,.222],[.071,-.288,.228],[.076,-.305,.236],[.117,-.303,.241],[.255,-.335,.269],[.426,-.374,.312],[.529,-.389,.335],[.576,-.381,.342],[.597,-.371,.341],[.604,-.329,.34],[.57,-.276,.338]]
		for i in leather.size():
			var p=leather[i]
			var prev=leather[maxi(0,i-1)]
			var next=leather[mini(i+1,leather.size()-1)]
			var cross_section:=Vector3(.0,prev[1]-next[1],next[0]-prev[0]).normalized()
			for k in 8:
				var t:=TAU*k/8.
				var outward:=cross_section*sin(t)
				a.verts.append(Vector3(s*p[2]+.051*cos(t),p[0],p[1])+outward*.016)
				a.normals.append((Vector3.RIGHT*.32*cos(t)+outward).normalized())
				a.colors.append(Color("#6d3219").lightened(.206 if k in [5,7] else .0))
			if i:join(a,first+(i-1)*8,8)
		a.puff(Vector3(s*.312,.426,-.390),Vector3(.056,.043,.027),GOLD)
		a.puff(Vector3(s*.241,.117,-.319),Vector3(.056,.043,.027),GOLD)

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
