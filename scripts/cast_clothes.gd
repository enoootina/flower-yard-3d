extends RefCounted
## Body patterns on the civilian rig. Every trim follows the underlying
## garment's skeleton and shares its atlas and draw call.
const Couture=preload("res://scripts/couture28.gd")
const Atelier=preload("res://scripts/finery26.gd")
const Cut=preload("res://scripts/cast_cut.gd")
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
		var stretch:=.39 if p.y<.574 else .61
		a.shape("petal",p+Vector3(sin(t)*.67,cos(t)*stretch,0)*r,Vector3(.78,1.02,.52)*r,c,Vector3(0,0,-t))
	stud(a,p+Vector3.BACK*r*.20,GOLD,.67*r)

# A folded strip is cut along the front of the jacket. The hem turns
# under at either edge, and the centre ridge catches the light.
static func fold(a,path:Array,tint:Color,rise:float)->void:
	var first:int=a.verts.size()
	const RIB:=[-.007,.0,.009,.014,.006,.013,.008,.0,-.007]
	for j in path.size():
		var row=path[j]
		for k in 9:
			var angle:=lerpf(row[1],row[2],k/8.)
			var tip:=on_cloth(JACKET,angle,row[0],rise+row[3]+RIB[k])
			var slope:float=(RIB[maxi(k-1,0)]-RIB[mini(k+1,8)])*35.
			var n:=Vector3(sin(angle)+slope,.134,cos(angle)-slope*sin(angle))
			var shade:Color=tint.lightened(.125 if k in [2,3,5] else .0)
			if k in [0,4,8] or j==0:shade=shade.darkened(.259)
			a.verts.append(tip)
			a.normals.append(n.normalized())
			a.colors.append(shade)
			if j and k:
				var i:=first+j*9+k
				a.indices.append_array(PackedInt32Array([i-10,i-1,i-9,i-9,i-1,i]))

static func buttons(a,u:float,color:Color,n:int,step:float,top:=1.066)->void:
	for i in n:
		var p:=on_cloth(JACKET,u,top-step*i,.029)
		p.z-=.022
		a.shape("petal",p,Vector3(.044,.045,.053),color)

static func coat(a,shirt:Color,side:Color,opening:float,lapel:=true,high:=false)->void:
	var panel:=[[.744,-opening,opening],[.875,-opening,opening],[.98,-opening,opening],[1.055,-opening,opening],[1.128,-.39,.39],[1.171,-.5,.5]]
	if high:
		# Carry the shirt around the steep fold between chest and neck.
		panel.append_array([[1.179,-.516,.516],[1.203,-.56,.56],[1.218,-.688,.688]])
	band(a,JACKET,shirt,panel,.014 if high else .011,8)
	for s in [-1,1]:
		var points:Array=[]
		for row in [[.753,opening],[.88,opening],[.98,opening],[1.058,opening],[1.128,.39],[1.164,.5]]:
			var mid:float=row[1]*s
			points.append([row[0],mid-.034,mid+.034])
		if high:
			for row in [[1.179,.516],[1.203,.56],[1.218,.688]]:
				points.append([row[0],s*row[1]-.041,s*row[1]+.041])
		band(a,JACKET,side,points,.022,2)
		if lapel:
			points=[]
			for row in [[.936,opening,opening+.021],[1.03,opening,.539],[1.098,.39,.825],[1.119,.454,.643],[1.149,.55,.894],[1.183,.733,.905]]:
				points.append([row[0],row[1],row[2]] if s==1 else [row[0],-row[2],-row[1]])
			band(a,JACKET,side,points,.026,4,true)

# Swatches run across a curved panel in the garment's own coordinates.
# A row is height, the two seam angles, two X texels and a Y texel.
# Only the embroidered fabric lies within the cut, keeping hands, props
# and background out of the texture on the animated model.
static func embroidery(a,rows:Array,map:Array,inset:float,color:Color,n:int,weight:float)->void:
	var start:int=a.verts.size()
	for line in map.size():
		var p=map[line]
		for k in n+1:
			var u:=float(k)/n
			var angle:=lerpf(p[1],p[2],u)
			var pos:=on_cloth(rows,angle,p[0],inset+.003*sin(u*PI))
			var prev:=on_cloth(rows,angle,p[0]-.009,inset)
			var next:=on_cloth(rows,angle,p[0]+.009,inset)
			var tangent:=Vector3(cos(angle),0.,-sin(angle))
			a.verts.append(pos)
			a.normals.append(tangent.cross(next-prev).normalized())
			a.colors.append(color)
			var fade:=weight
			if p[5]>828 and p[5]<854 and line==map.size()-1:fade=.087
			if p[5]==827 and line==map.size()-1:fade=.045
			a.paint(a.verts.size()-1,Vector2(lerpf(p[3],p[4],u),p[5]),fade)
			if k and line:
				var j:=start+line*(n+1)+k
				a.indices.append_array(PackedInt32Array([j-n-2,j-1,j-n-1,j-n-1,j-1,j]))

static func smock(a,rows:Array,c:Color,hem:float,w:float,id:String)->void:
	var striped:=id=="seller"
	var hemline:=hem+.068
	var grid:=[[hemline,-w*.82,w*.82],[hemline+.027,-w*.94,w*.94],[.328,-w,w],[.441,-w,w],[.542,-w,w],[.615,-w,w],[.696,-w,w]]
	var first:int=a.verts.size()
	band(a,rows,APRON,grid,.022,20,true)
	if not striped:
		for i in range(first,a.verts.size()):
			var p:Vector3=a.verts[i]
			p.z+=.038*smoothstep(.542,.668,p.y)
			a.verts[i]=p
	if striped:
		for i in 9:
			var path:=[]
			for row in grid:
				var left:=lerpf(row[1],row[2],(i+.154)/9.)
				var right:=lerpf(row[1],row[2],(i+.853)/9.)
				path.append([row[0]+.005,left,right])
			band(a,rows,c,path,.031,3)
		band(a,rows,APRON,[[hemline,-w*.82,w*.82],[hemline+.017,-w*.92,w*.92]],.042,18)
	else:
		var lace:=[]
		for level in [hemline-.025,hemline+.057]:
			var v:=902. if level<hemline else 857.
			lace.append([level,-.905,.905,553,692,v])
		embroidery(a,rows,lace,.036,APRON,20,.96)
		for j in 17:
			var angle:float=(j-8.)*.111
			a.shape("petal",on_cloth(rows,angle,hemline-.018,.033),Vector3(.071,.041,.046),APRON)
		for s in [-1,1]:
			for j in 10:
				var h:=hemline+.014+j*.046
				var angle:float=(w-.018)*s
				a.shape("petal",on_cloth(rows,angle,h,.025),Vector3(.051,.062,.054),APRON)
	for side in [-1,1]:
		var u:float=.542*w*side
		var col:=Color("#fff0d6")
		var sample:=[922,978,302,355] if striped else [547,605,805,856]
		var swatch:=[]
		for pair in [[.342,.153,1.],[.364,.216,.915],[.412,.231,.704],[.476,.229,.387],[.527,.226,.041],[.535,.212,.0]]:
			var y:=lerpf(sample[2],sample[3],pair[2])
			swatch.append([pair[0],u-pair[1],u+pair[1],sample[0],sample[1],y])
		var patch:int=a.verts.size()
		embroidery(a,rows,swatch,.049,col,6,.962)
		# Stitch the pocket back down along the side and bottom edges.
		for i in range(patch,a.verts.size()):
			var edge:=(i-patch)%7
			if edge==0 or edge==6 or i<patch+7:
				a.verts[i].x*=.96
				a.verts[i].z*=.957
		band(a,rows,CLARET,[[.519,u-.231,u+.231],[.542,u-.229,u+.229]],.058,6)

static func garden_pocket(a,rows:Array,id:String)->void:
	var u:=-.51 if id!="gatherer" else .45
	var bottom:=Color("#6e7c31") if id=="mill" else (Color("#916089") if id=="perfume" else Color("#76802f"))
	var origin:=.401 if id!="perfume" else .445
	if id=="perfume":
		u=-.71
		bottom=Color("#b775af")
		origin=.39
	var lift:=.023 if id=="perfume" else .0
	band(a,rows,bottom.darkened(.3),[[origin-.013,u-.17,u+.17],[origin+.013,u-.244,u+.244],[.591,u-.223,u+.223]],.023+lift,8)
	band(a,rows,bottom,[[origin,u-.16,u+.16],[origin+.021,u-.231,u+.231],[.47,u-.225,u+.225],[.561,u-.22,u+.22],[.597,u-.209,u+.209]],.033+lift,8,true)
	band(a,rows,bottom.lightened(.32),[[.577,u-.216,u+.216],[.597,u-.224,u+.224]],.043+lift,8)
	if id=="mill":
		for s in [-1,1]:
			var at:=on_cloth(rows,u+.113*s,.659,.041)
			a.shape("petal",on_cloth(rows,u+.064*s,.609,.026),Vector3(.024,.146,.029),GOLD,Vector3(.0,.0,-s*.227))
			for j in 11:
				var t:=TAU*j/11.
				a.shape("petal",at+Vector3(.038*sin(t),.046*cos(t),.019*sin(t)),Vector3(.025,.027,.026),Color("#ffd350"))
	elif id=="perfume":
		# Glass stoppers and gilded collars sit proud of the pocket seam.
		band(a,rows,Color("#f1bed7"),[[.543,u-.219,u+.219],[.553,u-.222,u+.222]],.065,8)
		band(a,rows,bottom.darkened(.22),[[.559,u-.212,u+.212],[.574,u-.212,u+.212]],.068,8)
		for s in [-1,1]:
			var tip:=on_cloth(rows,u+.118*s,.581,.046)
			var potion:=Color("#dc7fbd") if s==-1 else Color("#cd6c23")
			var h:=.066 if s==-1 else .081
			a.form(tip,[[.0,.022,.019],[.012,.037,.028],[h-.016,.036,.027],[h-.009,.031,.024],[h-.006,.019,.016]],potion,9)
			a.form(tip,[[h-.008,.018,.017],[h-.004,.027,.024],[h+.008,.026,.023],[h+.011,.019,.016]],GOLD,9)
			a.form(tip,[[h+.008,.013,.011],[h+.029,.034,.027],[h+.039,.026,.022],[h+.046,.002,.002]],Color("#ffbcf2") if s<0 else HONEY,7)
			a.shape("petal",tip+Vector3(-.017,h-.028,.021),Vector3(.013,.029,.012),IVORY)
			stud(a,tip+Vector3(-.013,h+.032,.022),IVORY,.017)
	else:
		flower(a,on_cloth(rows,u,.497,.053),Color("#ef7591"),.056)

# Split overskirt. Roll the gold edge back under the cloth and follow it
# with a narrow embroidered ribbon. Both layers share the dress weights.
static func flounce(a,rows:Array,side:int,shade:Color)->void:
	var start:int=a.verts.size()
	const N:=23
	var sections:=[[.0,-.031],[.0,.0],[.012,.021],[.033,.017],[.075,.013],[.126,.011],[.189,.012],[.269,.012],[.367,.011],[.54,.008],[.73,.005],[.903,.0],[1.,-.007]]
	for j in sections.size():
		var s:float=sections[j][0]
		for k in N+1:
			var u:=k/float(N)
			var angle:=lerpf(.206,PI,u)
			var spread:=smoothstep(.0,.49,u)
			var lip:=.686-.216*spread+.038*smoothstep(.601,1.,u)
			var h:=lerpf(lip,.715,s)
			var f:float=(.19+.81*spread)*(1.-s)*(1.-.29*smoothstep(.57,.84,u))
			var ease:float=.026+f*(.107+.213*sin(PI*s)+.021*cos(angle*8.))+sections[j][1]
			var p:=on_cloth(rows,side*angle,h,ease)
			p.y-=.036*spread*(1.-s)
			var normal:=Vector3(side*sin(angle),.65,cos(angle)).normalized()
			if j==0:normal=Vector3.DOWN
			elif j==1:normal=(normal-Vector3.UP*1.53).normalized()
			var col:=shade.lightened(.114+.056*sin(8.*angle))
			if j<2:col=HONEY.darkened(.245)
			elif j<4:col=Color("#efba54")
			elif j==4:col=Color("#825a22")
			a.verts.append(p)
			a.normals.append(normal)
			a.colors.append(col)
			var r:=clampf(smoothstep(.033,.15,s)*(1.-smoothstep(.269,.51,s)),.0,1.)
			var pixel:=Vector2(lerpf(659.,619.,(s-.04)/.375),lerpf(344.,442.,u))
			a.paint(a.verts.size()-1,pixel,.95*r)
			if k and j:
				var q:=start+j*(N+1)+k
				if side==1:a.indices.append_array(PackedInt32Array([q-N-2,q-1,q-N-1,q-N-1,q-1,q]))
				else:a.indices.append_array(PackedInt32Array([q-N-2,q-N-1,q-1,q-N-1,q,q-1]))

static func borders(a,rows:Array,id:String,hem:float,shade:Color)->void:
	if id=="mill":
		for side in [-1,1]:
			var path:=[]
			for t in [[.0,901],[.019,890],[.053,865],[.089,847],[.141,827]]:
				path.append([hem+t[0],-1.11 if side==-1 else .0,.0 if side==-1 else 1.11,136,208,t[1]])
			embroidery(a,rows,path,.012,shade,13,.951)
	elif id=="perfume":
		var path:=[]
		for t in [[.193,894,.085],[.204,892,.349],[.237,877,.612],[.283,858,.715],[.359,823,.726],[.411,802,.721],[.478,791,.706],[.559,773,.681],[.627,745,.672],[.688,737,.654]]:
			path.append([t[0],-t[2],t[2],1321,1391,t[1]])
		var applique:int=a.verts.size()
		embroidery(a,rows,path,.026,shade,15,.918)
		# Stitch the outer edge into the dress. Raised embroidery must
		# not look like a detached sheet when seen over the shoulder.
		for i in range(applique,a.verts.size()):
			var col:=(i-applique)%16
			if col in [0,15] or i<applique+16 or i>=a.verts.size()-16:
				a.verts[i].x*=.907
				a.verts[i].z*=.89
		var rim:int=a.verts.size()
		a.form(Vector3.ZERO,[[hem-.027,.429,.354],[hem-.023,.457,.372],[hem+.006,.458,.368],[hem+.009,.44,.331]],IVORY,32)
		lining(a,rim,32,hem+.01,shade)
	elif id=="queen":
		# Gold piping on the opening, with blossoms climbing the train.
		for side in [-1,1]:
			var path:=[]
			var line:=[]
			for row in [[.084,.675,1.339,454],[.123,.526,1.241,446],[.169,.445,1.158,430],[.217,.381,1.049,411],[.301,.319,.887,389],[.395,.259,.728,367],[.477,.199,.591,354],[.536,.151,.529,332],[.604,.099,.439,306],[.666,.032,.354,286]]:
				var lo:float=row[1]
				var hi:float=row[2]
				path.append([row[0],lo if side==1 else -hi,hi if side==1 else -lo,670 if side==1 else 606,606 if side==1 else 670,row[3]])
				line.append([row[0],side*lo-.027,side*lo+.027])
			embroidery(a,rows,path,.016,shade,10,.946)
			band(a,rows,GOLD,line,.024,2)
			flounce(a,rows,side,shade)
	elif id=="summer":
		for side in [-1,1]:
			var path:=[]
			for t in [[.012,923],[.029,915],[.051,899],[.072,886],[.114,870],[.159,850],[.205,839]]:
				path.append([hem+t[0],-1.431 if side==-1 else .0,.0 if side==-1 else 1.431,532,620,t[1]])
			var first:int=a.verts.size()
			embroidery(a,rows,path,.016,shade,16,.943)
			# Fade only the outside selvedge. The mirrored centre is
			# continuous and the stitched flowers retain their colour.
			for i in range(first,a.verts.size()):
				var k:=(i-first)%17
				var row:=floori((i-first)/17.)
				var end:=k if side==-1 else 16-k
				var blend:=smoothstep(.0,2.7,end)*(1.-smoothstep(4.5,6.,row))
				var p:Vector3=a.verts[i]
				a.dye[i].x*=blend
				a.verts[i]=Vector3(p.x*(.917+.083*blend),p.y,p.z*(.908+.092*blend))
	elif id=="girl":
		band(a,rows,Color("#ce9b69"),[[hem+.022,-1.62,1.62],[hem+.027,-1.62,1.62]],.021,19)
		for j in 5:
			var u:=(j-2.)*.43
			flower(a,on_cloth(rows,u,hem+.093+.016*(j%2),.019),IVORY if j%2 else PINK,.036)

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
			w=.203
			h=.158
			anchor=Vector3(-.311,.553,.209)
			tilt=-.422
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
			if id=="rain":
				anchor=Vector3(-.342,.717,.024)
				tilt=-.9
				w=.108
				h=.108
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

# Flat leather piping, ribbon, or shoe laces. Each turn has its own pair
# of edge vertices; the outside and inside catch light differently.
static func piping(a,points:Array,half_width:Vector3,color:Color,out:=Vector3.BACK)->void:
	var i:int=a.verts.size()
	for p in points:
		for side in [-1,1]:
			a.verts.append(p+half_width*side)
			a.normals.append((out+.23*side*half_width.normalized()).normalized())
			a.colors.append(color.lightened(.11) if side==1 else color.darkened(.102))
		if i+2<a.verts.size():
			var n:int=a.verts.size()
			a.indices.append_array(PackedInt32Array([n-4,n-3,n-2,n-2,n-3,n-1]))

# A rounded last with a low heel. The toe samples correspond to the rig's
# heel-strike and toe-off positions throughout a stride.
static func shoe(a,x:float,side:int,leather:Color,id:String)->int:
	var motif:=-1
	var first:int=a.verts.size()
	var trainer:=id in ["girl","biker"]
	var rain:=id=="rain"
	var formal:=id in ["queen","grandma","mill","summer","perfume","seller","jam"]
	var pump:=id in ["summer","mill","queen"]
	var tall:=id in ["gatherer","driver","rain","kettle","botanist","girl","mill"]
	var toe:=Vector3(x,.0,.055)
	var welt:=APRON if trainer or rain else leather.lerp(Color("#de9353"),.46)
	var sole:=leather.darkened(.61)
	a.form(toe,[[0.,.0,.0],[.0,.11,.177],[.007,.128,.202],[.023,.132,.204],[.031,.127,.201]],sole,14)
	a.form(toe,[[.024,.129,.202],[.029,.133,.206],[.039,.13,.205],[.044,.125,.199]],welt,14)
	var upper:int=a.verts.size()
	a.form(toe,[[.04,.119,.194],[.051,.125,.196],[.072,.123,.193],[.091,.113,.182],[.108,.101,.166],[.12,.088,.145],[.132,.077,.122],[.151,.074,.102],[.162,.067,.088]],leather,14)
	for i in range(upper,a.verts.size()):
		var p:Vector3=a.verts[i]
		var wax:=smoothstep(.049,.095,p.y)*smoothstep(.087,.243,p.z)
		var upper_dye:=APRON if trainer and p.z>.203 else leather
		p.z-=.051*smoothstep(.087,.156,p.y)
		if pump:p.y-=.036*smoothstep(.083,.152,p.y)
		a.verts[i]=p
		a.colors[i]=upper_dye.lerp(Color("#ffbe76"),.24*wax).darkened(.14*(1.-smoothstep(.04,.087,p.y)))
	var height:=.18 if id=="perfume" else (.244 if tall else .184)
	var shaft:=Vector3(x,0,-.006 if id=="perfume" else -.021)
	if pump:
		a.form(shaft,[[.056,.099,.111],[.078,.097,.109],[.093,.091,.106],[.111,.087,.085]],leather,12)
		a.form(shaft,[[.112,.084,.093],[.125,.081,.094],[.129,.076,.094]],welt,12)
		stud(a,Vector3(x+.071*side,.123,.042),GOLD,.025)
	elif rain:
		a.form(shaft,[[.055,.097,.109],[.084,.109,.115],[.129,.101,.11],[.211,.117,.125],[.249,.134,.134]],leather,14)
		a.form(shaft,[[.238,.131,.135],[.241,.137,.14],[.254,.136,.14],[.256,.117,.127]],welt,14)
		motif=a.verts.size()
		flower(a,Vector3(x,.177,.111),IVORY,.036)
	else:
		var top:=.154 if trainer else height
		a.form(shaft,[[.059,.098,.104],[.091,.108,.122],[.122,.096,.113],[.145,.101,.108],[top-.014,.113,.121],[top,.102,.11]],leather,14)
		a.form(shaft,[[top-.027,.109,.117],[top-.02,.117,.126],[top-.008,.118,.123],[top,.109,.117]],leather.lightened(.126),12)
		if trainer:
			a.form(shaft,[[.112,.081,.101],[.139,.083,.101],[.203,.082,.086],[.229,.088,.095]],APRON,10)
			a.form(shaft,[[.172,.092,.099],[.181,.097,.102]],leather,10)
		var lace:=IVORY if trainer else (Color("#de9e55") if not formal else Color("#bc8b53"))
		var count:=5 if tall and not trainer else 3
		var eyelets:=[[.087,.241,.039],[.111,.216,.047],[.127,.18,.042],[.145,.112,.04],[.177,.102,.037],[.203,.111,.038]]
		for j in count:
			for s in [-1,1]:
				var lo=eyelets[j]
				var hi=eyelets[j+1]
				var l:=Vector3(x-s*lo[2],lo[0],lo[1]-.016)
				var h:=Vector3(x+s*hi[2],hi[0],hi[1]-.01)
				var mid:=l.lerp(h,.54)+Vector3(.0,.004,.015)
				piping(a,[l,mid,h],Vector3(0,.0055,-.004),lace,Vector3(.0,.7,.7))
				piping(a,[h,mid,l],Vector3(0,.0055,-.004),lace,Vector3(.0,.7,.7))
	# Match the toe spring to the reach of each boot at push-off.
	# In the walking clip the broad work boots roll over further.
	var turn:=.0095
	match id:
		"post":turn=.0175 if side>0 else .0104
		"driver":turn=.0141
		"gatherer","gardener","botanist","sailor","biker","collector":turn=.0114
		"porter":turn=.0023
		"queen","perfume":turn=.0059
		"rain","girl","grandma","summer","chef":turn=.0075
	var pivot:=Vector3(x,0,-.012)
	var toe_out:=Basis(Vector3.UP,side*(.157 if formal else .184))
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]-pivot
		if formal:p.x*=.899
		if id in ["driver","kettle","botanist","gatherer"]:
			# Narrow only the part of the boot under the trouser cuff.
			var tuck:=smoothstep(.143,.214,p.y)
			p.z*=1.-.196*tuck
			p.x*=1.-.135*tuck
			if id=="driver":p.y-=.03*tuck
		if id in ["summer","perfume","mill","queen"]:
			# Cut an arch between the fore sole and the stacked heel.
			var arch:=smoothstep(-.108,.008,p.z)*(1.-smoothstep(.013,.157,p.z))
			p.y+=(.019 if id=="perfume" else .011)*arch*(1.-smoothstep(.041,.122,p.y))
			p.x*=1.-arch*.077
		# Non-boot trousers and the stockings cover the ankle. Tuck
		# the top of the leather tongue into the cuff in those cases.
		if id in ["post","collector","sailor","chef","biker","porter","gardener"]:
			p.y-=.031*smoothstep(.096,.183,p.y)
		p.y+=.018*smoothstep(.159,.272,p.z)
		# Compensate for the two tilted ankle rests without raising
		# the leg or changing the fit at the shaft.
		if id in ["post","perfume"]:
			var heel:=1. if id=="perfume" else lerpf(.23,1.,smoothstep(-.156,-.023,p.z))
			p.y+=.0094*heel*(1.-smoothstep(.032,.114,p.y))
		var roll:=smoothstep(.176,.277,p.z)
		p.z-=turn*roll
		p.y+=.0027*roll+.0012*(1.-smoothstep(-.138,-.098,p.z))
		# Keep a thin contact allowance on the outsole only.
		if id not in ["post","queen","perfume"]:
			p.y+=.0018*(1.-smoothstep(.028,.078,p.y))
		if id=="biker" and i<upper:
			a.colors[i]=Color("#f4e3c3") if p.y>.016 else Color("#44352c")
		if id=="biker" and i>=upper and p.y<.125 and p.z<.181:
			a.colors[i]=Color("#473f37").lightened(.068*maxf(0.,p.z)*5.)
		a.verts[i]=pivot+toe_out*p
		a.normals[i]=toe_out*a.normals[i]
	return motif

# A wider shoulder, rolled linen or a gathered sleeve. The setup runs from
# the armhole to the elbow, and the last two rows overlap the lower arm.
static func short_sleeve(a,side:int,id:String,shirt:Color)->void:
	var gathered:=id in ["jam","queen","summer","seller","gatherer","mill"]
	var workman:=id in ["porter","chef"]
	var crease:=shirt.darkened(.078)
	var edge:=Color("#eac89e") if id=="driver" else shirt.lightened(.228)
	if gathered:
		Atelier.sleeve(a,side,[[.106,.037,.038],[.146,.092,.092],[.185,.126,.127],[.245,.143,.151],[.293,.149,.158],[.343,.149,.163],[.38,.142,.156],[.416,.119,.128],[.426,.079,.086]],shirt)
		Atelier.sleeve(a,side,[[.396,.109,.106],[.406,.131,.133],[.425,.136,.137],[.458,.12,.126],[.476,.112,.119],[.477,.084,.086],[.471,.053,.054],[.46,.003,.003]],APRON if id=="queen" else edge)
		for i in range(a.verts.size()-42,a.verts.size()):
			a.colors[i]=edge.darkened(.08)
			a.normals[i]=(a.normals[i]*.32+Vector3(0.,-.17,.934)).normalized()
			a.paint(i,Vector2.ZERO,0.,.39)
		if id=="queen":Atelier.sleeve(a,side,[[.411,.14,.145],[.426,.141,.144]],HONEY)
	else:
		Atelier.sleeve(a,side,[[.099,.037,.038],[.129,.072,.077],[.16,.101,.102],[.199,.123,.131],[.233,.134,.146],[.275,.142,.153],[.333,.146,.152],[.394,.138,.14],[.425,.133,.132],[.451,.131,.134],[.48,.117,.118]],shirt)
		var cuff:int=a.verts.size()
		Atelier.sleeve(a,side,[[.377,.129,.139],[.381,.148,.154],[.392,.158,.162],[.406,.16,.164],[.454,.154,.159],[.465,.143,.151],[.467,.118,.127],[.466,.092,.096],[.46,.064,.066],[.449,.003,.003]],edge)
		for i in range(cuff,a.verts.size()):
			var p:Vector3=a.verts[i]
			var t:=atan2(p.y-1.107,p.z+.004)
			p.x+=.014*side*cos(2.*t-.45)
			if not workman:p.x+=.02*side
			a.verts[i]=p
			if i-cuff<28:a.colors[i]=crease
			elif id=="driver":
				var fold:=floori((i-cuff)/14.)
				a.colors[i]=edge.darkened(.148 if fold==2 or fold>6 else .027*fold)
			elif i>=a.verts.size()-56:
				a.colors[i]=edge.darkened(.075)
				a.normals[i]=(a.normals[i]*.342+Vector3(.0,-.177,.93)).normalized()
				a.paint(i,Vector2.ZERO,.0,.53)


static func side_band(a,color:Color,path:Array,side:int,depth:float,n:=4,trim:=false)->void:
	var curve:=[]
	for row in path:curve.append(row if side==1 else [row[0],-row[2],-row[1]])
	band(a,JACKET,color,curve,depth,n,trim)

# Suspenders touch the shirt at each row, arc over the shoulder and
# rejoin at the yoke. The inner fold carries the highlight of the piping.
static func braces(a,id:String,side:int,shade:Color)->void:
	var leather:=id in ["porter","sailor"]
	var col:=BROWN if leather else shade
	var width:=.042 if leather else .035
	var points:=[]
	var back:=[.735,.785,.848,.923,.99,1.048,1.11,1.156] if leather else [.745,.82,.955,1.076,1.156]
	for y in back:
		var inset:=.03 if leather else .039
		var flare:=.479 if leather else .831
		points.append(on_cloth(JACKET,(PI-lerpf(.369,flare,smoothstep(.745,1.156,y)))*side,y,inset))
	if leather:
		points.append(Vector3(.136*side,1.176,-.176))
		points.append(Vector3(.143*side,1.203,-.132))
		points.append(Vector3(.151*side,1.224,-.067))
	else:
		points.append(Vector3(.175*side,1.168,-.147))
		points.append(Vector3(.175*side,1.199,-.091))
	if id=="summer":
		points.append(Vector3(.167*side,1.216,.0))
		points.append(Vector3(.163*side,1.209,.09))
		points.append(Vector3(.164*side,1.184,.163))
	elif id in ["gatherer","seller","mill","jam"]:
		points.append(Vector3(.177*side,1.217,.0))
		points.append(Vector3(.184*side,1.201,.093))
		points.append(Vector3(.188*side,1.18,.144))
	elif leather:
		points.append(Vector3(.159*side,1.235,.0))
		points.append(Vector3(.164*side,1.233,.074))
		points.append(Vector3(.164*side,1.211,.141))
		points.append(Vector3(.164*side,1.178,.177))
	else:
		points.append(Vector3(.164*side,1.206,.0))
		points.append(Vector3(.179*side,1.191,.096))
	var levels:=[1.157,1.126,1.062,1.014,.995]
	if leather:levels.append_array([.956,.888,.821,.767,.729])
	for y in levels:
		var under:=smoothstep(.72,.767,y)
		var inset:=lerpf(.006,.041,under) if leather else .032
		var angle:=lerpf(.547,.823,smoothstep(.995,1.157,y))+.091*(1.-smoothstep(.751,.97,y))
		if leather:
			angle=lerpf(.556,.549,smoothstep(.995,1.157,y))
			if id=="sailor" and side==1:
				# Angle the brace away from the raised cuff.
				angle-=.04*smoothstep(.767,1.016,y)*(1.-smoothstep(1.122,1.176,y))
			if id=="porter":
				# Keep the leather outside the folded collar. The yoke
				# tapers faster than the shoulders above the buckle.
				var blend:=smoothstep(1.072,1.157,y)
				angle+=.059*blend
				inset+=.009*blend
		elif id=="summer":
			angle=lerpf(.396,.578,smoothstep(.988,1.157,y))
			inset=lerpf(.03,.057,smoothstep(.99,1.148,y))
		elif not leather and id!="queen":
			inset=lerpf(.034,.047,smoothstep(1.,1.156,y))
			angle=asin(.178/on_cloth(JACKET,PI*.5,y,inset).x)
		points.append(on_cloth(JACKET,angle*side,y,inset))
	var first:int=a.verts.size()
	for i in points.size():
		var p:Vector3=points[i]
		var along:Vector3=points[mini(points.size()-1,i+1)]-points[maxi(i-1,0)]
		var out:=Vector3(.34*side,along.z/maxf(.05,along.length()),-along.y/maxf(.05,along.length())).normalized()
		var right:=Vector3.RIGHT.slide(out).normalized()
		for j in 6:
			var u:float=[-1.,-.91,-.76,.76,.91,1.][j]
			var edge:=j in [0,5]
			a.verts.append(p+right*u*width+out*(-.021 if edge else .002))
			a.normals.append((out+right*u*(1.64 if edge else .1)).normalized())
			a.colors.append(col.darkened(.44) if edge else col.lightened(.32 if j in [1,4] else .0))
			if i and j:
				var k:=first+i*6+j
				a.indices.append_array(PackedInt32Array([k,k-1,k-7,k,k-7,k-6]))
	var end:Vector3=points[-3] if leather else points[-1]
	stud(a,end+Vector3.BACK*.019,GOLD,.062)
	if leather:
		var shift:=.04 if id=="sailor" and side==1 else 0.
		var low:=1.011+.31*shift
		for j in 2:
			var h:=low+.067*j
			side_band(a,HONEY if j==0 else GOLD,[[h,.39-shift,.759-shift],[h+.014,.409-shift,.774-shift]],side,.058,4)
		for j in [0,1]:
			var u:float=.385+.32*j-shift
			side_band(a,GOLD,[[low,u,u+.049],[low+.086,u+.031,u+.081]],side,.053,2)

# Treat the shoulder yoke, placket and folded collar as nested shells,
# matching the upper chest profile even on broad, rounded body types.
static func neckline(a,id:String,shirt:Color)->void:
	var porter:=id=="porter"
	var main:=shirt.lightened(.092) if porter else shirt
	var start:int=a.verts.size()
	var top:=[[1.043,.294,.226],[1.062,.307,.236],[1.078,.308,.237],[1.128,.287,.227],[1.175,.225,.188],[1.202,.16,.147],[1.215,.125,.119]]
	a.form(Vector3.ZERO,top,main,24)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		var yoke:=.015*(1.-smoothstep(1.09,1.19,p.y))
		p.y+=yoke*smoothstep(.091,.292,absf(p.x))
		a.verts[i]=p
		if i<start+48:a.colors[i]=main.darkened(.107)
	if id in ["gatherer","mill"]:
		var roll:=main.lightened(.157)
		var neck:=Color("#e3bf90")
		a.form(Vector3.ZERO,[[1.163,.165,.161],[1.172,.191,.174],[1.196,.181,.166],[1.218,.142,.135],[1.219,.11,.119]],roll,18)
		for s in [-1,1]:
			var edge:=[]
			for row in [[1.104,.267,.324],[1.116,.202,.361],[1.141,.134,.477],[1.171,.064,.628],[1.195,.044,.674],[1.205,.122,.701]]:
				edge.append(row if s==1 else [row[0],-row[2],-row[1]])
			band(a,top,neck,edge,.008,5)
			band(a,top,roll,edge,.015,5)
		stud(a,on_cloth(top,.0,1.112,.011),HONEY,.029)
	elif porter:
		# Ribbing bends back to meet the neck above the undershirt.
		a.form(Vector3.ZERO,[[1.191,.125,.133],[1.211,.136,.157],[1.22,.136,.156],[1.23,.114,.117],[1.232,.101,.101]],Color("#edc197"),24)
	else:
		a.form(Vector3.ZERO,[[1.18,.19,.166],[1.192,.191,.162],[1.206,.155,.152],[1.217,.119,.122]],main.darkened(.077),18)

static func tunic_pockets(a,shade:Color)->void:
	for s in [-1,1]:
		side_band(a,shade.darkened(.32),[[.831,.524,.776],[.853,.414,.901],[.966,.411,.89]],s,.022,5)
		side_band(a,shade.lightened(.04),[[.842,.533,.761],[.859,.438,.883],[.945,.431,.876]],s,.029,5)
		side_band(a,shade.lightened(.169),[[.908,.595,.722],[.932,.421,.914],[.961,.411,.902]],s,.039,6,true)
		stud(a,on_cloth(JACKET,.657*s,.933,.05),GOLD,.028)

static func lug(a,side:int,id:String,x:float,dye:Color)->void:
	var first:int=a.verts.size()
	var col:=dye.lightened(.086)
	var origin:=Vector3(x+side*.135,.419,.049)
	a.form(Vector3.ZERO,[[-.079,.03,.008],[-.074,.095,.026],[-.056,.105,.034],[.053,.111,.032],[.074,.103,.015]],col,12)
	a.form(Vector3(0.,0.,.019),[[.001,.031,.013],[.013,.11,.016],[.054,.116,.025],[.069,.107,.017]],col.lightened(.09),10)
	stud(a,Vector3(.0,.027,.043),GOLD if id=="porter" else Color("#926f44"),.034)
	var rot:=Basis(Vector3.UP,1.121*side)
	for i in range(first,a.verts.size()):
		a.verts[i]=origin+rot*a.verts[i]
		a.normals[i]=rot*a.normals[i]

static func sweater(a,shade:Color)->void:
	for h in [.803,.926,1.05,1.166]:
		var sections:=[]
		for level in [h,h+.029,h+.062]:
			var w:=on_cloth(JACKET,1.5708,level,.014).x
			var d:=on_cloth(JACKET,.0,level,.014).z
			sections.append([level,w,d])
		a.form(Vector3.ZERO,sections,APRON,24)
	a.form(Vector3.ZERO,[[1.158,.236,.195],[1.172,.237,.194],[1.203,.186,.181],[1.221,.154,.139]],APRON,20)
	# Hemp coil with a striped shadow on its outer bend.
	for j in 3:
		var first:int=a.verts.size()
		for i in 13:
			var t:=i/12.
			var u:=PI*t
			var center:=Vector3(-.238-.031*j+.055*minf(0.,cos(u)),.818+.399*sin(u),(.197+.092*sin(u))*cos(u))
			var up:=Vector3(0.,sin(u),cos(u))
			for k in 6:
				var v:=TAU*k/6.
				var n:=Vector3.RIGHT*cos(v)+up*sin(v)
				a.verts.append(center+n*.028)
				a.normals.append(n)
				a.colors.append(Color("#deb36d").darkened(.257 if (k+i)%3==0 else .0))
			if i:Atelier.join(a,first+(i-1)*6,6)

static func personal(a,id:String,shade:Color)->void:
	match id:
		"biker":
			for s in [-1,1]:
				side_band(a,shade.darkened(.21),[[.751,.43,.532],[.844,.815,.941],[.871,.932,.966]],s,.013,3,true)
				side_band(a,shade.lightened(.22),[[.752,.43,.471],[.849,.89,.921]],s,.018,2)
				side_band(a,APRON,[[.955,.429,.452],[1.086,.389,.423],[1.152,.427,.464]],s,.021,2)
				stud(a,on_cloth(JACKET,.443*s,.955,.027),APRON,.024)
			band(a,JACKET,APRON,[[1.024,-.895,-.529],[1.044,-.894,-.529]],.026,4)
		"collector","gardener":
			# Longer jacket skirts fall outside the belt, with an angled
			# notch at the front. The opening still reveals the waistcoat.
			var jacket:=shade.darkened(.083 if id=="collector" else .018)
			var hem:=.506 if id=="collector" else .559
			var start:int=a.verts.size()
			var rows:=[[hem,.723,.049],[hem+.024,.568,.064],[.625,.466,.056],[.701,.419,.049],[.762,.408,.041],[.813,.393,.026],[.905,.375,.012],[.937,.352,-.01]]
			for i in rows.size():
				var row=rows[i]
				for k in 33:
					var f:=k/32.
					var angle:=lerpf(row[1],TAU-row[1],f)
					var seam:=k==0 or k==32
					var p:=on_cloth(JACKET,angle,row[0],row[2]-(.026 if seam else 0.))
					p.y-=.036*sin(f*PI)*(1.-smoothstep(.59,.757,p.y))
					var n:=Vector3(sin(angle),-.103,cos(angle)).normalized()
					var col:=jacket.lightened(.202) if seam else jacket.darkened(.038+.047*sin(angle*9.))
					a.verts.append(p)
					a.normals.append(n)
					a.colors.append(col)
					if i and k:
						var j:=start+i*33+k
						a.indices.append_array(PackedInt32Array([j-34,j-1,j-33,j-33,j-1,j]))
			for s in [-1,1]:
				side_band(a,jacket.lightened(.13),[[.647,.772,1.421],[.668,.742,1.386]],s,.064,7)
			if id=="collector":
				buttons(a,.0,HONEY,3,.091,1.018)
			else:
				var patch:=[[.957,-.986,-.521,1128,1159,163],[1.02,-.986,-.521,1128,1159,137],[1.078,-.986,-.521,1128,1159,119]]
				embroidery(a,JACKET,patch,.025,shade,5,.218)
		"girl":
			for s in [-1,1]:
				for h in [.789,.861,.934,1.011,1.092]:
					side_band(a,shade.lightened(.111),[[h,.364,1.25],[h+.008,.356,1.218]],s,.009,7)
			a.form(Vector3.ZERO,[[.687,.334,.279],[.706,.338,.281],[.732,.323,.269]],shade,24)
		"kettle":
			for s in [-1,1]:
				side_band(a,HONEY,[[.977,.452,.519],[1.11,.577,.688],[1.179,.752,.949]],s,.026,3,true)
		"driver":
			for j in 4:
				var angle:=j*TAU/4.
				stud(a,on_cloth(JACKET,-.641+cos(angle)*.079,1.034+sin(angle)*.022,.076),IVORY,.024)
		"post":
			# A raised gold post horn on the outer flap.
			var center:=Vector3(-.357,.574,.304)
			for k in 15:
				var t:=TAU*k/15.
				stud(a,center+Vector3(.049*cos(t),.049*sin(t),.022*cos(t)),GOLD,.021)
			piping(a,[center+Vector3(-.106,.02,-.042),center+Vector3(.001,-.045,.009),center+Vector3(.106,.038,.045)],Vector3.UP*.009,GOLD)

static func suit_trim(a,id:String,shade:Color)->void:
	match id:
		"gatherer","seller","mill","jam","porter","sailor":
			for s in [-1,1]:braces(a,id,s,shade)
			if id=="sailor":sweater(a,shade)
			elif id=="porter":
				band(a,JACKET,Color("#f1c99b"),[[1.024,-.016,.016],[1.066,-.114,.114],[1.122,-.259,.259],[1.177,-.371,.371],[1.198,-.426,.426],[1.218,-.491,.491]],.041,7)
				for s in [-1,1]:
					side_band(a,shade.darkened(.276),[[1.023,.024,.054],[1.081,.132,.343],[1.115,.187,.409],[1.163,.298,.469],[1.19,.338,.557]],s,.034,5)
					side_band(a,shade.lightened(.193),[[1.067,.342,.368],[1.104,.263,.401],[1.136,.235,.429],[1.168,.288,.469],[1.192,.353,.553],[1.211,.401,.552]],s,.044,5,true)
				buttons(a,.0,Color("#d0b386"),3,.084,.962)
			elif id=="seller":
				band(a,JACKET,shade.lightened(.18),[[1.038,-.625,.625],[1.055,-.634,.634]],.019,12)
				for i in range(-2,3):
					var u:=.27*i
					band(a,JACKET,APRON,[[.748,u-.034,u+.034],[.878,u-.034,u+.034],[.974,u-.034,u+.034],[1.052,u-.034,u+.034]],.013,2)
			else:
				band(a,JACKET,shade.lightened(.15),[[1.02,-.712,.712],[1.045,-.728,.728]],.013,8)
		"driver","post":
			coat(a,APRON,shade.lightened(.09),.174,true,id=="post")
			buttons(a,0.,BOOTS,3,.091,1.004)
			token(a,-.641,1.034,HONEY)
			tunic_pockets(a,shade)
			for s in [-1,1]:
				side_band(a,shade.lightened(.077),[[1.109,.783,1.345],[1.125,.644,1.178],[1.147,.73,1.127]],s,.029,4,true)
				stud(a,on_cloth(JACKET,.738*s,1.129,.048),HONEY,.034)
			if id=="post":
				band(a,JACKET,BROWN,[[.657,-1.114,-.845],[.743,-.893,-.66],[.816,-.651,-.411],[.983,-.106,.116],[1.101,.271,.462],[1.174,.61,.849]],.042,3,true)
				satchel(a,id)
				for s in [-1,1]:
					side_band(a,APRON,[[1.083,.223,.241],[1.113,.139,.295],[1.165,.046,.423],[1.179,.072,.426],[1.212,.091,.47]],s,.025,5,true)
					side_band(a,Color("#d6b398"),[[1.083,.223,.241],[1.113,.139,.181],[1.165,.046,.081],[1.179,.072,.109],[1.212,.091,.116]],s,.029,2)
				fold(a,[[.944,-.074,-.068,.0],[.985,-.134,.096,.0],[1.049,-.099,.089,.0],[1.106,-.074,.073,.001],[1.141,-.051,.051,.002]],Color("#ad3038"),.018)
				fold(a,[[1.106,-.062,.062,.0],[1.118,-.077,.077,.003],[1.154,-.119,.119,.01],[1.163,-.088,.088,.007],[1.166,-.066,.066,.0]],Color("#e1493c"),.034)
			else:
				satchel(a,id)
				a.form(Vector3.ZERO,[[1.133,.176,.152],[1.171,.214,.185],[1.213,.146,.138]],TOMATO,18)
				fold(a,[[1.098,-.084,.111,.008],[1.128,-.312,.403,.023],[1.167,-.817,.825,.02],[1.194,-.908,.916,.008]],Color("#b9322d"),.032)
				fold(a,[[.955,.156,.174,.0],[.995,.058,.208,.0],[1.064,.026,.162,.014],[1.142,-.006,.095,.044]],TOMATO,.043)
				fold(a,[[.984,-.278,-.258,.0],[1.017,-.25,-.138,.0],[1.082,-.201,.008,.015],[1.137,-.047,.031,.042]],Color("#c62722"),.044)
				a.puff(Vector3(.012,1.131,.264),Vector3(.087,.072,.077),TOMATO,.371)
		"kettle","perfume","chef":
			a.form(Vector3.ZERO,[[1.145,.162,.141],[1.169,.213,.184],[1.216,.164,.149]],TOMATO if id=="chef" else IVORY,18)
			if id=="chef":
				for s in [-1,1]:
					buttons(a,.313*s,Color("#ab5d28"),4,.087)
					for h in [.805,.892,.979,1.066]:stud(a,on_cloth(JACKET,.313*s,h,.028),GOLD,.032)
				band(a,JACKET,Color("#ddb690"),[[.764,-.421,-.393],[.94,-.46,-.432],[1.127,-.451,-.428]],.017,2)
			else:
				token(a,.0,1.092,Color("#702849") if id=="perfume" else HONEY)
				buttons(a,.0,GOLD,3,.084,.964)
				if id=="kettle":
					satchel(a,id)
					flower(a,on_cloth(JACKET,-.53,.842,.027),IVORY,.052)
		"queen","summer":
			if id=="queen":
				coat(a,shade,HONEY,.047,false)
			else:
				# The chambray bib ends at the daisies. The blouse is
				# continuous above this line, between the shoulder straps.
				band(a,JACKET,shade.lightened(.22),[[.744,-.046,.046],[.875,-.046,.046],[.98,-.046,.046],[1.052,-.046,.046]],.02,4)
				band(a,JACKET,shade,[[1.024,-.485,.485],[1.053,-.486,.486]],.018,14)
			for s in [-1,1]:
				braces(a,id,s,shade)
				if id=="queen":
					flower(a,on_cloth(JACKET,.652*s,1.122,.046),IVORY,.078)
					flower(a,on_cloth(JACKET,.983*s,1.146,.049),APRON,.051)
					flower(a,on_cloth(JACKET,.91*s,1.056,.043),GOLD,.049)
					side_band(a,HONEY,[[.745,.182,.208],[.895,.276,.317],[1.051,.367,.398],[1.119,.574,.617]],s,.019,3)
				else:
					side_band(a,GOLD,[[1.042,.0,.459],[1.055,.0,.459]],s,.027,8)
					for j in 3:flower(a,on_cloth(JACKET,(.079+j*.144)*s,1.023+j*.008,.041),APRON,.026)
			if id=="queen":token(a,.0,1.132,FERN)
			else:a.bow(Vector3(.0,.719,.267),.57,shade.lightened(.21))
		"gardener","botanist","rain","biker","girl","collector":
			var trim:=shade.lightened(.12)
			coat(a,CLARET if id=="collector" else APRON,trim,.285 if id!="girl" else .23,id not in ["biker","girl"],id in ["biker","gardener"])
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

# One unbroken knee. Each ring blends from calf to thigh at the actual
# bend, so a moving shin cannot cut up through a separately skinned leg.
static func trouser(a,sk:Skeleton3D,suffix:String,side:int,id:String,pants:Color,sitter:String,variant:int)->void:
	var leg:int=a.verts.size()
	var x:float=.161*side
	var cuffed:=id not in ["girl","chef","sailor","post","collector"]
	var boot:=id in ["gatherer","driver","rain","kettle","botanist","girl","mill"]
	var rows:=[[.102,.089,.092],[.133,.128,.145],[.148,.137,.154],[.167,.143,.156],[.182,.135,.143],[.194,.126,.138],[.218,.133,.141],[.228,.134,.15],[.248,.142,.154],[.264,.138,.144],[.281,.134,.141],[.298,.143,.154],[.315,.138,.143],[.354,.141,.151],[.389,.149,.158],[.454,.157,.171],[.537,.162,.179],[.638,.143,.141]]
	if id=="girl" or boot:rows=rows.slice(2)
	if id in ["mill","gatherer"]:rows.resize(rows.size()-1)
	var sections:=12
	a.form(Vector3(x,0,0),rows,pants,sections)
	Couture.calf(a,leg,x,sitter,variant)
	for k in range(leg,a.verts.size()):
		var p:Vector3=a.verts[k]
		var u:float=atan2(p.x-x,p.z)
		var weight:=smoothstep(.386,.526,p.y)
		var curved:=Vector3(p.x*.62,.0,p.z).normalized()
		a.normals[k]=a.normals[k].lerp(curved,weight).normalized()
		var value:=.036*cos(u*6.+.8*sin(27.*p.y))
		var fold:=cos(p.y*59.+1.78*sin(u*1.877))*(1.-smoothstep(.24,.449,p.y))
		var tuned:=pants.lightened(value-.075+.076*fold)
		if id=="chef":
			tuned=pants.lightened(.31 if (k-leg)%2 else .0)
			a.dye[k].x=.0
		a.colors[k]=tuned.lerp(pants,weight)
		a.dye[k].x*=(1.-weight)*(.087 if id in ["rain","biker","girl"] else .421)
		if id not in ["girl","rain","chef"]:
			p.z+=.011*fold
			if cuffed:
				p.y=maxf(.161,p.y) if boot else p.y
				var tuck:=.897+.103*smoothstep(.19,.233,p.y)
				p.x=x+(p.x-x)*tuck
				p.z*=tuck
			p.y+=.013*sin(2.4*u+.813*side)*(1.-weight)
			a.verts[k]=p
	if cuffed:
		var cuff:=Color("#cba476")
		if id=="rain":cuff=Color("#b2bac2")
		if id=="mill":cuff=Color("#805c46")
		if id=="botanist":cuff=pants.lightened(.16)
		if id=="biker":cuff=pants.darkened(.14)
		var begin:int=a.verts.size()
		a.form(Vector3(x,0,0),[[.139,.079,.087],[.145,.147,.162],[.155,.157,.171],[.191,.155,.167],[.205,.151,.164],[.209,.097,.104]],cuff,12)
		for j in range(begin,a.verts.size()):
			var p:Vector3=a.verts[j]
			p.y+=.011*sin(2.1*atan2(p.x-x,p.z)+.195*side)
			a.verts[j]=p
			if j-begin<24:a.colors[j]=cuff.darkened(.19)
	Cut.shape_leg(a,id,leg,a.verts.size(),side)
	a.bind_to(sk,"lowerleg"+suffix)
	var thigh:=sk.find_bone("upperleg"+suffix)
	var hips:=sk.find_bone("hips")
	for i in range(leg,a.verts.size()):
		var w:=smoothstep(.212,.357,a.verts[i].y)
		var p:Vector3=a.verts[i]
		var inside:=smoothstep(.509,.623,p.y)
		p.x*=1.-.312*inside
		p.z*=1.-.212*inside
		a.verts[i]=p
		a.bone_ids[i*4+1]=thigh
		a.weights[i*4]=1.-w
		# Join the upper ring to the seat as the leg swings back.
		var seam:=smoothstep(.475,.627,p.y)
		a.weights[i*4+1]=w-seam
		a.weights[i*4+2]=seam
		a.bone_ids[i*4+2]=hips

const GUEST_IDS:=["post","chef","queen","grandma","gardener","rain","botanist","girl","summer","sailor","biker","collector"]

# Close an open garment from the inside. The inner point is weighted
# with the fabric so the lining follows the rim even during a high step.
static func lining(a,rim:int,count:int,y:float,color:Color)->void:
	var center:int=a.verts.size()
	a.verts.append(Vector3(0.,y,0.))
	a.normals.append(Vector3.DOWN)
	a.colors.append(color.darkened(.44))
	for j in count:
		a.indices.append_array(PackedInt32Array([center,rim+(j+1)%count,rim+j]))

static func build(a,sk:Skeleton3D,role:String,variant:int,shade:Color,stars:int,supervisor:bool)->void:
	var sitter:="driver" if role=="porter" and supervisor else role
	var id:String=GUEST_IDS[variant] if role=="customer" else sitter
	var boot:=BOOTS
	shade=Color({"gatherer":"#76802d","mill":"#566320","seller":"#a53648","jam":"#9d2a4d","driver":"#34405a","porter":"#425474","perfume":"#976196","kettle":"#d88b22","post":"#354b77","biker":"#57846b","gardener":"#dc8e31","queen":"#204535","girl":"#bf3836","summer":"#536d9d","sailor":"#304069","collector":"#845037"}.get(id,shade))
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
		var shin:int=a.verts.size()
		if id in ["grandma","queen","summer","seller","jam","perfume"]:
			# The skirt hides the upper leg. A fitted stocking meets the boot
			# below the moving hem without sticking out through the pleats.
			if id=="perfume":
				# The tall boot continues up the shin as the ankle flexes.
				a.form(Vector3(x,0,0),[[.063,.055,.062],[.136,.089,.092],[.18,.096,.095],[.212,.088,.091],[.273,.086,.089],[.335,.079,.081]],boot,14)
				a.form(Vector3(x,0,0),[[.245,.085,.089],[.249,.093,.092],[.264,.092,.093],[.268,.084,.085]],boot.lightened(.139),14)
			else:
				a.form(Vector3(x,0,0),[[.073,.048,.051],[.134,.058,.062],[.196,.069,.073],[.264,.081,.083],[.334,.062,.064]],Color("#dca579"),14)
		else:
			trouser(a,sk,suffix,side,id,pants,sitter,variant)
		if id in ["porter","biker","botanist"]:
			lug(a,side,id,x,pants)
			a.bind_to(sk,"upperleg"+suffix)
		if id=="mill":
			a.form(Vector3(x,0,0),[[.075,.066,.077],[.16,.077,.081],[.29,.089,.092]],tone,12)
		if id in ["grandma","queen","summer","seller","jam","mill"]:
			var skin_start:int=a.bone_ids.size()/4
			for i in range(skin_start,a.verts.size()):a.paint(i,Vector2.ZERO,.0,.61)
		a.bind_to(sk,"lowerleg"+suffix)
		var last:int=a.verts.size()
		var motif:=shoe(a,x,side,boot,id)
		a.bind_to(sk,"foot"+suffix)
		# The boot shaft and the leg must follow the same ankle.
		# Leave the sole and toe rigid for heel strike.
		var lower_bone:=sk.find_bone("lowerleg"+suffix)
		var foot_bone:=sk.find_bone("foot"+suffix)
		for j in range(shin,a.verts.size()):
			var p:Vector3=a.verts[j]
			if j<last and p.y>=.212:continue
			var w:=smoothstep(.076,.212,p.y)
			if j>=last:
				w*=1.-smoothstep(.144,.222,p.z)
				if motif>=0 and j>=motif:w=.741
			a.bone_ids[j*4]=lower_bone
			a.bone_ids[j*4+1]=foot_bone
			a.weights[j*4]=w
			a.weights[j*4+1]=1.-w
		var sleeve_start:int=a.verts.size()
		var long_sleeve:=role in ["kettle","perfume"] or (role=="customer" and variant in [0,3,5,7,9,10,11])
		if long_sleeve:
			Atelier.sleeve(a,side,[[.114,.042,.049],[.153,.093,.092],[.21,.113,.124],[.266,.129,.126],[.316,.133,.137],[.377,.119,.122],[.443,.108,.107],[.474,.084,.093]],shirt)
			if id=="sailor":
				Atelier.sleeve(a,side,[[.229,.119,.122],[.237,.14,.144],[.281,.145,.149],[.29,.121,.121]],APRON)
				Atelier.sleeve(a,side,[[.351,.115,.115],[.359,.139,.141],[.387,.13,.136],[.393,.114,.117]],APRON)
			if id=="post":Atelier.sleeve(a,side,[[.365,.13,.134],[.38,.126,.13]],GOLD)
		else:short_sleeve(a,side,id,shirt)
		if id in ["driver","gardener","queen","mill","gatherer","seller","summer","botanist","jam"]:
			# Short sleeves end above the elbow, exposing the forearm.
			for j in range(sleeve_start,a.verts.size()):
				var p:Vector3=a.verts[j]
				var ease:=smoothstep(.257,.471,absf(p.x))
				p.x-=side*ease*(.045 if id=="driver" else .042)
				a.verts[j]=p
		a.bind_to(sk,"upperarm"+suffix)
		Atelier.joint(a,sk,sleeve_start,"chest",.123,.299)
		var forearm:int=a.verts.size()
		# Keep the edge for the continuous wrist below the cuff.
		var arm_rows:=[[.349,.052,.059],[.403,.077,.081],[.461,.089,.087],[.533,.096,.097],[.596,.084,.089],[.67,.07,.07],[.708,.059,.062]]
		# These elbow rings are buried under a thick closed sleeve.
		if id in ["perfume","botanist","grandma"]:
			arm_rows=arm_rows.slice(2)
		Atelier.sleeve(a,side,arm_rows,tone)
		var rim:int=a.verts.size()-14
		if id in ["queen","kettle","biker"]:
			for j in range(forearm+14*(5 if id=="queen" else 6),a.verts.size()):
				a.colors[j]=APRON if id!="biker" else Color("#4c362c")
		var elbow_start:int=a.verts.size()
		if not long_sleeve or id=="sailor":
			a.puff(Vector3(side*.4535,1.107,-.013),Vector3(.175,.173,.176),tone.darkened(.054))
		var elbow_end:int=a.verts.size()
		if id!="queen":
			for j in range(forearm,elbow_end):
				if id in ["kettle","biker"] and j>=forearm+14*6:continue
				a.paint(j,Vector2.ZERO,0.,.61)
		if id=="queen":
			for j in range(forearm,a.verts.size()):a.colors[j]=APRON.darkened(.052)
			Atelier.sleeve(a,side,[[.423,.089,.093],[.433,.103,.106],[.454,.106,.107],[.461,.089,.094]],HONEY)
		if id=="sailor":
			Atelier.sleeve(a,side,[[.399,.104,.119],[.436,.134,.134],[.459,.14,.132],[.52,.122,.128],[.538,.104,.103],[.536,.062,.064],[.522,.003,.003]],APRON)
		elif long_sleeve:
			Atelier.sleeve(a,side,[[.381,.072,.076],[.418,.109,.117],[.455,.119,.122],[.502,.116,.122],[.529,.111,.118],[.583,.108,.109],[.62,.107,.116],[.679,.112,.11],[.699,.095,.095],[.709,.081,.083]],shirt)
			Atelier.sleeve(a,side,[[.674,.108,.107],[.68,.112,.116],[.69,.108,.111],[.727,.101,.099],[.735,.095,.097],[.738,.051,.051],[.731,.004,.004]],IVORY if id=="perfume" else shirt.lightened(.105))
		a.bind_to(sk,"lowerarm"+suffix)
		Atelier.joint(a,sk,forearm,"upperarm"+suffix,.42,.522)
		if not long_sleeve or id=="sailor":
			# Preserve the volume at the point of the elbow through flexion.
			for j in range(elbow_start,elbow_end):
				a.weights[4*j]=.28
				a.weights[4*j+1]=.72
		var palm:int=a.verts.size()
		Cut.shape_arm(a,id,sleeve_start,forearm,palm)
		preload("res://scripts/cast_grip.gd").hand(a,sk,side,APRON if id in ["queen","kettle"] else tone,id,rim)
	var torso_start:int=a.verts.size()
	if not skirt:
		var seat:int=a.verts.size()
		a.form(Vector3.ZERO,[[.489,.036,.046],[.5,.153,.102],[.526,.25,.145],[.567,.311,.176],[.628,.316,.212],[.697,.273,.211]],pants,24)
		for i in range(seat,a.verts.size()):
			var p:Vector3=a.verts[i]
			var tuck:=smoothstep(.54,.629,p.y)
			p.x*=1.-.144*tuck
			p.z*=1.-.176*tuck
			a.verts[i]=p
			a.colors[i]=pants
			a.normals[i]=Vector3(p.x*.62,.0,p.z).normalized()
	# Hip-bound hems stay with the legs as the chest turns. Keep the
	# applied flower and rolled edge on this same bone.
	var apron_start:int=a.verts.size()
	if id=="chef":
		var apron:=[[.389,.367,.249],[.396,.381,.266],[.426,.38,.268],[.504,.366,.269],[.596,.356,.269],[.689,.325,.267],[.7,.319,.261],[.719,.291,.212]]
		a.form(Vector3.ZERO,apron,APRON,28)
		a.form(Vector3.ZERO,[[.402,.384,.269],[.409,.384,.27]],Color("#dca579"),28)
		var towel:=[[.421,-.936,-.287],[.426,-.944,-.28],[.443,-.945,-.28],[.446,-.945,-.28],[.458,-.94,-.284],[.461,-.939,-.285],[.474,-.939,-.285],[.476,-.938,-.287],[.491,-.935,-.292],[.494,-.934,-.294],[.553,-.923,-.311],[.598,-.913,-.326],[.659,-.908,-.347],[.701,-.906,-.36]]
		var begin:int=a.verts.size()
		band(a,apron,Color("#ffe6c3"),towel,.026,10,true)
		for v in range(begin,a.verts.size()):
			var r:=floori((v-begin)/11.)
			if r in [3,4,7,8]:a.colors[v]=TOMATO
			var p:Vector3=a.verts[v]
			p.z+=.004*sin(47.*p.x)
			if r==0 or r==13:p.z-=.026
			a.verts[v]=p
		flower(a,on_cloth(apron,-.638,.568,.061),TOMATO,.053)
	elif id=="kettle":
		var rows:=[[.415,.358,.238],[.421,.375,.264],[.441,.378,.265],[.533,.36,.269],[.609,.341,.267],[.689,.321,.25]]
		a.form(Vector3.ZERO,rows,shade,32)
		var pocket:=[[.469,-.994,-.528,905,950,832],[.488,-1.082,-.46,901,952,826],[.558,-1.109,-.453,906,952,806],[.637,-1.085,-.49,908,952,783]]
		embroidery(a,rows,pocket,.034,APRON,8,.95)
		band(a,rows,HONEY,[[.628,-1.124,-.419],[.648,-1.115,-.44]],.045,8,true)
		a.form(Vector3.ZERO,[[.422,.38,.269],[.439,.388,.273]],APRON,32)
	elif id=="rain":
		var raincoat:=[[.404,.371,.256],[.41,.386,.267],[.441,.382,.269],[.575,.361,.263],[.686,.323,.251],[.731,.309,.245]]
		a.form(Vector3.ZERO,raincoat,shirt,28)
		band(a,raincoat,HONEY,[[.41,-.047,.047],[.441,-.049,.049],[.54,-.055,.055],[.575,-.055,.055],[.721,-.055,.055]],.014,2,true)
		for side in [-1,1]:
			var u:float=side*.779
			band(a,raincoat,shirt.lightened(.16),[[.497,u-.171,u+.171],[.531,u-.193,u+.193],[.571,u-.214,u+.214],[.6,u-.192,u+.192]],.034,5)
			stud(a,on_cloth(raincoat,u,.584,.048),BROWN,.035)
	if id in ["rain","kettle","chef"]:
		lining(a,apron_start,32 if id=="kettle" else 28,.466,APRON if id=="chef" else shirt)
		# Keep the pockets and trim on the same moving panel as the hem.
		a.bind_to(sk,"hips")
		Cut.motion(a,sk,apron_start,id)
	if skirt:
		var skirt_start:int=a.verts.size()
		var long_dress:=role in ["jam","perfume","seller"] or (role=="customer" and variant in [2,3,8])
		var hem:=.019 if id=="queen" else (.118 if long_dress else (.357 if id=="gatherer" else .309))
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
			if id in ["summer","perfume","seller","jam"]:
				# Use an intermediate ring at calf height. The trim
				# shares the changing bone weights of this tier.
				rows.insert(4,[.312,.433,.34])
			if id=="queen":
				rows=[[hem-.009,.03,.024],[hem,.581,.389],[hem+.024,.609,.399],[hem+.054,.604,.395],[.284,.554,.363],[.468,.461,.317],[.583,.361,.274],[.678,.301,.222],[.735,.268,.203]]
			a.form(Vector3.ZERO,rows,bottom,32)
			var end:int=a.verts.size()
			Couture.sample_region(a,base,Couture.GUEST_SKIRT.get(variant,Vector4.ZERO) if role=="customer" else Couture.STAFF_SKIRT[Couture.CREW.get(sitter,0)],0.,.345,.702,hem+.018,.9)
			for i in range(base,a.verts.size()):
				a.dye[i].x*=.07 if id in ["queen","summer","jam","seller","mill","perfume"] else .14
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
				smock(a,rows,APRON if id=="jam" else PINK,.118,1.039,id)
			borders(a,rows,id,hem,bottom)
			if id in ["gatherer","mill","perfume"]:garden_pocket(a,rows,id)
			Cut.pleat(a,base,end,id,hem)
			a.bind_to(sk,"hips")
			if long_dress:Couture.fit_skirt(a,sk,base)
		Cut.drape(a,skirt_start,id)
		Cut.motion(a,sk,skirt_start,id)
		if id in ["seller","mill","jam","gatherer","perfume"]:
			var knot:int=a.verts.size()
			a.bow(Vector3(.194 if id=="gatherer" else -.194,.701,-.251),.71,APRON if id=="jam" else shade.lightened(.113))
			# The bow already has two shaped tails. Follow the curve of
			# the skirt instead of drawing another flat ribbon through it.
			for i in range(knot,a.verts.size()):
				var p:Vector3=a.verts[i]
				var hang:=1.-smoothstep(.525,.688,p.y)
				var tail:=1.-smoothstep(.084,.269,absf(p.x))
				p.z-=(.02+.078*hang)*tail
				a.verts[i]=p
	a.bind_to(sk,"hips")
	var bodice:int=a.verts.size()
	var torso:=JACKET.slice(4) if skirt else JACKET
	a.form(Vector3.ZERO,torso,shade,24)
	Couture.jacket(a,bodice,sitter,variant)
	for k in range(bodice,a.verts.size()):
		if id!="grandma":
			a.dye[k].x*=.14 if id in ["driver","chef","gatherer","post","kettle","seller","queen","collector","perfume","botanist"] else .29
		if id in ["chef","driver","porter","sailor"]:
			a.dye[k].x=0.
			a.colors[k]=shade.darkened(.07+.064*sin(7.*atan2(a.verts[k].x,a.verts[k].z)+a.verts[k].y*11.))
	if not skirt and id not in ["kettle","rain","chef"]:
		lining(a,bodice,24,.598,shade)
	if id in ["chef","rain","kettle"]:
		# Tuck the shirt tail under the apron when the chest twists.
		for i in range(bodice,a.verts.size()):
			var p:Vector3=a.verts[i]
			var taper:=1.-.139*(1.-smoothstep(.59,.677,p.y))
			p.z*=taper
			p.x*=taper
			a.verts[i]=p
	preload("res://scripts/cast_rig.gd").neck(a,id,tone)
	if id in ["seller","jam","mill","gatherer","summer","porter"]:neckline(a,id,shirt)
	var hem_tone:=BOOTS if not skirt else (HONEY if id=="queen" else shade.darkened(.23))
	if id=="chef":hem_tone=Color("#efcfb0")
	if id in ["rain","biker","girl"]:hem_tone=shade.darkened(.09)
	if id=="chef":
		a.form(Vector3.ZERO,[[.677,.313,.261],[.687,.331,.279],[.696,.334,.28],[.718,.328,.271],[.728,.311,.252],[.731,.291,.229]],hem_tone,28)
	elif role=="customer" and variant==3:
		a.form(Vector3.ZERO,[[.673,.303,.246],[.681,.331,.274],[.692,.331,.274],[.738,.31,.26],[.748,.299,.246]],hem_tone,28)
	else:
		a.form(Vector3.ZERO,[[.68,.321,.269],[.686,.325,.276],[.742,.316,.267],[.75,.308,.258]],hem_tone,22)
	suit_trim(a,id,shade)
	if not skirt or id=="girl":personal(a,id,shade)
	if id=="perfume":
		for s in [-1,1]:
			side_band(a,shade.darkened(.416),[[.729,.017,.922],[.784,.086,.81],[.923,.28,.753],[.978,.389,.775],[1.046,.48,.796],[1.125,.573,.971],[1.164,.655,1.176]],s,.024,6)
			side_band(a,shade.lightened(.46),[[.746,.038,.071],[.784,.092,.127],[.923,.288,.327],[.978,.389,.428],[1.046,.487,.526],[1.125,.594,.628],[1.164,.661,.691]],s,.034,2)
			side_band(a,IVORY,[[1.04,.086,.31],[1.107,.018,.492],[1.156,.027,.668],[1.188,.0,.683]],s,.014,5,true)
		a.form(Vector3.ZERO,[[.703,.321,.275],[.712,.338,.281],[.737,.33,.278],[.75,.309,.251]],Color("#573050"),18)
		a.shape("box",Vector3(.0,.726,.283),Vector3(.085,.061,.027),GOLD)
		a.shape("box",Vector3(.0,.726,.296),Vector3(.055,.032,.024),Color("#573050"))
		for j in 8:
			var u:=j*TAU/8.
			stud(a,on_cloth(JACKET,.194*sin(u),1.093+.051*cos(u),.037),APRON,.032)
	if role=="customer" and variant in [1,3,5,6,11]:
		var neck:Color=[TOMATO,Color("#9a3751"),Color("#546998"),Color("#526637"),Color("#903145")][[1,3,5,6,11].find(variant)]
		a.form(Vector3.ZERO,[[1.128,.212,.176],[1.163,.226,.194],[1.192,.183,.163],[1.204,.131,.126]],neck,18)
		if variant==3:
			a.form(Vector3.ZERO,[[1.068,.219,.209],[1.118,.301,.238],[1.178,.248,.197],[1.203,.159,.139]],neck,24)
			fold(a,[[1.063,.017,.302,.00],[1.077,-.39,.601,.0],[1.108,-1.232,1.213,.0],[1.142,-1.395,1.433,.021],[1.168,-1.188,1.152,.022]],neck,.023)
			fold(a,[[.699,-.019,.238,.024],[.716,-.06,.269,.025],[.81,-.085,.211,.005],[.94,-.106,.162,.003],[1.041,-.118,.191,.005],[1.106,.017,.234,.006]],neck.darkened(.12),.03)
			fold(a,[[.635,.212,.609,.024],[.649,.192,.616,.026],[.674,.189,.589,.025],[.739,.162,.521,.018],[.829,.176,.516,.008],[.948,.129,.473,.004],[1.018,.066,.375,.004],[1.086,.046,.307,.0],[1.115,.027,.216,.0]],neck,.051)
			for j in 7:
				var angle:=.221+.061*j
				var at:=on_cloth(JACKET,angle,.64,.084)
				piping(a,[at,at+Vector3(.006,-.047-.009*sin(j*2.3),.015)],Vector3(.008,.0,-.003),neck.lightened(.055*j))
			for j in 6:
				var ang:=TAU*j/6.
				a.shape("petal",Vector3(.046+.041*cos(ang),1.09+.041*sin(ang),.302),Vector3(.056,.067,.041),Color("#fda8a8"))
			stud(a,Vector3(.046,1.09,.327),GOLD,.067)
		elif id=="rain":
			# A folded gingham kerchief. Use the same mesh for the
			# check and the fold so no loose cross-threads can float.
			var swatch:=[]
			for row in [[.926,.028,1433,1436,195],[.974,.107,1429,1437,186],[1.021,.116,1428,1436,182],[1.055,.084,1427,1437,179],[1.077,.238,1421,1438,176],[1.101,.51,1408,1439,173],[1.137,.691,1398,1439,167],[1.164,.764,1396,1438,163],[1.185,.722,1398,1438,159],[1.203,.603,1402,1436,157]]:
				swatch.append([row[0],-row[1],row[1],row[2],row[3],row[4]])
			var start:int=a.verts.size()
			embroidery(a,JACKET,swatch,.036,Color("#6485a6"),16,.87)
			for i in range(start,a.verts.size()):
				var p:Vector3=a.verts[i]
				p.z+=.028*sin(PI*smoothstep(1.055,1.193,p.y))
				p.y+=.024*smoothstep(.032,.169,absf(p.x))
				p.x+=.028*(1.-smoothstep(.931,1.166,p.y))
				a.verts[i]=p
		else:a.bow(Vector3(.036,1.14,.186),.44,neck)
	if not skirt and id not in ["rain","chef","biker"]:
		a.shape("box",Vector3(0,.706,.276),Vector3(.112,.069,.032),GOLD)
		a.shape("box",Vector3(0,.706,.298),Vector3(.078,.039,.014),BOOTS)
	for i in stars:
		stud(a,on_cloth(JACKET,-.53+i*.251,.902,.045),GOLD,.058)
	if supervisor:
		a.puff(Vector3(0,1.156,0),Vector3(.659,.179,.515),Color("#ed632e"))
		a.shape("petal",Vector3(-.075,1.111,-.263),Vector3(.2,.099,.063),GOLD)
		token(a,.551,1.048,HONEY)
	if id=="girl":
		# The cropped cardigan meets the high waistband of the short skirt.
		for i in range(bodice,a.verts.size()):
			var p:Vector3=a.verts[i]
			p.y+=.074*(1.-smoothstep(.687,.980,p.y))
			a.verts[i]=p
	Cut.shape_torso(a,id,torso_start)
	a.bind_to(sk,"chest")

