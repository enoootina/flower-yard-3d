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
			a.colors.append(hair.darkened(.17*(1.-s)).lightened(gloss))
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
			for n in 3:
				var start:=Vector3(s*(.339+.028*n),.791,.159-.169*n)
				var end:=Vector3(s*(.394-.042*n),.024-.017*n,.192-.202*n)
				lock(a,start,end,.138+.009*n,.099*s,.163,hair.lightened(.026*(2-n)))
			a.puff(Vector3(.433*s,.137,-.025),Vector3(.334,.261,.459),hair,.34*s)
			lock(a,Vector3(.355*s,.585,.247),Vector3(.544*s,.048,.224),.076,.048*s,.091,hair.lightened(.041))
		else:
			a.puff(Vector3(.416*s,.509,.161),Vector3(.17,.359,.245),hair,-.2*s)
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
	if mood=="sad":line(a,Vector2(0,.162),.184,.05,.016,Color("#a73b37"),.015)
	if farmer:
		bob(a,hair)
		return
	a.puff(Vector3(-.19,.71,.347),Vector3(.526,.223,.236),hair.lightened(.044),.388)
	a.puff(Vector3(.211,.69,.339),Vector3(.433,.198,.25),hair,-.363)
	if waves:
		lock(a,Vector3(-.102,.841,.289),Vector3(-.423,.422,.298),.084,.033,.115,hair)
		lock(a,Vector3(-.051,.848,.304),Vector3(.438,.468,.282),.089,.049,.12,hair)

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
			var tex:=Vector2(820+p.x*29.,60.+6.*p.z+4.*sin(angle*9.))
			if row in [12,13,14,15]:
				tex=Vector2(820+p.x*54.,88.-(p.y-.796)*72.)
			elif row>=16:tex.y=72.-(p.y-.941)*94.
			elif row<4:tex=Vector2(818+p.x*18.,58.+p.z*5.)
			var strength:=.19 if row<5 else .77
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
			a.paint(idx,tex,strength)
	if style in ["honey","blossom","apiary"]:return
	var flower:=Vector3(.352,.926,.411)
	if style in ["olive","marine","summer"]:flower.x*=-1.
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
		a.form(knee,[[.207,.035,.038],[.23,.093,.092],[.27,.125,.129],[.32,.132,.136],[.369,.137,.14],[.46,.153,.17],[.53,.152,.172],[.601,.121,.133],[.643,.048,.048]],pants,14)
		trouser(a,upper,x,outfit,denim_mix,true)
		a.bind_to(sk,"upperleg"+suffix)
		var lower:int=a.verts.size()
		a.form(knee,[[.15,.095,.102],[.225,.13,.136],[.268,.13,.134],[.31,.13,.133],[.349,.106,.112],[.37,.042,.044]],pants,14)
		trouser(a,lower,x,outfit,denim_mix,false)
		var cuff:int=a.verts.size()
		a.form(knee,[[.174,.116,.117],[.178,.142,.144],[.189,.147,.152],[.226,.145,.15],[.239,.138,.149],[.24,.124,.135]],roll,14)
		for i in range(cuff,a.verts.size()):
			var p:Vector3=a.verts[i]
			var u:float=(p.x-x)/.148
			var v:float=(.24-p.y)/.066
			var px:Vector2=[Vector2(758.+33.*u,772.+31.*v),Vector2(240.+28.*u,780.+27.*v+7.*u),Vector2(695.+27.*u,819.+17.*v),Vector2(1225.+37.*u,732.+32.*v)][outfit]
			a.paint(i,px,.77)
			p.y-=.088
			a.verts[i]=p
		a.bind_to(sk,"lowerleg"+suffix)
		# Rounded boot toe, stacked sole and warm leather eyelet facings.
		var toe:=Vector3(x,0,.048)
		a.form(toe,[[.003,.01,.01],[.004,.116,.174],[.012,.133,.195],[.033,.136,.2],[.043,.132,.196],[.05,.11,.15]],shoe.darkened(.46),14)
		var leather:int=a.verts.size()
		a.form(toe,[[.036,.123,.19],[.045,.136,.2],[.052,.137,.198],[.067,.135,.196],[.098,.124,.183],[.12,.107,.144],[.144,.071,.085],[.15,.016,.026]],shoe,16)
		a.form(Vector3(x,0,-.013),[[.064,.124,.121],[.134,.109,.114],[.182,.112,.118],[.203,.118,.123],[.21,.115,.121]],shoe,14)
		for i in range(leather,a.verts.size()):
			var p:Vector3=a.verts[i]
			var u:float=(p.x-x)/.136
			var v:float=clampf((.19-p.y)/.15,.0,1.)
			var px:=Vector2((757. if side<0 else 866.)+19.*u,806.+87.*v)
			if outfit in [1,2]:px=Vector2(694.+21.*u-10.*v,840.+85.*v)
			if outfit==3:px=Vector2(1291.+33.*u,895.+37.*v)
			a.paint(i,px,boot_mix*smoothstep(-.032,.098,p.z))
		for j in 3:
			a.shape("box",Vector3(x,.113+j*.022,.195-j*.034),Vector3(.108,.009,.014),Color("#f8eaca") if outfit==3 else Color("#d4843b"),Vector3(-.2,.47*side*(j%2-.5),0))
		a.bind_to(sk,"foot"+suffix)
		var arm:int=a.verts.size()
		sleeve(a,side,[[.158,.048,.045],[.242,.119,.118],[.309,.149,.143],[.371,.148,.144],[.411,.136,.129],[.45,.105,.1],[.462,.092,.084]],linen)
		sleeve(a,side,[[.419,.121,.121],[.426,.137,.137],[.477,.123,.119],[.496,.113,.11],[.501,.086,.084]],linen.darkened(.069))
		for i in range(arm,a.verts.size()):
			var p:Vector3=a.verts[i]
			var v:float=clampf((absf(p.x)-.24)/.222,0.,1.)
			var u:=clampf((p.y-1.107)/.145,-1.,1.)
			var px:Vector2=[Vector2(749.+u*12.-v*10.,293.+v*78.),Vector2(203.+u*14.-v*18.,294.+v*64.),Vector2(722.+u*18.-v*26.,287.+v*80.),Vector2(1221.+u*21.-v*46.,282.+v*76.+u*6.)][outfit]
			if i>=arm+98:
				px=Vector2(743.+u*14.,359.+(v-.716)*39.+u*3.) if outfit==0 else Vector2(1181.+u*14.,356.+(v-.72)*29.+u*3.)
			a.paint(i,px,shirt_mix if outfit!=3 else minf(1.,shirt_mix*1.52))
		a.bind_to(sk,"upperarm"+suffix)
		if outfit==2:
			sleeve(a,side,[[.391,.095,.105],[.56,.123,.123],[.658,.105,.106],[.704,.096,.095]],linen)
			sleeve(a,side,[[.626,.111,.111],[.68,.112,.112],[.77,.093,.092],[.82,.095,.094]],hand)
		else:sleeve(a,side,[[.39,.025,.02],[.437,.072,.076],[.475,.087,.085],[.532,.093,.09],[.626,.077,.074],[.718,.063,.066],[.813,.061,.063]],skin)
		a.bind_to(sk,"lowerarm"+suffix)
		a.puff(Vector3(side*.795,1.101,0),Vector3(.2,.152,.176),hand)
		for j in 4:
			var f:float=[.121,.132,.124,.106][j]
			a.puff(Vector3((.83+.24*f)*side,1.089,.061-j*.041),Vector3(f,.089,.056),hand,side*(-.356+.061*j))
		a.puff(Vector3(.787*side,1.05,.065),Vector3(.128,.093,.083),hand.lightened(.045),side*.37)
		a.bind_to(sk,"hand"+suffix)
	var hem:int=a.verts.size()
	a.form(Vector3.ZERO,[[.415,.016,.014],[.444,.195,.112],[.489,.282,.163],[.545,.31,.187],[.619,.298,.205],[.713,.258,.193],[.76,.237,.171]],pants,22)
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
		a.shape("box",Vector3(.155*pin,1.08,.166),Vector3(.082,.27,.055),strap,Vector3(-.424,0,-.22*pin))
		a.shape("box",Vector3(.158*pin,.956,-.157),Vector3(.084,.473,.06),strap,Vector3(.091,0,-.183*pin))
		a.puff(Vector3(.15*pin,1.003,.222),Vector3(.078,.08,.037),copper)
		a.shape("petal",Vector3(.15*pin,1.012,.238),Vector3(.038,.039,.018),Color("#ffeaa8"))
		a.shape("petal",Vector3(.21*pin,.738,.117),Vector3(.04,.04,.031),copper)
	var cord:int=a.verts.size()
	a.form(Vector3.ZERO,[[1.136,.122,.123],[1.175,.128,.129],[1.264,.122,.128],[1.335,.108,.115]],skin,16)
	a.form(Vector3.ZERO,[[1.116,.152,.14],[1.153,.209,.182],[1.182,.205,.178],[1.211,.162,.148],[1.211,.125,.127]],red,22)
	a.puff(Vector3(-.065,1.098,.205),Vector3(.095,.209,.069),red,-.64)
	a.puff(Vector3(.082,1.088,.212),Vector3(.079,.21,.057),red,.61)
	a.puff(Vector3(0,1.156,.192),Vector3(.128,.115,.114),red.lightened(.122))
	for i in range(cord+64,a.verts.size()):
		var p:Vector3=a.verts[i]
		var px:Vector2=[Vector2(817.+71.*p.x,269.+(.1+1.056-p.y)*62.),Vector2.ZERO,Vector2(778.+p.x*109.,244.+(1.16-p.y)*49.),Vector2(1309.+p.x*96.,260.+(1.156-p.y)*122.)][outfit]
		a.paint(i,px,.73 if custom[4]<0 else .08)
	waist_fit(a,bodice)
	a.bind_to(sk,"chest")

static func trouser(a,first:int,x:float,outfit:int,strength:float,upper:bool)->void:
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var u:float=(p.x-x)/.152
		var v:float=clampf((.575-p.y)/.365,0.,1.)
		var px:=Vector2(777.+u*27.-v*13.,482.+v*280.)
		if x>0.:px=Vector2(859.+u*28.+v*2.,482.+v*280.)
		if outfit==1:px=Vector2(322.+u*18.-v*76.,565.+v*192.)
		elif outfit==2:px=Vector2(744.+u*32.-v*41.,502.+v*302.)
		elif outfit==3:px=Vector2(1325.+u*26.-v*96.,479.+v*242.)
		a.paint(i,px,strength)
		if upper:p.y-=.108*(1.-smoothstep(.277,.565,p.y))
		else:p.y-=.097*(1.-smoothstep(.16,.31,p.y))
		a.verts[i]=p

static func hip_seams(a,first:int,outfit:int,strength:float)->void:
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var v:=clampf((.722-p.y)/.22,0.,1.)
		var px:Vector2=[Vector2(816.+p.x*196.,408.+75.*v),Vector2(320.+p.x*69.,547.+32.*v),Vector2(794.+p.x*178.,459.+74.*v),Vector2(1320.+p.x*109.,435.+63.*v)][outfit]
		if p.z<0. and outfit==0:px=Vector2(1251.+p.x*143.,457.+v*44.)
		a.paint(i,px,strength*smoothstep(.028,.116,absf(p.z)))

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
			var tex:=Vector2(741.+u*9.+5.*sin(PI*t),167.+t*40.)
			if path[0].x>0.:tex=Vector2(894.+u*8.+5.*sin(PI*t),162.+t*45.)
			if absf(path[0].x)<.19:
				tex=Vector2(793.-t*42.,122.+t*23.+u*8.)
			a.paint(a.verts.size()-1,tex,.77,.24)
		if i:join(a,start+(i-1)*10,10)

static func bob(a,hair:Color)->void:
	for s in [-1,1]:
		for n in 3:
			var z:=.077-.166*n
			var x:=.449-.022*n
			wave(a,[Vector3(.289*s,.853,z),Vector3((x+.05)*s,.588,z),Vector3((x-.017)*s,.327,z-.05),Vector3((x+.113)*s,.193,z-.079),Vector3(.383*s,.087,z-.082),Vector3(.269*s,.125,z-.099)],.132,.19,hair.lightened((2-n)*.032))
		wave(a,[Vector3(.15*s,.811,-.272),Vector3(.142*s,.575,-.387),Vector3(.198*s,.42,-.393),Vector3(.107*s,.18,-.411),Vector3(.152*s,.063,-.339)],.222,.192,hair)
		wave(a,[Vector3(.283*s,.778,.243),Vector3(.45*s,.541,.226),Vector3(.418*s,.357,.191),Vector3(.494*s,.197,.167),Vector3(.429*s,.069,.203)],.082,.091,hair.lightened(.053))
	wave(a,[Vector3(.161,.804,.25),Vector3(.047,.69,.409),Vector3(-.193,.654,.431),Vector3(-.358,.581,.356),Vector3(-.477,.429,.173)],.125,.099,hair)
	wave(a,[Vector3(.146,.777,.343),Vector3(.018,.668,.431),Vector3(-.182,.616,.461),Vector3(-.357,.582,.387),Vector3(-.438,.481,.237)],.053,.052,hair.lightened(.033))
	wave(a,[Vector3(.095,.848,.23),Vector3(.201,.701,.363),Vector3(.279,.617,.38),Vector3(.409,.511,.249),Vector3(.477,.372,.088)],.102,.098,hair)
