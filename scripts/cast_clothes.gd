extends RefCounted
## Body patterns on the civilian rig. Every trim follows the underlying
## garment's skeleton and shares its atlas and draw call.
const Couture=preload("res://scripts/couture28.gd")
const Atelier=preload("res://scripts/finery26.gd")
const IVORY:=Color("#fff0cf")
const TOMATO:=Color("#e64339")
const GOLD:=Color("#ffbc35")
const DENIM:=Color("#33446a")
const BOOTS:=Color("#76402a")

# Every applique uses coordinates on a seam of the underlying garment.
# A curved band can taper into a lapel or run the full height of an apron.
const JACKET:=[[.572,.292,.202],[.588,.328,.239],[.599,.331,.247],[.641,.321,.25],[.719,.291,.229],[.784,.272,.211],[.882,.281,.217],[.976,.301,.236],[1.054,.302,.232],[1.128,.278,.219],[1.179,.205,.168],[1.217,.117,.11]]
const HONEY:=Color("#e79a37")
const CLARET:=Color("#932e3e")
const FERN:=Color("#375743")
const BROWN:=Color("#844623")
const APRON:=Color("#fff0cf")
const PINK:=Color("#e66078")
const NAVY:=Color("#223961")

static func on_cloth(rows:Array,u:float,h:float,offset:float)->Vector3:
	var lower=rows[0]
	for k in range(1,rows.size()):
		var upper=rows[k]
		if h<=upper[0] or k==rows.size()-1:
			var t:=clampf(inverse_lerp(lower[0],upper[0],h),0.,1.)
			return Vector3(sin(u)*(offset+lerpf(lower[1],upper[1],t)),h,cos(u)*(offset+lerpf(lower[2],upper[2],t)))
		lower=upper
	return Vector3.ZERO

static func band(a,rows:Array,c:Color,path:Array,offset:=.011,n:=4,trim:=false)->void:
	var start:int=a.verts.size()
	for i in path.size():
		var p=path[i]
		for k in n+1:
			var u:=lerpf(p[1],p[2],float(k)/n)
			var border:=k==0 or k==n
			var h:float=p[0]
			a.verts.append(on_cloth(rows,u,h,offset-(.002 if border else .0)))
			a.normals.append(Vector3(sin(u),.14,cos(u)).normalized())
			a.colors.append(c.lerp(IVORY,.67) if trim and border else c.darkened(.07*float(border)))
			if i and k:
				var j:=start+i*(n+1)+k
				a.indices.append_array(PackedInt32Array([j-n-2,j-1,j-n-1,j-n-1,j-1,j]))

# Smooth fabric-covered studs and little pressed petals use the small
# welded six-section sphere, keeping details inside the crowd budget.
static func stud(a,p:Vector3,c:Color,size:=.047)->void:
	a.shape("petal",p,Vector3(size,size,.62*size),c)

static func flower(a,p:Vector3,c:Color,r:float)->void:
	for i in 5:
		var t:=i*TAU/5.
		a.shape("petal",p+Vector3(sin(t),cos(t),0)*r*.53,Vector3(.68,1.08,.40)*r,c,Vector3(0,0,-t))
	stud(a,p+Vector3.BACK*r*.20,GOLD,.67*r)

static func buttons(a,u:float,color:Color,n:int,step:float,top:=1.066)->void:
	for i in n:
		var p:=on_cloth(JACKET,u,top-step*i,.029)
		stud(a,p,color,.043)

static func coat(a,shirt:Color,side:Color,opening:float,lapel:=true)->void:
	band(a,JACKET,shirt,[[.744,-opening,opening],[.875,-opening,opening],[.98,-opening,opening],[1.055,-opening,opening],[1.128,-.39,.39],[1.171,-.5,.5]],.011,8)
	for s in [-1,1]:
		var points:Array=[]
		for row in [[.753,opening],[.88,opening],[.98,opening],[1.058,opening],[1.128,.39],[1.164,.5]]:
			var mid:float=row[1]*s
			points.append([row[0],mid-.034,mid+.034])
		band(a,JACKET,side,points,.022,2)
		if lapel:
			points=[]
			for row in [[.936,opening,opening+.021],[1.03,opening,.539],[1.098,.39,.825],[1.119,.454,.643],[1.149,.55,.894],[1.183,.733,.905]]:
				points.append([row[0],row[1],row[2]] if s==1 else [row[0],-row[2],-row[1]])
			band(a,JACKET,side,points,.026,4,true)

static func smock(a,rows:Array,c:Color,hem:float,w:float)->void:
	band(a,rows,c,[[hem+.066,-w*.82,w*.82],[hem+.094,-w,w],[.47,-w,w],[.581,-w,w],[.694,-w,w]],.023,12,true)
	for side in [-1,1]:
		var u:float=.50*w*side
		band(a,rows,c.darkened(.12),[[.419,u-.122,u+.122],[.443,u-.195,u+.195],[.563,u-.19,u+.19]],.036,5)
		band(a,rows,CLARET,[[.551,u-.194,u+.194],[.569,u-.194,u+.194]],.041,5)
		flower(a,on_cloth(rows,u,.497,.046),PINK,.042)

static func token(a,u:float,height:float,dye:Color)->void:
	var p:=on_cloth(JACKET,u,height,.034)
	stud(a,p,GOLD,.104)
	stud(a,p+Vector3.BACK*.024,dye,.079)
	stud(a,p+Vector3(-.011,.012,.046),IVORY,.02)

# Gussets folded on a curved last. Each bag sits on the belt, with the
# flap and its fasteners in the same local space as the leather shell.
static func satchel(a,id:String)->void:
	var dye:=BROWN
	var w:=.102
	var h:=.126
	var tilt:=.46
	var anchor:=Vector3(.269,.634,.168)
	match id:
		"post":
			dye=Color("#8d4621")
			w=.159
			h=.126
			anchor=Vector3(.247,.615,.214)
			tilt=.34
		"botanist":
			dye=Color("#875931")
			w=.115
			h=.144
		"kettle":
			dye=Color("#c37323")
			w=.089
			h=.103
			anchor=Vector3(.298,.607,.152)
			tilt=.74
		"rain","biker":
			dye=Color("#996134") if id=="rain" else Color("#bc9051")
			w=.094
			h=.094
			anchor=Vector3(.318,.655,.079)
			tilt=.95
		"porter","sailor":
			dye=Color("#673921")
			w=.113
			h=.093
			anchor=Vector3(.299,.642,.153)
			tilt=.66
	var first:int=a.verts.size()
	var width:float=.55 if id in ["post","driver","botanist"] else .79
	var rows:=[[-h,.01,.004],[-h*.99,w*.53,.037],[-h*.89,w*.84,.054],[-h*.69,w*.98,.066],[-h*.29,w,.07],[.47*h,w*.977,.068],[.76*h,w*.94,.063],[h*.9,w*.81,.05],[h*.93,.002,.001]]
	a.form(Vector3.ZERO,rows,dye,16)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.x=signf(p.x)*w*pow(absf(p.x)/w,width)
		a.verts[i]=p
		a.colors[i]=dye.darkened(.22*(1.-smoothstep(-h,.0,p.y)))
	var flap:int=a.verts.size()
	a.form(Vector3(0,0,.027),[[-.06*h,.005,.003],[-.016*h,.59*w,.036],[.082*h,w*.824,.049],[.275*h,w*.989,.058],[.591*h,w*.993,.055],[.854*h,w*.95,.049],[h,w*.78,.035],[h*1.022,.001,.001]],dye.lightened(.11),16)
	for i in range(flap,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.y+=h*.22*pow(absf(p.x)/w,2.)
		a.verts[i]=p
		if 16<=i-flap and i-flap<32:a.colors[i]=dye.darkened(.21)
	if id in ["botanist","sailor","driver"]:
		for side in [-1,1]:
			var x:float=.44*w*side
			a.form(Vector3(x,0,.074),[[-.42*h,.004,.002],[-.33*h,.019,.008],[.57*h,.02,.012],[.886*h,.017,.007]],dye.darkened(.36),8)
			stud(a,Vector3(x,.07*h,.086),GOLD,.032)
	elif id=="kettle":
		flower(a,Vector3(0,.14*h,.079),IVORY,.043)
	else:
		stud(a,Vector3(0,.11*h,.078),dye.darkened(.43),.071)
		stud(a,Vector3(0,.11*h,.089),GOLD,.05)
		if id=="post":
			for j in 3:
				a.shape("box",Vector3((j-1)*.059,.124,-.01),Vector3(.088,.09,.019),IVORY.darkened(.06*j),Vector3(.11,.0,.12*j-.17))
	var rotation:=Basis.from_euler(Vector3(.0,tilt,.067 if id=="post" else -.086))
	for i in range(first,a.verts.size()):
		a.verts[i]=rotation*a.verts[i]+anchor
		a.normals[i]=rotation*a.normals[i]

# Round a raised toe and taper the instep back towards the ankle. A low
# separate welt reads clearly even at the scale of a moving market queue.
static func shoe(a,x:float,side:int,leather:Color,id:String)->void:
	var first:int=a.verts.size()
	var trainer:=id in ["girl","biker"]
	var rain:=id=="rain"
	var formal:=id in ["queen","grandma","mill","summer","perfume","seller","jam"]
	var toe:=Vector3(x,.0,.055)
	var welt:=APRON if trainer or rain else leather.lerp(Color("#de9353"),.46)
	var sole:=leather.darkened(.58)
	a.form(toe,[[.0,.003,.008],[.0,.104,.163],[.005,.124,.191],[.017,.132,.203],[.03,.132,.204],[.04,.126,.199]],sole,16)
	a.form(toe,[[.026,.129,.202],[.03,.133,.206],[.039,.13,.205],[.044,.125,.199]],welt,16)
	var upper:int=a.verts.size()
	a.form(toe,[[.04,.119,.194],[.051,.125,.196],[.072,.123,.193],[.091,.113,.182],[.108,.101,.166],[.12,.088,.145],[.132,.077,.122],[.151,.074,.102],[.162,.067,.088]],leather,16)
	for i in range(upper,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.z-=.051*smoothstep(.087,.156,p.y)
		a.verts[i]=p
		var wax:=smoothstep(.049,.095,p.y)*smoothstep(.087,.243,p.z)
		a.colors[i]=leather.lerp(Color("#ffbe76"),.18*wax).darkened(.14*(1.-smoothstep(.04,.087,p.y)))
	var shaft:=Vector3(x,0,-.021)
	a.form(shaft,[[.067,.106,.11],[.092,.106,.12],[.131,.099,.108],[.16,.101,.108],[.18,.109,.115],[.187,.092,.102]],leather,14)
	if formal:
		a.form(shaft,[[.157,.102,.107],[.16,.108,.115],[.172,.108,.116],[.177,.105,.113]],welt,14)
		stud(a,Vector3(x+.072*side,.167,.065),GOLD,.035)
	elif rain:
		a.form(shaft,[[.157,.103,.119],[.184,.114,.125],[.197,.121,.133],[.199,.109,.123]],welt,14)
		flower(a,Vector3(x,.135,.119),IVORY,.033)
	else:
		var lace:=IVORY if trainer else leather.lerp(Color("#ffe3a3"),.72)
		for j in 3:
			var center:=Vector3(x,.108+j*.013,.219-j*.029)
			for facing in [-1,1]:
				a.shape("box",center,Vector3(.098,.011,.012),lace,Vector3(-.4,.239*facing,.07*facing))
	var pivot:=Vector3(x,0,-.012)
	var toe_out:=Basis(Vector3.UP,side*(.157 if formal else .184))
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]-pivot
		if formal:p.x*=.899
		p.y+=.018*smoothstep(.159,.272,p.z)
		a.verts[i]=pivot+toe_out*p
		a.normals[i]=toe_out*a.normals[i]

static func suit_trim(a,id:String,shade:Color)->void:
	match id:
		"gatherer","seller","mill","jam","porter","sailor":
			for s in [-1,1]:
				var braces:=BROWN if id in ["porter","sailor"] else shade.darkened(.08)
				Atelier.braces(a,s,braces,true)
				stud(a,Vector3(s*.177,.993,.217),GOLD,.066)
			if id=="porter" or id=="sailor":
				satchel(a,id)
				if id=="sailor":
					for h in [.786,.916,1.046,1.143]:
						var wid:float=on_cloth(JACKET,1.5708,h,.006).x
						var d:float=on_cloth(JACKET,.0,h,.007).z
						var wid2:float=on_cloth(JACKET,1.5708,h+.061,.006).x
						var d2:float=on_cloth(JACKET,.0,h+.061,.006).z
						a.form(Vector3.ZERO,[[h,wid,d],[h+.061,wid2,d2]],APRON,24)
				for s in [-1,1]:
					a.shape("box",Vector3(.178*s,1.032,.22),Vector3(.095,.084,.026),GOLD,Vector3(0,.41*s,0))
					a.shape("box",Vector3(.183*s,1.032,.232),Vector3(.076,.058,.024),BROWN,Vector3(0,.41*s,0))
			elif id=="seller":
				for i in range(-2,3):
					var u:=.27*i
					band(a,JACKET,APRON,[[.748,u-.034,u+.034],[.878,u-.034,u+.034],[.974,u-.034,u+.034],[1.085,u-.034,u+.034]],.013,2)
			else:
				flower(a,on_cloth(JACKET,-.37,.935,.025),IVORY if id=="mill" else PINK,.055)
		"driver","post":
			coat(a,APRON,shade.lightened(.09),.174)
			buttons(a,0.,BOOTS,3,.091,1.004)
			token(a,-.594,1.012,HONEY)
			if id=="post":
				band(a,JACKET,BROWN,[[.743,.60,.83],[.816,.39,.61],[.983,-.105,.096],[1.101,-.46,-.26],[1.174,-.849,-.61]],.042,3,true)
				satchel(a,id)
				band(a,JACKET,TOMATO,[[.949,-.042,.042],[1.0,-.116,.116],[1.134,-.058,.058],[1.164,-.14,.14]],.023)
			else:
				satchel(a,id)
				a.form(Vector3.ZERO,[[1.133,.176,.152],[1.171,.214,.185],[1.213,.146,.138]],TOMATO,18)
				a.puff(Vector3(.028,1.107,.197),Vector3(.084,.204,.062),TOMATO,.371)
				a.puff(Vector3(.089,1.133,.182),Vector3(.073,.197,.064),TOMATO,.841)
		"kettle","perfume","chef":
			a.form(Vector3.ZERO,[[1.145,.162,.141],[1.169,.213,.184],[1.216,.164,.149]],TOMATO if id=="chef" else IVORY,18)
			if id=="chef":
				for s in [-1,1]:buttons(a,.253*s,BROWN,4,.09)
			else:
				token(a,.0,1.092,Color("#702849") if id=="perfume" else HONEY)
				buttons(a,.0,GOLD,3,.084,.964)
				if id=="kettle":
					satchel(a,id)
					flower(a,on_cloth(JACKET,-.53,.842,.027),IVORY,.052)
		"queen","summer":
			coat(a,APRON,shade.lightened(.13) if id=="summer" else HONEY,.069,false)
			for s in [-1,1]:
				Atelier.braces(a,s,shade,true)
				flower(a,on_cloth(JACKET,.663*s,1.116,.034),IVORY,.071)
			token(a,.0,1.122,FERN if id=="queen" else HONEY)
			buttons(a,.0,GOLD,3,.082,1.006)
		"gardener","botanist","rain","biker","girl","collector":
			var trim:=shade.lightened(.12)
			coat(a,CLARET if id=="collector" else APRON,trim,.285 if id!="girl" else .23,id not in ["biker","girl"])
			buttons(a,.41,GOLD if id!="rain" else BROWN,4,.075,.989)
			if id in ["rain","biker","botanist"]:
				satchel(a,id)
				if id!="botanist":
					a.form(Vector3(0,0,-.055),[[1.095,.251,.18],[1.155,.284,.221],[1.193,.237,.21],[1.225,.133,.105]],trim,20)
			if id=="collector":
				for i in 14:
					var f:=i/13.
					stud(a,on_cloth(JACKET,-.19-.806*f,.827-.064*sin(f*PI),.053),GOLD,.028)
			flower(a,on_cloth(JACKET,-.629,1.022,.052),IVORY if id!="collector" else PINK,.063)

const GUEST_IDS:=["post","chef","queen","grandma","gardener","rain","botanist","girl","summer","sailor","biker","collector"]

static func build(a,sk:Skeleton3D,role:String,variant:int,shade:Color,stars:int,supervisor:bool)->void:
	var sitter:="driver" if role=="porter" and supervisor else role
	var id:String=GUEST_IDS[variant] if role=="customer" else sitter
	var boot:=BOOTS
	var tone:=Couture.skin_color(sitter,variant)
	var skirt:=role in ["seller","gatherer","jam","perfume","mill"] or role=="customer" and variant in [2,3,7,8]
	var shirt:=shade if role=="customer" or role in ["porter","driver","kettle","perfume"] else Color("#ffdfb6")
	if id=="grandma":shirt=Color("#efc699")
	var pants:=Color("#513727") if role=="porter" else DENIM
	if role=="customer" and variant in [5,10,11]:boot=[Color("#f6ac30"),Color("#e6bc89"),Color("#572d1f")][[5,10,11].find(variant)]
	match id:
		"post":pants=NAVY
		"chef":pants=Color("#453b39")
		"gatherer","mill":pants=Color("#674235")
		"gardener":pants=Color("#415774")
		"rain":pants=Color("#697992")
		"botanist":pants=Color("#655131")
		"sailor":pants=Color("#604436")
		"biker":pants=Color("#deb686")
		"collector":pants=Color("#af8458")
		"kettle":pants=Color("#dca96c")
	match id:
		"gardener":shirt=HONEY
		"botanist":shirt=IVORY
		"post","sailor":shirt=NAVY
		"summer":shirt=IVORY
		"girl":boot=TOMATO
		"queen","perfume","summer":boot=Color("#633028")
		"driver","post","collector","grandma":boot=Color("#603433")
		"rain":shirt=Color("#ef9e29")

	for side in [-1,1]:
		var suffix:=".l" if side==1 else ".r"
		var x:float=.161*side
		if id in ["grandma","queen","summer","seller","jam","perfume"]:
			# The skirt hides the upper leg. A fitted stocking meets the boot
			# below the moving hem without sticking out through the pleats.
			a.form(Vector3(x,0,0),[[.096,.061,.061],[.184,.086,.084],[.264,.081,.083],[.334,.062,.064]],Color("#dca579"),14)
		else:
			var leg:int=a.verts.size()
			a.form(Vector3(x,0,0),[[.25,.126,.129],[.278,.141,.148],[.333,.145,.154],[.378,.148,.157],[.454,.158,.171],[.537,.164,.179],[.639,.143,.141]],pants,14)
			Couture.calf(a,leg,x,sitter,variant)
			for k in range(leg,a.verts.size()):
				a.dye[k].x*=.03 if id in ["rain","biker","chef"] else .22
				if id=="chef":a.colors[k]=pants.lightened(.23 if (k-leg)%2 else .0)
			# Unify shading across the seat and the two upper legs.
			# Their patterns meet under the same trouser yoke.
			for k in range(leg,a.verts.size()):
				var p:Vector3=a.verts[k]
				var weight:=smoothstep(.386,.526,p.y)
				var curved:=Vector3(p.x*.62,.0,p.z).normalized()
				a.normals[k]=a.normals[k].lerp(curved,weight).normalized()
				a.colors[k]=a.colors[k].lerp(pants,weight)
				a.dye[k].x*=1.-weight
			a.bind_to(sk,"upperleg"+suffix)
			leg=a.verts.size()
			a.form(Vector3(x,0,0),[[.137,.119,.122],[.183,.133,.145],[.255,.14,.151],[.295,.142,.152],[.334,.134,.144],[.378,.12,.113]],pants,14)
			Couture.calf(a,leg,x,sitter,variant)
			for k in range(leg,a.verts.size()):
				a.dye[k].x*=.03 if id in ["rain","biker","chef"] else .22
				if id=="chef":a.colors[k]=pants.lightened(.23 if (k-leg)%2 else .0)
			a.form(Vector3(x,0,0),[[.153,.125,.133],[.162,.154,.162],[.21,.149,.158],[.222,.129,.143]],Color("#e3b989") if role!="customer" or variant in [4,5,10] else pants.lightened(.13),14)
		a.bind_to(sk,"lowerleg"+suffix)
		shoe(a,x,side,boot,id)
		a.bind_to(sk,"foot"+suffix)
		var long_sleeve:=role in ["kettle","perfume"] or (role=="customer" and variant in [0,3,5,7,9,10,11])
		if long_sleeve:
			Atelier.sleeve(a,side,[[.114,.042,.049],[.153,.093,.092],[.21,.113,.124],[.266,.129,.126],[.316,.133,.137],[.377,.119,.122],[.443,.108,.107],[.474,.084,.093]],shirt)
			if id=="sailor":
				Atelier.sleeve(a,side,[[.237,.143,.146],[.297,.143,.148]],APRON)
				Atelier.sleeve(a,side,[[.367,.128,.132],[.427,.126,.125]],APRON)
			if id in ["post","collector","biker"]:
				Atelier.sleeve(a,side,[[.365,.126,.132],[.38,.125,.129]],GOLD if id=="post" else APRON)
		else:Atelier.blouse(a,side,shirt,shirt.lightened(.238))
		a.bind_to(sk,"upperarm"+suffix)
		var forearm:int=a.verts.size()
		Atelier.sleeve(a,side,[[.408,.056,.07],[.453,.085,.086],[.488,.089,.092],[.537,.092,.095],[.6,.083,.086],[.68,.067,.067],[.742,.051,.054],[.775,.049,.048]],tone)
		if long_sleeve:
			Atelier.sleeve(a,side,[[.381,.07,.07],[.418,.099,.107],[.461,.111,.115],[.508,.106,.111],[.583,.104,.104],[.679,.086,.086],[.701,.092,.093],[.709,.081,.083]],shirt)
			Atelier.sleeve(a,side,[[.674,.082,.081],[.68,.095,.096],[.689,.096,.097],[.728,.088,.089],[.735,.081,.087],[.736,.052,.051]],shirt.lightened(.105))
		a.bind_to(sk,"lowerarm"+suffix)
		Atelier.joint(a,sk,forearm,"upperarm"+suffix,.414,.52)
		var palm:int=a.verts.size()
		Atelier.hand_form(a,side,APRON if id in ["queen","kettle"] else tone,id in ["queen","kettle"])
		a.bind_to(sk,"hand"+suffix)
		Atelier.joint(a,sk,palm,"lowerarm"+suffix,.736,.801)
	if not skirt:
		var seat:int=a.verts.size()
		a.form(Vector3.ZERO,[[.489,.036,.046],[.5,.153,.102],[.526,.25,.145],[.567,.311,.176],[.628,.316,.212],[.697,.273,.211]],pants,24)
		for i in range(seat,a.verts.size()):
			var p:Vector3=a.verts[i]
			a.colors[i]=pants
			a.normals[i]=Vector3(p.x*.62,.0,p.z).normalized()
	# Hip-bound hems stay with the legs as the chest turns. Keep the
	# applied flower and rolled edge on this same bone.
	if id=="chef":
		a.form(Vector3.ZERO,[[.449,.357,.227],[.456,.381,.251],[.479,.38,.254],[.596,.356,.263],[.69,.325,.253]],APRON,28)
		a.form(Vector3.ZERO,[[.454,.383,.252],[.467,.384,.256]],Color("#dca579"),28)
		flower(a,on_cloth(JACKET,-.56,.618,.039),TOMATO,.05)
	elif id=="kettle":
		a.form(Vector3.ZERO,[[.415,.358,.238],[.421,.375,.264],[.441,.378,.265],[.533,.36,.269],[.609,.341,.267],[.689,.321,.25]],shade,24)
		a.form(Vector3.ZERO,[[.422,.378,.268],[.439,.381,.269]],APRON,24)
	elif id=="rain":
		var raincoat:=[[.404,.371,.256],[.41,.386,.267],[.441,.382,.269],[.575,.361,.263],[.686,.323,.251],[.731,.309,.245]]
		a.form(Vector3.ZERO,raincoat,shirt,28)
		band(a,raincoat,HONEY,[[.41,-.047,.047],[.54,-.055,.055],[.721,-.055,.055]],.014,2,true)
		for side in [-1,1]:
			var u:float=side*.779
			band(a,raincoat,shirt.lightened(.16),[[.497,u-.171,u+.171],[.571,u-.214,u+.214],[.6,u-.192,u+.192]],.014,5)
			stud(a,on_cloth(raincoat,u,.584,.03),BROWN,.035)
	if skirt:
		var long_dress:=role in ["jam","perfume","seller"] or (role=="customer" and variant in [2,3,8])
		var hem:=.077 if id=="queen" else (.118 if long_dress else .309)
		var bottom:=shade
		if role=="customer" and variant==7:bottom=Color("#506080")
		if role=="customer" and variant==3:
			var gown:int=a.verts.size()
			Couture.embroidered_skirt(a,hem)
			a.bind_to(sk,"hips")
			Couture.fit_skirt(a,sk,gown)
		else:
			var base:int=a.verts.size()
			var rows:=[[hem-.009,.03,.024],[hem,.439,.357],[hem+.024,.466,.371],[hem+.054,.464,.366],[.468,.397,.312],[.583,.347,.274],[.678,.301,.222],[.735,.268,.203]]
			if id=="queen":
				rows=[[hem-.009,.03,.024],[hem,.581,.389],[hem+.024,.609,.399],[hem+.054,.604,.395],[.284,.554,.363],[.468,.461,.317],[.583,.361,.274],[.678,.301,.222],[.735,.268,.203]]
			a.form(Vector3.ZERO,rows,bottom,32)
			Couture.skirting(a,base,hem,sitter,variant)
			for i in range(base,a.verts.size()):
				a.dye[i].x*=.51 if id in ["queen","summer"] else .085
				if 32<=i-base and i-base<96:
					a.dye[i].x=0.
					a.colors[i]=HONEY if id=="queen" else bottom.lightened(.27)
			if id=="queen":
				# The inset follows the same pleats and weights as the green
				# overskirt. Use a single mesh so the trim never separates.
				for i in range(base,a.verts.size()):
					var p:Vector3=a.verts[i]
					if p.z<=0.:continue
					var width:=.455*(1.-smoothstep(.121,.702,p.y))
					var angle:=absf(atan2(p.x,p.z))
					if angle<=width+.105:
						a.dye[i].x=0.
						a.colors[i]=APRON if angle<=width else HONEY
			elif id in ["seller","jam"]:
				smock(a,rows,APRON if id=="jam" else PINK.lightened(.12),hem,.91)
			elif id in ["gatherer","mill","perfume"]:
				var u:=.442
				var tint:=bottom.lightened(.12)
				band(a,rows,tint,[[.407,u-.12,u+.12],[.433,u-.23,u+.23],[.579,u-.225,u+.225]],.027,6)
				band(a,rows,GOLD,[[.564,u-.235,u+.235],[.587,u-.235,u+.235]],.031,6)
				flower(a,on_cloth(rows,u,.496,.044),IVORY if id=="mill" else PINK,.055)
			if id in ["queen","summer","girl","mill","perfume"]:
				var trim:=GOLD if id=="queen" else IVORY
				for i in 7:
					var u:float=(i-3)*.417
					if id=="queen" and not i in [0,1,5,6]:continue
					var p:=on_cloth(rows,u,hem+.092+.036*(i%2),.051 if id=="queen" else (.037 if id=="summer" else .009))
					flower(a,p,trim,.040 if id=="girl" else .053)
				if id=="queen":
					for side in [-1,1]:
						for j in 3:
							var u:float=side*(.744-.152*j)
							var p:=on_cloth(rows,u,.23+.084*j,.06-.017*j)
							flower(a,p,APRON if j%2==0 else GOLD,.057-.005*j)
			a.bind_to(sk,"hips")
			if long_dress:Couture.fit_skirt(a,sk,base)
		if role in ["seller","mill","jam"]:a.bow(Vector3(0,.709,-.273),.8,shade.lightened(.125))
	a.bind_to(sk,"hips")
	var bodice:int=a.verts.size()
	var torso:=JACKET.slice(4) if skirt else JACKET
	a.form(Vector3.ZERO,torso,shade,24)
	Couture.jacket(a,bodice,sitter,variant)
	for k in range(bodice,a.verts.size()):
		if id!="grandma":
			a.dye[k].x*=.14 if id in ["driver","chef","gatherer","post","kettle","seller","queen","collector","perfume","botanist"] else .29
		if id=="sailor":
			a.dye[k].x=0.
			a.colors[k]=NAVY
	a.form(Vector3.ZERO,[[1.136,.129,.125],[1.212,.115,.118],[1.288,.096,.103],[1.368,.095,.102]],tone,14)
	if role in ["seller","jam","mill","gatherer"] or role=="customer" and variant in [2,8]:
		a.form(Vector3.ZERO,[[1.126,.238,.21],[1.14,.263,.224],[1.171,.221,.199],[1.202,.13,.137]],shirt,20)
	var hem_tone:=BOOTS if not skirt else (HONEY if id=="queen" else shade.darkened(.23))
	if role=="customer" and variant==3:
		a.form(Vector3.ZERO,[[.673,.303,.246],[.681,.331,.274],[.692,.331,.274],[.738,.31,.26],[.748,.299,.246]],hem_tone,28)
	else:
		a.form(Vector3.ZERO,[[.68,.321,.269],[.686,.325,.276],[.742,.316,.267],[.75,.308,.258]],hem_tone,24)
	suit_trim(a,id,shade)
	if role=="customer" and variant in [1,3,5,6,11]:
		var neck:Color=[TOMATO,Color("#9a3751"),Color("#546998"),Color("#526637"),Color("#903145")][[1,3,5,6,11].find(variant)]
		a.form(Vector3.ZERO,[[1.128,.212,.176],[1.163,.226,.194],[1.192,.183,.163],[1.204,.131,.126]],neck,18)
		if variant==3:
			a.form(Vector3.ZERO,[[1.068,.219,.209],[1.118,.301,.238],[1.178,.248,.197],[1.203,.159,.139]],neck,24)
			a.puff(Vector3(-.052,1.015,.247),Vector3(.104,.234,.05),neck,-.289)
			a.puff(Vector3(.061,1.038,.246),Vector3(.104,.214,.053),neck,.322)
			for j in 6:
				var ang:=TAU*j/6.
				a.shape("petal",Vector3(.041*cos(ang),1.106+.041*sin(ang),.253),Vector3(.056,.067,.041),Color("#fda8a8"))
			a.puff(Vector3(0,1.106,.266),Vector3(.067,.064,.043),GOLD)
		else:a.bow(Vector3(.036,1.14,.186),.44,neck)
	if not skirt:
		a.shape("box",Vector3(0,.706,.276),Vector3(.112,.069,.032),GOLD)
		a.shape("box",Vector3(0,.706,.298),Vector3(.078,.039,.014),BOOTS)
	for i in stars:
		stud(a,on_cloth(JACKET,-.53+i*.251,.902,.045),GOLD,.058)
	if supervisor:
		a.puff(Vector3(0,1.156,0),Vector3(.659,.179,.515),Color("#ed632e"))
		a.shape("petal",Vector3(-.075,1.111,-.263),Vector3(.2,.099,.063),GOLD)
		token(a,.551,1.048,HONEY)
	a.bind_to(sk,"chest")
