extends RefCounted
## Model-space work clothes and limbs for the farmer's own rest pose.
## Coordinates below are in metres, with positive Z towards the toes.
## The two sides share patterns, not handed transforms on the final skin.

static func build(a,sk:Skeleton3D,outfit:int,custom:Array,shirt:Color,shoe:Color)->void:
	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		blouse(a,sk,side,suffix,outfit,custom[1]<0,shirt)
		arm(a,sk,side,suffix,outfit,shirt)
		boot(a,sk,side,suffix,outfit,custom[3]<0,shoe)

# Profiles are lofted from bottom to top. Tangents follow the actual cut
# of the cloth including its gathers, tapered joints and curved seams.
static func surface(a,start:int,steps:int)->void:
	var rows:=int((a.verts.size()-start)/steps)
	for j in rows:
		var low:=start+maxi(0,j-1)*steps
		var high:=start+mini(rows-1,j+1)*steps
		for i in steps:
			var p:=start+j*steps+i
			var q:=start+j*steps+(i+1)%steps
			var u:Vector3=a.verts[q]-a.verts[start+j*steps+(i+steps-1)%steps]
			var v:Vector3=a.verts[high+i]-a.verts[low+i]
			var normal:=v.cross(u).normalized()
			if normal.is_zero_approx():normal=Vector3.UP
			a.normals.append(normal)
			if j:
				a.indices.append_array(PackedInt32Array([p-steps,q-steps,p,q-steps,q,p]))

static func cap(a,start:int,steps:int,top:bool)->void:
	for i in range(1,steps-1):
		var left:=start+i
		var right:=left+1
		a.indices.append_array(PackedInt32Array([start,left,right] if top else [start,right,left]))

static func blend(a,index:int,second:int,t:float)->void:
	if t<=.00001:return
	var k:=index*4
	a.bone_ids[k+1]=second
	a.weights[k+1]=t
	a.weights[k]=1.-t

# y, x, z, width radius, depth radius. Each puff is pinched at the
# turned cuff. A row just inside each hem keeps its fold in sharp relief.
const BLOUSE:=[
	[1.252,.174,-.013,.028,.034],[1.257,.174,-.013,.041,.046],
	[1.268,.174,-.013,.040,.044],[1.282,.174,-.013,.052,.058],
	[1.307,.176,-.012,.057,.068],[1.325,.176,-.011,.054,.067],
	[1.352,.166,-.009,.046,.062],[1.384,.153,-.005,.050,.064],
	[1.421,.145,.000,.053,.065],[1.453,.139,.000,.049,.058],
	[1.479,.134,.000,.037,.043],[1.494,.124,.000,.020,.024],
	[1.498,.119,.000,.006,.006]]
const CUFF:=[
	[1.225,.176,-.014,.033,.036],[1.226,.176,-.014,.046,.048],
	[1.231,.176,-.014,.049,.052],[1.242,.175,-.014,.047,.051],
	[1.261,.172,-.013,.049,.053],[1.268,.171,-.013,.048,.052],
	[1.271,.171,-.013,.044,.048],[1.271,.171,-.013,.037,.041]]

static func blouse(a,sk:Skeleton3D,side:int,suffix:String,outfit:int,stock:bool,shirt:Color)->void:
	var begin:int=a.verts.size()
	# Both cuffs hang down in the field. Only a posed kimono needs a
	# separate roll over the bent arm holding the basket strap.
	var folds:=PackedFloat32Array()
	for hem in [false,true]:
		var profile:Array=CUFF if hem else BLOUSE
		if hem and outfit==1:
			# Turn the silk back into the bell. The shadow is at the top
			# of the lining, leaving a hollow opening around the elbow.
			profile=[[1.278,.172,-.013,.028,.029],[1.257,.174,-.013,.036,.038],
				[1.234,.176,-.014,.042,.044],[1.225,.176,-.014,.042,.045],
				[1.222,.176,-.014,.045,.047],[1.224,.176,-.014,.048,.050],
				[1.231,.176,-.014,.049,.052],[1.242,.175,-.014,.049,.052],
				[1.265,.172,-.013,.050,.054],[1.27,.171,-.013,.048,.052],
				[1.272,.171,-.013,.038,.041]]
		var start:int=a.verts.size()
		var steps:=16 if hem else 20
		for j in profile.size():
			var row:Array=profile[j]
			var y:float=row[0]
			var t:=clampf((1.495-y)/.235,0.,1.)
			var lower:=1.-smoothstep(1.26,1.34,y)
			for i in steps:
				var phase:=TAU*i/steps
				var x:=cos(phase)*side
				var z:=sin(phase)
				var pleat:=sin(phase*6.+1.8*t)+.46*cos(phase*4.-3.*t)
				var fold:=.008*pleat if hem else (.019+.054*lower)*pleat
				var flare:=1.+(lower*.94+.22 if outfit==1 else (.42 if outfit==2 else .13 if outfit==3 else .0))
				var rx:float=row[3]*x*(1.+fold)*flare
				var rz:float=row[4]*z*(1.+fold)*flare
				var p:=Vector3((row[1]+rx)*side,y+rx*.31*lower,row[2]+rz)
				if outfit==1:
					p.y-=.029*lower
					p.x+=.018*lower*side
					# Flare toward the wrist as the silk gathers at the elbow.
					# The outer arc hangs lower, while the top lifts towards
					# the palm on the side that catches the falling petal.
					p.x+=.006*side*lower
					if side==-1:
						var pivot:=Vector3(-.194,1.196,-.014)
						p=p.lerp(pivot+Basis(Vector3.RIGHT,-.47)*(p-pivot)+Vector3(-.004,.001,.012),lower)
					folds.append(lower)
				a.verts.append(p)
				var tint:=shirt.lightened(.11) if hem else shirt
				var crease:=.93+(.07+.05*lower)*pleat-.18*maxf(-x,0.)
				if hem:
					crease=[.21,.34,.51,.68,.77,.94,1.,.96,.89,.73,.44][j] if outfit==1 else [.54,.70,.9,.98,.98,.88,.62,.49][j]
				elif j<4:crease*=[.48,.57,.70,.9][j]
				if outfit==1 and hem:tint=Color("#ffe6cb")
				var pigment:=tint*Color(crease,crease,crease)
				a.colors.append(pigment)
				var tex:=Vector2(752.-t*14.-x*10.,285.+t*66.)
				if hem:tex=Vector2(743.-x*13.,359.+(1.27-y)*278.+x*3.)
				if outfit==1:tex=Vector2(206.-t*22.-x*12.,297.+t*64.)
				if outfit==2:tex=Vector2(721.-t*23.-x*16.,286.+t*75.)
				if outfit==3:tex=Vector2(1221.-t*43.-x*18.,284.+t*73.+x*8.)
				var dye:=.56 if stock else .09
				if outfit==3 and stock:dye=.98 if not hem else .07
				if hem and outfit==1:dye=.04
				a.paint(a.verts.size()-1,tex,dye*minf(1.,crease))
		surface(a,start,steps)
		if hem and outfit>0:
			# Close the shadow side of the folded sleeve. The top of the
			# fold is part of the blouse, the inside looks toward the elbow.
			cap(a,start,steps,false)
			cap(a,start,steps,true)
			for k in range(start,start+steps):
				a.colors[k]=shirt.darkened(.417)
	a.bind_to(sk,"upperarm"+suffix)
	var chest:=sk.find_bone("chest")
	var lower_arm:=sk.find_bone("lowerarm"+suffix)
	for k in range(begin,a.verts.size()):
		var p:Vector3=a.verts[k]
		var fixed:float=1.-smoothstep(.096,.176,absf(p.x))
		if not folds.is_empty() and folds[k-begin]>0.:
			if side==1:blend(a,k,sk.get_bone_count(),folds[k-begin])
			else:blend(a,k,lower_arm,.22*folds[k-begin])
		else:
			blend(a,k,chest,fixed*smoothstep(1.343,1.442,p.y))

# Continuous from the base of the fingers through wrist and elbow.
const ARM:=[
	[.872,.305,.026,.008,.023],[.883,.305,.026,.017,.036],
	[.897,.303,.026,.023,.042],[.918,.295,.026,.025,.042],
	[.936,.288,.025,.025,.036],[.953,.282,.024,.022,.030],
	[.968,.277,.024,.021,.027],[.985,.272,.022,.023,.029],
	[1.010,.263,.020,.025,.031],[1.044,.249,.016,.029,.035],
	[1.087,.232,.009,.035,.038],[1.123,.218,.001,.038,.041],
	[1.151,.208,-.008,.037,.040],[1.173,.201,-.014,.035,.037],
	[1.190,.195,-.015,.034,.036],[1.209,.188,-.015,.034,.037],
	[1.233,.181,-.014,.036,.038],[1.253,.175,-.013,.036,.037],
	[1.289,.170,-.012,.031,.034]]
# Palm coordinates follow the bind axis from the wrist to the middle
# knuckle. +Y is the back of the hand, +Z the thumb side.
static func hand_point(side:int,p:Vector3)->Vector3:
	return Vector3(side*(.283+.32*p.x+.947*p.y),.968-.947*p.x+.32*p.y,.024+p.z)

# The four long fingers bend at different rates. Three short arcs keep
# a rounded knuckle through the proximal, middle and terminal phalanges.
static func finger_path(n:int,outfit:int,side:int)->Array[Vector3]:
	var spread:=outfit==1 and side==-1
	var pinch:=outfit in [1,3] and side==1
	var glove:=outfit==2
	var path:Array[Vector3]=[]
	if n==4:
		if glove:
			# The padded thenar curves inward to rest against the short
			# rail. Keep the thumb relaxed when the frame is absent.
			var pad:=.004 if side<0 else .0
			return [
				Vector3(.020,-.006,.010),Vector3(.024,-.020,.021),Vector3(.030,-.035,.030),
				Vector3(.035,-.054,.037),Vector3(.041,-.069,.043),Vector3(.049,-.079+pad,.046),
				Vector3(.061,-.085+pad,.047),Vector3(.072,-.086+pad,.045),Vector3(.076,-.086+pad,.043)]
		if pinch and outfit==3:
			return [
				Vector3(.022,-.007,.014),Vector3(.035,-.017,.026),Vector3(.051,-.032,.034),
				Vector3(.070,-.045,.035),Vector3(.089,-.052,.031),Vector3(.102,-.057,.024),
				Vector3(.114,-.059,.020),Vector3(.121,-.058,.016),Vector3(.124,-.058,.015)]
		if pinch:
			return [
				Vector3(.021,-.005,.014),Vector3(.032,-.017,.026),Vector3(.043,-.027,.036),
				Vector3(.057,-.034,.041),Vector3(.070,-.039,.042),Vector3(.082,-.042,.037),
				Vector3(.090,-.043,.032),Vector3(.095,-.042,.028),Vector3(.097,-.041,.026)]
		var fan:=.953 if spread else .79
		return [
				Vector3(.022,-.006,.016),Vector3(.032,-.014,.028),Vector3(.042,-.021,.040*fan),
				Vector3(.054,-.023,.053*fan),Vector3(.064,-.024,.060*fan),Vector3(.077,-.026,.065*fan),
				Vector3(.085,-.026,.067*fan),Vector3(.091,-.026,.067*fan),Vector3(.094,-.026,.066*fan)]
	var across:float=[.0298,.0095,-.0118,-.031][n]
	var reach:float=[.081,.089,.082,.067][n]
	var root:=Vector3([.060,.061,.059,.054][n],[.001,.004,.003,-.002][n],across*(1.14 if glove else (.946 if pinch else 1.)))
	path.append(root)
	var curl:=.31+.096*n
	var splay:float=[.054,.024,-.009,-.054][n]
	if spread:
		curl=[.47,.38,.51,.63][n]
		splay=[.097,.03,-.034,-.107][n]
	elif pinch:
		curl=[.56,1.32,1.38,1.41][n] if outfit==3 else [.70,.82,.86,.89][n]
		if outfit==3 and n==0:reach+=.011
		if n>0:splay*=.28
	elif glove:
		curl=.39+.033*n
		reach*=1.01
		splay=-.007-.004*n
	for j in 8:
		var step:float=[.176,.181,.113,.155,.14,.10,.095,.04][j]
		var bend:float=[-.04,.065,.285,.455,.655,.835,.95,1.][j]*curl*2.
		if glove:bend=clampf(bend*1.84-.164,-.066,.896)
		var heading:=Vector3(cos(bend),-sin(bend),splay).normalized()
		var point:=path[-1]+reach*step*heading
		if glove:
			# Place the pads on the front plane of the wooden frame.
			var pad:float=[-.0005,-.0025,.0035,.016][n] if side<0 else [-.002,-.007,-.006,.001][n]
			point.y+=step*pad
		path.append(point)
	return path

static func digit_surface(a,side:int,n:int,outfit:int,skin:Color)->void:
	var glove:=outfit==2
	var path:=finger_path(n,outfit,side)
	var base:int=a.verts.size()
	var scale:float=[.01025,.0105,.0099,.00885,.013][n]*(1.39 if glove else 1.08)
	for j in range(8,-1,-1):
		var radius:float=[1.07,1.084,1.,1.02,.92,.94,.90,.693,.20][j]*scale
		if n==4 and glove:radius*=1.+.38*(1.-smoothstep(.0,5.,j))
		var point:=hand_point(side,path[j])
		var t:=(hand_point(side,path[mini(j+1,8)])-hand_point(side,path[maxi(j-1,0)])).normalized()
		var outward:=Vector3.BACK.cross(t).normalized()*side
		var width:=t.cross(outward).normalized()*side
		for i in 7:
			var phi:=TAU*i/7.
			var x:=cos(phi)*side
			var z:=sin(phi)
			var p:=point+radius*(x*outward*.954+z*width)
			a.verts.append(p)
			var shade:=.106*absf(z)+.048*maxf(-x,0.)+.027*maxf(.0,1.-j*.37)
			if j==3 or j==5:shade+=.043*maxf(-x,.0)
			var tint:=skin.lerp(Color("#e67b5e"),.21+.034*j) if not glove else skin
			if glove:tint=tint.lightened(.064*maxf(.0,x))
			elif j in [5,6,7] and x>.39:tint=tint.lerp(Color("#ffd0b6"),.49 if j==6 else .27)
			var web:=1.-smoothstep(.0,3.,j)
			shade*=1.-web*.7
			a.colors.append(tint.darkened(shade))
			a.paint(a.verts.size()-1,Vector2.ZERO,0.,.56)
	surface(a,base,7)
	# Blend the common rays into the knuckle pad.
	for i in 63:
		var root:=smoothstep(30.,53.,i)
		var vert:Vector3=a.verts[base+i]
		var radial:=Vector3(.947*side,.32,.0)
		var width:=(vert.z-.024)/(.05 if glove else .04)
		var high:=(vert-Vector3(.283*side,.968,.024)).dot(radial)
		var knuckle:=(radial*high*69.+Vector3.BACK*width*.6).normalized()
		a.normals[base+i]=a.normals[base+i].lerp(knuckle,.85*root).normalized()
	cap(a,base,7,false)
	cap(a,a.verts.size()-7,7,true)

static func arm(a,sk:Skeleton3D,side:int,suffix:String,outfit:int,shirt:Color)->void:
	var glove:=outfit==2
	var skin:=Color("#ffb88b") if not glove else Color("#ffb533")
	var start:int=a.verts.size()
	for ring in ARM.size():
		var row:Array=ARM[ring]
		var y:float=row[0]
		var palm:float=1.-smoothstep(.91,.982,y)
		for i in 14:
			var phi:=TAU*i/14.
			var x:=cos(phi)*side
			var z:=sin(phi)
			var r:=1.235 if glove else 1.
			if outfit>0:
				r*=1.+.095*smoothstep(.932,1.04,y)
				# Keep the point of the elbow round at a sharp bend.
				if not glove:r*=1.+.19*exp(-pow((y-1.189)*30.,2.))
			if glove:
				r+=.18*exp(-pow((y-.954)*27.,2.))
				r+=.48*smoothstep(.999,1.051,y)
				r+=.13*exp(-pow((y-1.072)*44.,2.))
			var knuckle:float=palm*(1.-smoothstep(.88,.921,y))
			var p:=Vector3((row[1]+r*row[3]*x-.009*palm*z)*side,y+.002*x+.004*knuckle*z*z,row[2]+r*row[4]*z)
			if ring<6:
				# Taper the metacarpals into the webs rather than ending
				# the palm in a flat disc over the finger roots.
				var along:float=[.084,.078,.068,.050,.033,.016][ring]
				var half_width:float=[.030,.040,.041,.041,.036,.030][ring]
				var depth:float=[.008,.013,.017,.020,.022,.021][ring]
				var cup:=smoothstep(.017,.077,along)
				along-=cup*(.006*z*z-.003*z)
				var lift:float=depth*x+cup*(.001-.004*z*z)
				p=hand_point(side,Vector3(along,lift*r,half_width*r*z))
			a.verts.append(p)
			var warmth:=.12+.14*palm+.20*exp(-pow((y-1.19)*28.,2.))
			var tint:=skin.lerp(Color("#ed8055"),warmth)
			if glove:tint=skin if y<1.05 else shirt
			var shade:float=.125*maxf(.0,-x)+.18*smoothstep(1.176,1.234,y)
			if not glove:shade+=palm*(.019+.048*maxf(.0,-x))+.032*knuckle
			a.colors.append(tint.darkened(shade))
			if glove and y>1.085:
				a.colors[-1]=shirt.darkened(.17*absf(sin(y*57.+.4*x))+.21*smoothstep(1.135,1.23,y))
			var v:=clampf((1.214-y)/.231,0.,1.)
			var tex:=Vector2(740.-v*38.-x*7.,384.+v*86.)
			a.paint(a.verts.size()-1,tex,.40*(1.-palm) if outfit==0 else .0,.69)
	surface(a,start,14)
	cap(a,start,14,false)
	if glove:
		# A rolled leather edge covers the join to the padded sleeve.
		var sleeve_z:=.009
		for pos in [[1.048,.247,.043],[1.054,.246,.063],[1.061,.244,.073],[1.084,.234,.077],[1.092,.232,.075],[1.097,.231,.048]]:
			for i in 14:
				var phi:=TAU*i/14.
				a.verts.append(Vector3(pos[1]*side+pos[2]*cos(phi),pos[0]+.012*side*cos(phi),sleeve_z+pos[2]*sin(phi)))
				a.colors.append(Color("#ffbe43") if pos[0]>1.059 else Color("#df8323"))
		surface(a,a.verts.size()-84,14)
	a.bind_to(sk,"lowerarm"+suffix)
	var upper:=sk.find_bone("upperarm"+suffix)
	var wrist:=sk.find_bone("hand"+suffix)
	for k in range(start,a.verts.size()):
		var y:float=a.verts[k].y
		if y>1.12:blend(a,k,upper,smoothstep(1.155,1.247,y))
		else:blend(a,k,wrist,1.-smoothstep(.922,1.017,y))
	for n in 5:digit_surface(a,side,n,outfit,skin)
	a.bind_to(sk,"hand"+suffix)

# Sole, bevel, leather vamp and shaft in one profile. At a given height the
# 2nd and 3rd values are heel and toe Z. The next is the half width.
const LEATHER:=[
	[.001,-.0001,.0001,.0001,.70],[.001,-.089,.154,.071,.82],
	[.006,-.096,.159,.075,.95],[.022,-.096,.159,.076,.89],
	[.028,-.096,.159,.076,.94],[.031,-.097,.161,.077,.91],
	[.034,-.096,.160,.076,1.],[.037,-.094,.157,.075,.75],
	[.039,-.090,.151,.070,.69],[.048,-.092,.153,.071,.90],
	[.065,-.092,.150,.070,1.],[.084,-.090,.139,.066,1.04],
	[.098,-.088,.119,.063,1.],[.108,-.087,.102,.062,.78],
	[.120,-.086,.081,.060,.86],[.135,-.084,.062,.058,.94],
	[.153,-.082,.054,.058,.90],[.174,-.080,.051,.056,.97],
	[.207,-.082,.050,.054,1.],[.236,-.083,.052,.055,.92],
	[.246,-.086,.054,.063,.87],[.260,-.086,.054,.063,.90],
	[.274,-.081,.051,.059,.67],[.278,-.016,-.010,.005,.54]]

static func boot(a,sk:Skeleton3D,side:int,suffix:String,outfit:int,stock:bool,shoe:Color)->void:
	var marine:=outfit==3
	if marine and stock:shoe=Color("#fff0d9")
	var brass:=Color("#bf8040")
	var cord:=Color("#97532a") if not marine else Color("#ffecd4")
	var sole:=Color("#482e24") if not marine else Color("#e8bf90")
	var welt:=Color("#ab6738") if not marine else Color("#293858")
	var start:int=a.verts.size()
	for j in LEATHER.size():
		var row:Array=LEATHER[j]
		for i in 20:
			var phi:=TAU*i/20.
			var u:=cos(phi)*side
			var v:=sin(phi)
			var z:=lerpf(row[1],row[2],.5+.5*v)
			var x:float=row[3]*u*(1.+.136*v*(1.-smoothstep(.096,.153,row[0])))
			var y:float=row[0]
			if j<=2:
				# The rear edge is the first point to meet the paving on
				# a long running stride. Blend it into the stacked heel.
				y+=.0034*(1.-smoothstep(-.082,-.034,z))
				# The arch rises between the heel and the ball of the foot.
				y+=.013*smoothstep(-.044,-.026,z)*(1.-smoothstep(.002,.050,z))
			elif j>=10 and j<14:
				y+=.003*cos(phi*2.7+.3)*maxf(0.,v)
			# Dome the vamp over the toes. A slight lift in the centre of
			# the outsole gives the toe its rounded, turned-up profile.
			if j<=8:
				y+=.005*smoothstep(.067,.156,z)*(1.-u*u)
				if j in [1,2]:y+=.003*maxf(.0,v)**3
			else:
				# Follow the curved cap seam down the sides of each toe.
				# The outer quarter continues into the ankle above this seam.
				var arch:=smoothstep(.044,.107,y)*(1.-smoothstep(.108,.151,y))
				y-=.039*u*u*arch*smoothstep(-.062,.026,z)
				if j in [13,14]:y+=.003*maxf(v,0.)
				if j>=15 and j<=19:
					z+=.003*sin(4.*phi+.8)*smoothstep(.6,.9,v)
			if marine and j>=13:
				y=.108+(y-.108)*.401
				x*=1.-.16*smoothstep(.112,.175,y)
			var p:=Vector3(side*(.127+x+.048*(z+.016)),y,z)
			a.verts.append(p)
			var tint:=sole if j<=4 else (welt if j<8 else shoe)
			if stock and not marine and j>=8:tint=tint.lerp(Color("#62362b"),.55)
			var shade:float=row[4]*(1.-.085*maxf(-u,.0))
			if j>=13 and v>.90:shade*=.84 if v>.99 else .54
			if j>=14 and j<22 and v>.77 and v<.88:shade*=.96
			if j>=19 and j<=20:shade*=1.08 if j==20 else .91
			if j==18:shade*=.86
			if j==17 and absf(u)>.4:shade*=1.08
			if j==14:shade*=.86
			var fold:=.078*sin(77.*y+.84*u)*smoothstep(.115,.19,y)
			if j==5 and not marine:tint=welt.lightened(.26)
			a.colors.append(tint*Color(shade+fold,shade+fold,shade+fold))
			var tex:=Vector2(753.+28.*u,clampf(911.-435.*y,861.,894.))
			if outfit in [1,2]:tex=Vector2(680.+18.*u,929.-clampf((y-.035)/.060,.0,1.)*21.)
			if marine:tex=Vector2(1289.+30.*u,932.-clampf((y-.035)/.080,.0,1.)*21.)
			var mix:=.52 if stock else .09
			mix*=.12+.88*smoothstep(-.10,.76,v)
			if j<9:mix=.0
			elif j>=13:mix=.0
			a.paint(a.verts.size()-1,tex,mix)
	surface(a,start,20)
	cap(a,start,20,false)
	cap(a,a.verts.size()-20,20,true)
	# Collar of the tongue and cross-lacing. Two rows of brass eyelets sit
	# in the leather, with the crossings standing proud of the tongue.
	var rows:=[Vector2(.131,.066),Vector2(.166,.054),Vector2(.207,.051)]
	for edge in [-1,1]:
		var points:Array=[]
		for j in rows.size():
			var yz:Vector2=rows[j]
			var center:=Vector3((.127+.048*(yz.y+.016))*side+.029*edge,yz.x,yz.y-.007)
			points.append(center)
			a.shape("petal",center,Vector3(.019,.020,.011),brass,Vector3(-.25,0.,0.))
			a.shape("petal",center+Vector3(.0,.0,.004),Vector3(.013,.014,.005),shoe.darkened(.68))
			if j<rows.size()-1:
				var next:Vector2=rows[j+1]
				var path:Array=[]
				for t in [.0,.22,.52,.78,1.]:
					var mid:=yz.lerp(next,t)
					var rise:float=sin(PI*t)*(.008+.003*edge)
					path.append(Vector3((.127+.048*(mid.y+.016))*side+edge*.029*(1.-2.*t),mid.x+.003*sin(PI*t)*edge,mid.y-.001+rise))
				lace(a,path,cord,.0051)
		var flap:Array=[]
		flap.append(Vector3(.131*side+.043*edge,.088 if marine else .089,.072))
		for q in points:flap.append(q+Vector3(.010*edge,.0,-.010))
		flap.append(Vector3(.131*side+.036*edge,.23,.032))
		lace(a,flap,shoe.darkened(.43),.0025)
		# A short tie with unequal tips hangs over the top eyelets.
		var knot:=Vector3(.131*side,.202,.064)
		var tail:=[points[-1],knot+Vector3(.015*edge,.0,-.008),knot,
				knot+Vector3(.018*edge,-.009,.003),
				knot+Vector3(.030*edge,-.026,.004),
				knot+Vector3(.037*edge,-.052-.008*edge,-.004)]
		lace(a,tail,cord.lightened(.05),.0048)
		a.shape("petal",tail[-1],Vector3(.008,.015,.008),brass)
	a.shape("petal",Vector3(.131*side,.202,.064),Vector3(.017,.015,.013),cord)
	# Seam between the cap toe and quarters follows the front of the vamp.
	var toe_start:int=a.verts.size()
	var toe:Array=[]
	for i in 11:
		var v:Vector3=a.verts[start+13*20+i]
		var normal:Vector3=a.normals[start+13*20+i]
		toe.append(v+normal*(-.004 if i in [0,10] else .0007))
	lace(a,toe,shoe.darkened(.53),.0021)
	a.bind_to(sk,"foot"+suffix)
	var shin:=sk.find_bone("lowerleg"+suffix)
	for k in range(start,a.verts.size()):
		# The toe seam was sampled from the finished vamp. Compress
		# only the eyelets, laces and side seams, once, with the upper.
		if marine and k>=start+20*LEATHER.size() and k<toe_start:
			var p:Vector3=a.verts[k]
			p.y=.108+.401*(p.y-.108)
			p.x=lerpf(p.x,.127*side,.092*smoothstep(.11,.155,p.y))
			p.z+=.002
			a.verts[k]=p
		var h:float=a.verts[k].y
		var flex:=smoothstep(.115,.171,h) if marine else smoothstep(.121,.229,h)
		blend(a,k,shin,flex)

static func lace(a,path:Array,tint:Color,radius:float)->void:
	var start:int=a.verts.size()
	for i in path.size():
		var heading:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(i-1,0)]).normalized()
		var right:=heading.cross(Vector3.BACK).normalized()
		var front:=right.cross(heading)
		for j in 6:
			var theta:=TAU*j/6.
			var radial:=right*cos(theta)+front*sin(theta)
			a.verts.append(path[i]+radial*radius)
			a.colors.append(tint.lightened(.13*maxf(.0,radial.y)).darkened(.23*maxf(.0,-radial.y)))
	surface(a,start,6)
