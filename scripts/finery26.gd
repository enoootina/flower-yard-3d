extends RefCounted
## Low-poly portrait stamps, baked once into each expression mesh. All coordinates
## are in head bone space. Profile-following features don't float at a side view.
const INK:=Color("#361f26")
const IVORY:=Color("#fff6e3")
const GOLD:=Color("#ef9e31")
const RED:=Color("#b92d32")
const PROFILE:=[
	[.012,.012,.014],[.053,.202,.232],[.11,.329,.328],[.193,.446,.423],
	[.271,.477,.452],[.359,.483,.462],[.46,.485,.465],[.577,.462,.442],
	[.694,.418,.381],[.79,.325,.28],[.874,.01,.01]]

static func depth(x:float,y:float)->float:
	for k in range(1,PROFILE.size()):
		var h=PROFILE[k]
		if y>h[0]:continue
		var l=PROFILE[k-1]
		var t:=inverse_lerp(l[0],h[0],y)
		var width:=lerpf(l[1],h[1],t)
		return lerpf(l[2],h[2],t)*sqrt(maxf(.003,1.-x*x/(width*width)))
	return .0

static func join(a,first:int,n:int)->void:
	for k in n:
		var j:=first+k
		var m:=first+(k+1)%n
		a.indices.append_array(PackedInt32Array([j,m,j+n,m,m+n,j+n]))

# One concentric patch per eye includes upper lid, waterline, iris gradient,
# pupil, and a light-reflecting catch. All rings share a continuous surface.
static func eye(a,side:int,iris:Color,grin:bool,blink:bool,lash:bool,farmer:bool)->void:
	var x:=.189*side
	if grin or blink:
		line(a,Vector2(x,.378),.174,.03 if grin else -.011,.024,INK,.019)
		return
	var first:int=a.verts.size()
	for row in 7:
		var width:float=[.0001,.033,.045,.049,.061,.084,.093][row]
		var height:float=[.0001,.05,.061,.069,.084,.098,.108][row]
		var offset:float=[.051,.051,.049,.044,.035,.025,.014][row]
		for k in 16:
			var u:=cos(TAU*k/16.)
			var v:=sin(TAU*k/16.)
			var dx:=u*width*(1.15 if farmer and row in [1,2,3] else 1.)
			var dy:=v*height*(.84 if farmer else 1.)
			var px:=x+dx-.008*side
			var py:=.381+dy+.011*side*u+(.009 if row<3 else 0.)
			var color:Color=INK
			if row in [2,3]:
				color=iris.lerp(INK,clampf(.39+.45*v,0.,1.))
			if row==5 or (farmer and row==4):color=IVORY.lerp(Color("#dba691"),clampf(v,0.,1.))
			if row==6 and v<-.05:color=Color("#914d36")
			a.verts.append(Vector3(px,py,depth(px,py)+offset))
			a.normals.append(Vector3(px+.45*u,dy*4.,1.).normalized())
			a.colors.append(color)
		if row:join(a,first+(row-1)*16,16)
	if farmer:
		line(a,Vector2(.186*side,.412),.198,.05,.014,INK,.037,.021*side)
	var spots:=[Vector3(-.02,.024,.044),Vector3(.017,-.027,.017)] if farmer else [Vector3(-.022,.031,.064),Vector3(.021,-.044,.027)]
	for spot in spots:
		var px:float=x-.008*side+spot.x
		var py:float=.381+spot.y
		a.shape("petal",Vector3(px,py,depth(px,py)+.057),Vector3(spot.z,spot.z,.023),Color.WHITE)
	if lash:
		a.puff(Vector3(side*.269,.451,depth(.269,.451)+.035),Vector3(.067,.026,.038),INK,side*.54)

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
			a.verts.append(Vector3(x,y+dy,depth(x,y+dy)+z+dz))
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
			a.colors.append(hair.darkened(.17*(1.-s)).lightened(gloss))
		if i:
			# Rings proceed downward, reverse the row winding.
			for k in 8:
				var j:=first+8*(i-1)+k
				var m:=first+8*(i-1)+(k+1)%8
				a.indices.append_array(PackedInt32Array([j,j+8,m,m,j+8,m+8]))

static func portrait(a,variant:int,skin:Color,hair:Color,iris:Color,mood:String,blink:bool,farmer:bool)->void:
	var first:int=a.verts.size()
	if farmer:
		skin=Color("#ffb58b")
		hair=Color("#5a3122")
	a.form(Vector3.ZERO,PROFILE,skin,44 if farmer else 24)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var cheek:=Vector2((absf(p.x)-.301)/.126,(p.y-.27)/.095)
		var blush:=smoothstep(.0,1.,1.-cheek.length_squared()) if p.z>.16 else .0
		a.colors[i]=skin.lerp(Color("#e95c48"),blush*.47).darkened(.13*clampf(.45-p.y,0.,1.))
	a.puff(Vector3(0,.521,-.163),Vector3(1.063,.844,.849),hair.darkened(.12))
	a.puff(Vector3(0,.715,-.05),Vector3(1.035,.466,.926),hair)
	var smile:=mood=="joy"
	var sad:=mood=="sad"
	var waves:=farmer or variant in [2,3,7,10,11]
	for s in [-1,1]:
		a.puff(Vector3(s*.47,.323,.039),Vector3(.174,.216,.145),skin)
		a.shape("petal",Vector3(s*.478,.315,.096),Vector3(.111,.118,.068),skin.lerp(RED,.42))
		if farmer:
			for spot in [Vector2(.24,.287),Vector2(.286,.28),Vector2(.315,.309)]:
				a.shape("petal",Vector3(spot.x*s,spot.y,depth(spot.x,spot.y)+.008),Vector3(.017,.017,.013),Color("#c46a52"))
		elif waves:
			for n in 3:
				var start:=Vector3(s*(.339+.028*n),.791,.159-.169*n)
				var end:=Vector3(s*(.394-.042*n),.024-.017*n,.192-.202*n)
				lock(a,start,end,.138+.009*n,.099*s,.163,hair.lightened(.026*(2-n)))
			a.puff(Vector3(.433*s,.137,-.025),Vector3(.334,.261,.459),hair,.34*s)
			lock(a,Vector3(.355*s,.585,.247),Vector3(.544*s,.048,.224),.076,.048*s,.091,hair.lightened(.041))
		else:
			a.puff(Vector3(.416*s,.509,.161),Vector3(.17,.359,.245),hair,-.2*s)
		eye(a,s,iris,smile,blink,waves,farmer)
		if farmer:line(a,Vector2(.192*s,.502),.169,.027,.016,hair,.036,(-.044 if sad else -.016)*s)
		else:line(a,Vector2(.192*s,.537),.164,.029,.019,hair,.025,(-.044 if sad else -.016)*s)
		if variant in [1,4,8,11]:
			for j in 3:
				var x:=.207+j*.042
				var y:=.295+.024*(j%2)
				a.shape("petal",Vector3(s*x,y,depth(x,y)+.007),Vector3(.025,.027,.02),hair)
		if variant in [2,6,9]:
			for j in 10:
				var ang:=TAU*j/10.
				a.shape("petal",Vector3(s*.184+.138*cos(ang),.414+.128*sin(ang),.502-.036*s*cos(ang)),Vector3(.11,.032,.041),INK,Vector3(0,0,ang+PI*.5))
			a.puff(Vector3(0,.423,.498),Vector3(.125,.03,.044),INK)
	a.puff(Vector3(0,.292,.454),Vector3(.077,.067,.066),skin.lerp(Color("#ffa071"),.3))
	if farmer:
		bob(a,hair)
		if sad:line(a,Vector2(0,.162),.184,.05,.016,Color("#a73b37"),.021)
		else:smile26(a)
		for j in range(first,a.verts.size()):
			var p:Vector3=a.verts[j]
			if p.y>=.281:continue
			var taper:float=1.-smoothstep(.0,.281,p.y)
			if j>=first+PROFILE.size()*44:taper*=smoothstep(.19,.331,p.z)*(1.-smoothstep(.245,.36,absf(p.x)))
			p.x*=1.-.285*taper
			p.z+=.073*taper
			p.y+=.025*taper
			a.verts[j]=p
		return
	a.puff(Vector3(-.19,.688,.347),Vector3(.526,.223,.236),hair.lightened(.044),.388)
	a.puff(Vector3(.211,.68,.339),Vector3(.433,.198,.25),hair,-.363)
	if waves:
		lock(a,Vector3(-.102,.841,.289),Vector3(-.423,.422,.298),.084,.033,.115,hair)
		lock(a,Vector3(-.051,.848,.304),Vector3(.438,.468,.282),.089,.049,.12,hair)
	if variant in [4,5]:a.puff(Vector3(0,.266,.43),Vector3(.326,.081,.135),hair)
	if sad:
		line(a,Vector2(0,.174),.18,.042,.018,INK,.019)
	elif smile:
		a.puff(Vector3(0,.197,.409),Vector3(.201,.118,.098),Color("#8c3233"))
		a.puff(Vector3(0,.173,.439),Vector3(.124,.048,.042),Color("#fa8371"))
	else:
		# A curved smile is still readable when the player is 80 px tall.
		line(a,Vector2(0,.228),.218,-.044,.021,Color("#8a3330"),.029)

# Curved straw brim in concentric woven rows. The ribbon and piping use
# the same profile to avoid an extra material or transparent layer.
static func straw(a)->void:
	var rows:=[
		[.694,.02,.02],[.68,.521,.477],[.651,.845,.759],[.661,.889,.807],
		[.694,.889,.807],[.701,.84,.772],[.714,.805,.725],[.727,.766,.69],
		[.740,.728,.66],[.752,.68,.622],[.772,.619,.572],[.79,.565,.53],
		[.795,.562,.523],[.806,.562,.522],[.925,.524,.489],[.937,.514,.48],
		[.941,.506,.469],[.97,.496,.456],[1.016,.466,.437],[1.059,.436,.396],
		[1.096,.399,.364],[1.129,.35,.321],[1.159,.291,.265],[1.182,.215,.194],
		[1.201,.13,.115],[1.208,.001,.001]]
	var first:int=a.verts.size()
	a.form(Vector3.ZERO,rows,Color("#ebb14c"),44)
	for row in rows.size():
		for k in 44:
			var idx:=first+row*44+k
			var angle:=TAU*k/44.
			var p:Vector3=a.verts[idx]
			var flex:=smoothstep(.527,.878,Vector2(p.x,p.z).length())
			p.y+=flex*(.049*sin(angle*2.+.75)+.037*sin(angle))
			a.verts[idx]=p
			var col:=Color("#e7a14a") if row%2==0 else Color("#fac46e")
			if row<3:col=Color("#b77531")
			if row in [3,4]:col=Color("#ffdb84")
			if row in [12,15]:col=Color("#9a2527")
			if row in [13,14]:col=Color("#e14837") if row==14 else Color("#c22b29")
			var thread:=.028 if (k+row)%2==0 else 0.
			a.colors[idx]=col.lightened(thread)
	var flower:=Vector3(.352,.926,.411)
	for i in 8:
		var t:=TAU*i/8.
		var at:=flower+(Vector3(-.25,.84,-.39)*sin(t)+Vector3(.8,0,-.55)*cos(t))*.124
		var first_petal:int=a.verts.size()
		a.puff(at,Vector3(.194,.126,.094),Color("#fff9e9"))
		var orient:=Basis(Vector3.UP,.609)*Basis(Vector3.RIGHT,-.31)*Basis(Vector3.BACK,t)
		for n in range(first_petal,a.verts.size()):
			a.verts[n]=at+orient*(a.verts[n]-at)
			a.normals[n]=orient*a.normals[n]
	a.puff(flower+Vector3(.044,.018,.057),Vector3(.157,.156,.154),GOLD)
	a.shape("petal",flower+Vector3(.052,.049,.119),Vector3(.056,.061,.043),Color("#ffe576"))

# Rounded willow bands instead of hundreds of separate box planks.
static func weave(a)->void:
	var oak:=Color("#965222")
	var rim:=Color("#f8b451")
	for i in 8:
		var first:int=a.verts.size()
		var base:=.071+i*.057
		var rx:=.454+i*.019
		var rz:=.277+i*.013
		for row in 4:
			for k in 48:
				var theta:=TAU*k/48.
				var cx:=cos(theta)
				var cz:=sin(theta)
				var u:=signf(cx)*pow(absf(cx),.467)
				var v:=signf(cz)*pow(absf(cz),.467)
				var nx:=signf(cx)*pow(absf(cx),1.533)
				var nz:=signf(cz)*pow(absf(cz),1.533)
				var ripple:=.011*cos(k*PI*.5+i*PI)
				var offset:float=[-.021,.002,.006,-.013][row]+ripple
				var dy:float=[0.,.012,.05,.06][row]
				a.verts.append(Vector3(u*(rx+offset),base+dy,v*(rz+offset)))
				a.normals.append(Vector3(nx,(row-1.6)*.41,nz).normalized())
				a.colors.append(oak.lerp(rim,.36+.108*row+ripple*19.))
			if row:join(a,first+(row-1)*48,48)
	# Continuous inside wall, rolled rim and dark seams between willow strips.
	var edge:int=a.verts.size()
	var rim_rows:=[[.077,.4,.211],[.503,.523,.304],[.52,.565,.35],[.544,.599,.376],[.57,.602,.378],[.588,.585,.366],[.59,.544,.324],[.577,.519,.306],[.532,.503,.29],[.105,.381,.201]]
	for n in rim_rows.size():
		var row=rim_rows[n]
		for k in 48:
			var theta:=TAU*k/48.
			var cx:=cos(theta)
			var cz:=sin(theta)
			var u:=signf(cx)*pow(absf(cx),.467)
			var v:=signf(cz)*pow(absf(cz),.467)
			var nx:=signf(cx)*pow(absf(cx),1.533)
			var nz:=signf(cz)*pow(absf(cz),1.533)
			var sense:float=[1.,1.,1.,1.,1.,.6,0.,-.66,-1.,-1.][n]
			a.verts.append(Vector3(u*row[1],row[0],v*row[2]))
			a.normals.append(Vector3(nx*sense,sqrt(1.-sense*sense),nz*sense).normalized())
			a.colors.append(rim.darkened(.21 if k%4==0 else .015) if n in [3,4,5,6,7] else oak.darkened(.034*(k%4)))
		if n:join(a,edge+(n-1)*48,48)
	for s in [-1,1]:
		a.shape("box",Vector3(s*.23,.44,.353),Vector3(.095,.68,.082),oak,Vector3(.185,0,0))
		a.shape("box",Vector3(s*.292,.298,-.329),Vector3(.089,.49,.065),oak,Vector3(-.184,0,0))
		a.puff(Vector3(s*.291,.417,-.374),Vector3(.072,.072,.036),GOLD)
	a.bow(Vector3(0,.35,-.385),.603,RED)

# Revolve the sleeve and forearm along the local X axis of the rest pose.
# A proper rotation keeps the winding identical on either side of the rig.
static func sleeve(a,side:int,rows:Array,dye:Color)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,rows,dye,14)
	var rot:=Basis(Vector3.BACK,-side*PI*.5)
	for j in range(start,a.verts.size()):
		a.verts[j]=rot*a.verts[j]+Vector3(0,1.107,-.004)
		a.normals[j]=rot*a.normals[j]

# Tailored silhouette on the original joints. The pants overlap below the
# knees so the fabric remains continuous through running and harvesting.
static func workwear(a,sk:Skeleton3D,denim:Color,linen:Color,shoe:Color,red:Color,outfit:int)->void:
	var skin:=Color("#f7ad83")
	var seam:=denim.lightened(.21)
	var copper:=Color("#ffb243")
	var roll:=Color("#edc798") if outfit==0 else linen.darkened(.11)
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var x:float=.171*side
		var knee:=Vector3(x,0,0)
		a.form(knee,[[.207,.035,.038],[.23,.093,.092],[.27,.125,.129],[.32,.132,.136],[.369,.137,.14],[.46,.153,.17],[.53,.152,.172],[.601,.121,.133],[.643,.048,.048]],denim,14)
		a.bind_to(sk,"upperleg"+suffix)
		a.form(knee,[[.15,.095,.102],[.225,.13,.136],[.268,.13,.134],[.31,.13,.133],[.349,.106,.112],[.37,.042,.044]],denim,14)
		a.form(knee,[[.174,.116,.117],[.178,.142,.144],[.189,.147,.152],[.226,.145,.15],[.239,.138,.149],[.24,.124,.135]],roll,14)
		a.bind_to(sk,"lowerleg"+suffix)
		# Rounded boot toe, stacked sole and warm leather eyelet facings.
		var toe:=Vector3(x,0,.048)
		a.form(toe,[[.003,.01,.01],[.004,.116,.174],[.012,.133,.195],[.033,.136,.2],[.043,.132,.196],[.05,.11,.15]],shoe.darkened(.46),14)
		a.form(toe,[[.036,.123,.19],[.045,.136,.2],[.052,.137,.198],[.067,.135,.196],[.098,.124,.183],[.12,.107,.144],[.144,.071,.085],[.15,.016,.026]],shoe,16)
		a.form(Vector3(x,0,-.013),[[.064,.124,.121],[.134,.109,.114],[.182,.112,.118],[.203,.118,.123],[.21,.115,.121]],shoe,14)
		for j in 3:
			a.shape("box",Vector3(x,.122+j*.022,.157-j*.022),Vector3(.108,.013,.024),shoe.lightened(.17),Vector3(-.2,.27*side*(j%2-.5),0))
		a.bind_to(sk,"foot"+suffix)
		sleeve(a,side,[[.158,.048,.045],[.242,.119,.118],[.309,.149,.143],[.371,.148,.144],[.411,.136,.129],[.45,.105,.1],[.462,.092,.084]],linen)
		sleeve(a,side,[[.42,.101,.1],[.428,.127,.123],[.473,.116,.114],[.488,.112,.108],[.49,.088,.084]],linen.darkened(.089))
		a.bind_to(sk,"upperarm"+suffix)
		sleeve(a,side,[[.39,.025,.02],[.437,.072,.076],[.475,.087,.085],[.532,.093,.09],[.626,.077,.074],[.718,.063,.066],[.813,.061,.063]],skin)
		a.bind_to(sk,"lowerarm"+suffix)
		a.puff(Vector3(side*.795,1.101,0),Vector3(.2,.152,.176),skin)
		for j in 4:
			var f:float=[.121,.132,.124,.106][j]
			a.puff(Vector3((.83+.24*f)*side,1.089,.061-j*.041),Vector3(f,.089,.056),skin,side*(-.356+.061*j))
		a.puff(Vector3(.787*side,1.05,.065),Vector3(.128,.093,.083),skin.lightened(.045),side*.37)
		a.bind_to(sk,"hand"+suffix)
	a.form(Vector3.ZERO,[[.415,.016,.014],[.444,.195,.112],[.489,.282,.163],[.545,.31,.187],[.619,.298,.205],[.713,.258,.193],[.76,.237,.171]],denim,22)
	a.bind_to(sk,"hips")
	a.form(Vector3.ZERO,[[.553,.246,.191],[.645,.276,.203],[.742,.236,.17],[.82,.229,.166],[.948,.259,.196],[1.,.276,.209],[1.078,.27,.198],[1.14,.246,.176],[1.199,.16,.135],[1.22,.02,.02]],linen,22)
	a.form(Vector3.ZERO,[[.524,.299,.189],[.59,.316,.212],[.644,.291,.21],[.729,.252,.189],[.759,.249,.179]],denim,22)
	a.form(Vector3.ZERO,[[.715,.256,.192],[.724,.26,.196],[.751,.256,.192],[.758,.245,.178]],denim.darkened(.136),22)
	# Curved bib panels and pocket follow the chest instead of a flat block.
	for pocket in [false,true]:
		var first:int=a.verts.size()
		for j in 7:
			var t:=j/6.
			for i in 13:
				var u:float=(i-6)/6.
				var y:=.703+t*.295
				var x:=u*(.202-.035*t)
				if pocket:
					y=.767+.139*t+.036*absf(u)*(1.-t)
					x=u*.109
				var z:=.186+.044*smoothstep(.777,.99,y)-1.06*x*x+(.017 if pocket else 0.)
				a.verts.append(Vector3(x,y,z))
				a.normals.append(Vector3(2.12*x,-.128,1.).normalized())
				a.colors.append(seam if j==6 or i in [0,12] else (denim.lightened(.085) if pocket else denim))
				if i and j:
					var v:=first+j*13+i
					a.indices.append_array(PackedInt32Array([v,v-14,v-1,v,v-13,v-14]))
	for pin in [-1,1]:
		a.shape("box",Vector3(.155*pin,1.08,.152),Vector3(.082,.27,.055),denim,Vector3(-.424,0,-.22*pin))
		a.shape("box",Vector3(.158*pin,.956,-.157),Vector3(.084,.473,.06),denim,Vector3(.091,0,-.183*pin))
		a.puff(Vector3(.15*pin,.975,.218),Vector3(.078,.08,.037),copper)
		a.shape("petal",Vector3(.15*pin,.981,.235),Vector3(.038,.039,.018),Color("#ffeaa8"))
		a.shape("petal",Vector3(.21*pin,.738,.117),Vector3(.04,.04,.031),copper)
	a.form(Vector3.ZERO,[[1.136,.122,.123],[1.175,.128,.129],[1.264,.122,.128],[1.335,.108,.115]],skin,16)
	a.form(Vector3.ZERO,[[1.116,.152,.14],[1.153,.209,.182],[1.182,.205,.178],[1.211,.162,.148],[1.211,.125,.127]],red,22)
	a.puff(Vector3(-.065,1.098,.205),Vector3(.095,.209,.069),red,-.64)
	a.puff(Vector3(.082,1.088,.212),Vector3(.079,.21,.057),red,.61)
	a.puff(Vector3(0,1.156,.192),Vector3(.128,.115,.114),red.lightened(.122))
	if outfit==1:
		a.form(Vector3.ZERO,[[.625,.307,.223],[.66,.294,.218],[.687,.279,.213]],copper)
		a.bow(Vector3(-.189,.733,.142),.42,Color("#ff8499"))
	elif outfit>=2:
		for i in 3:a.shape("box",Vector3(0,.784+i*.066,.211+i*.017),Vector3(.224,.028,.021),INK if outfit==2 else IVORY)
	a.bind_to(sk,"chest")

# Tangent-aligned sections sweep a tapered, ridged curl through the controls.
# The generous silhouette reads on a phone even without individual strands.
static func wave(a,path:Array,width:float,d:float,hair:Color)->void:
	var start:int=a.verts.size()
	var sections:=(path.size()-1)*3
	for i in range(sections+1):
		var t:=float(i)/sections
		var j:=mini(floori(i/3.),path.size()-2)
		var prev:Vector3=path[maxi(0,j-1)]
		var next:Vector3=path[mini(path.size()-1,j+2)]
		var p:Vector3=path[j].cubic_interpolate(path[j+1],prev,next,i/3.-j)
		var axis:Vector3=path[j].cubic_interpolate(path[j+1],prev,next,i/3.-j+.01)-p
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
			var sheen:=maxf(0.,sin((t*3.35+.24)*PI))*(.056+.047*v)
			a.colors.append(hair.darkened(.168*(1.-v)).lightened(sheen+(.073 if k==2 else .0)))
		if i:join(a,start+(i-1)*10,10)

static func bob(a,hair:Color)->void:
	for s in [-1,1]:
		for n in 3:
			var z:=.077-.166*n
			var x:=.449-.022*n
			wave(a,[Vector3(.289*s,.853,z),Vector3((x+.05)*s,.588,z),Vector3((x-.017)*s,.327,z-.05),Vector3((x+.113)*s,.193,z-.079),Vector3(.383*s,.087,z-.082),Vector3(.269*s,.125,z-.099)],.132,.19,hair.lightened((2-n)*.032))
		wave(a,[Vector3(.283*s,.778,.243),Vector3(.45*s,.541,.226),Vector3(.418*s,.357,.191),Vector3(.494*s,.197,.167),Vector3(.429*s,.069,.203)],.082,.091,hair.lightened(.053))
	wave(a,[Vector3(.161,.804,.25),Vector3(.047,.69,.409),Vector3(-.193,.654,.431),Vector3(-.358,.581,.356),Vector3(-.477,.429,.173)],.125,.099,hair)
	wave(a,[Vector3(.146,.777,.343),Vector3(.018,.668,.431),Vector3(-.182,.616,.461),Vector3(-.357,.582,.387),Vector3(-.438,.481,.237)],.053,.052,hair.lightened(.033))
	wave(a,[Vector3(.095,.848,.23),Vector3(.201,.701,.363),Vector3(.279,.617,.38),Vector3(.409,.511,.249),Vector3(.477,.372,.088)],.102,.098,hair)

static func smile26(a)->void:
	# The lip and teeth are cut to the same curved cheek profile.
	for row in 7:
		var col:Color=[Color("#d75a47"),Color("#e96250"),Color("#77222a"),Color("#5a1d22"),Color("#7d342e"),IVORY,Color("#8d3035")][row]
		for k in 17:
			var t:float=(k-8)/8.
			var x:=.139*t
			var y:=.245-(1.-t*t)*lerpf(.107,.025,float(row)/6.)
			a.verts.append(Vector3(x,y,depth(x,y)+.019+.019*(1.-t*t)))
			a.normals.append(Vector3(x,-.29+row*.079,1.).normalized())
			a.colors.append(col)
			var i:int=a.verts.size()-1
			if row and k:a.indices.append_array(PackedInt32Array([i,i-18,i-1,i,i-17,i-18]))
	line(a,Vector2(.0,.245),.289,-.025,.009,Color("#78282d"),.035)
