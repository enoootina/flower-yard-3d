extends RefCounted
## Cut in the same rest space as HeroRig. The trouser tubes share their inner
## seam and meet a single waistband. Moving legs do not pull the bib apart.
const Limbs=preload("res://scripts/hero_limbs.gd")
const N:=24
const COPPER:=Color("#e79a39")
const STITCH:=Color("#c79c63")
const CREAM:=Color("#fff0c8")
# y, centre x, half width, depth, centre z (knee advances, heel recedes).
const TROUSER:=[
	[.274,.127,.069,.083,-.013],[.319,.127,.071,.089,-.012],
	[.334,.127,.077,.091,-.011],[.354,.126,.081,.090,-.009],
	[.381,.124,.082,.084,-.007],[.402,.123,.079,.084,-.006],
	[.451,.120,.075,.088,.001],[.497,.115,.076,.085,.007],
	[.524,.112,.078,.084,.013],[.543,.110,.077,.082,.014],
	[.561,.108,.073,.082,.015],[.584,.107,.074,.084,.013],
	[.608,.106,.073,.082,.011],[.66,.105,.075,.085,.008],
	[.741,.103,.08,.096,.003],[.834,.101,.087,.108,-.004],
	[.891,.099,.093,.113,-.008],[.93,.098,.096,.116,-.008],
	[.962,.098,.097,.117,-.007],[1.008,.097,.097,.121,-.006]]
# y, width, depth, centre z
const YOKE:=[
	[1.008,.194,.121,-.006],[1.037,.19,.12,-.005],[1.069,.18,.115,-.004],
	[1.107,.157,.106,-.002],[1.149,.136,.096,0.],[1.179,.122,.091,.0],
	[1.202,.122,.089,0.]]
const SHIRT:=[
	[1.168,.118,.089,.0],[1.20,.116,.087,.0],[1.221,.117,.086,.0],
	[1.257,.122,.089,.002],[1.301,.132,.096,.005],[1.358,.138,.101,.007],
	[1.39,.14,.098,.006],[1.43,.148,.086,.002],[1.457,.149,.079,.0],
	[1.478,.135,.071,.0],[1.496,.104,.060,.0],[1.509,.074,.055,.0],
	[1.517,.048,.045,.0]]
const BAND:=[[1.155,.132,.099],[1.16,.139,.104],[1.166,.139,.103],[1.179,.135,.102],[1.198,.132,.098],[1.204,.131,.098],[1.209,.124,.092]]
const ROLL:=[[.243,.061,.071],[.247,.076,.082],[.252,.082,.088],[.26,.084,.09],[.30,.086,.092],[.316,.088,.093],[.324,.084,.09],[.327,.074,.081]]
static func quad(a,i:int,j:int,k:int,m:int,rev:=false)->void:
	if rev:a.indices.append_array(PackedInt32Array([i,k,j,j,k,m]))
	else:a.indices.append_array(PackedInt32Array([i,j,k,j,m,k]))

static func ring(a,start:int,n:int,rev:=false)->void:
	for i in n:
		var j:=start+(i+1)%n
		quad(a,start+i,j,start+i+n,j+n,rev)

static func weave(a,p:Vector3,c:Color,uv:Vector2,mix_amount:float)->void:
	a.verts.append(p)
	a.normals.append(Vector3.UP)
	a.colors.append(c)
	a.paint(a.verts.size()-1,uv,mix_amount)

static func tailor_normals(a,first:int,faces:int)->void:
	for i in range(first,a.verts.size()):a.normals[i]=Vector3.ZERO
	for i in range(faces,a.indices.size(),3):
		var v:int=a.indices[i]
		var w:int=a.indices[i+1]
		var k:int=a.indices[i+2]
		var edge:Vector3=a.verts[k]-a.verts[v]
		var normal:=edge.cross(a.verts[w]-a.verts[v]).normalized()
		for q in [v,w,k]:a.normals[q]+=normal
	for i in range(first,a.verts.size()):
		var normal:Vector3=a.normals[i]
		a.normals[i]=normal.normalized() if normal.length_squared()>.00001 else Vector3.UP

static func influence(a,i:int,other:int,strength:float)->void:
	a.bone_ids[i*4+1]=other
	a.weights[i*4+1]=strength
	a.weights[i*4]=1.-strength

static func denim_uv(p:Vector3,side:float,u:float,outfit:int)->Vector2:
	var t:=clampf((.987-p.y)/.67,0.,1.)
	if outfit==1:return Vector2(322.+u*17.-t*76.,565.+t*192.)
	if outfit==2:return Vector2(744.+u*32.-t*41.,502.+t*302.)
	if outfit==3:return Vector2(1325.+u*26.-t*96.,479.+t*242.)
	var x:=815.+(p.x*435.)
	if p.y<1.008:
		var dx:=435.*(.099+.021*smoothstep(.22,.96,t))
		var leg:=815.+side*dx+clampf(u,-1.,1.)*(18.+7.*(1.-t))
		x=lerpf(leg,x,smoothstep(.917,1.008,p.y))
	if p.y>1.008:x=815.+(x-815.)*.90
	return Vector2(clampf(x,738.,892.),clampf(913.-435.*p.y,409.,765.))

static func trousers(a,sk:Skeleton3D,outfit:int,tone:Color,coverage:float)->void:
	var begin:int=a.verts.size()
	var face_start:int=a.indices.size()
	var hips:=sk.find_bone("hips")
	var tops:=[]
	for sign_int in [1,-1]:
		var side:=float(sign_int)
		var suffix:=".l" if side>0. else ".r"
		var first:int=a.verts.size()
		for row in TROUSER.size():
			var r=TROUSER[row]
			var y:float=r[0]
			for i in N:
				var t:=TAU*i/N
				var c:=cos(t)
				var s:=sin(t)
				var centre:float=r[1]
				var x:float=centre+c*r[2]
				var z:float=r[4]+s*r[3]
				# At the crotch, half the tube fans out to a half-ellipse.
				# The inside folds down and meets the other side edge to edge.
				var f:float=[.17,.54,1.][row-17] if row>=17 else 0.
				x=lerpf(x,maxf(0.,c)*.194,f)
				z=lerpf(z,-.006+s*.121,f)
				var drop:float=-.053*pow(maxf(0.,-c),1.6)*f
				var ripple:=.0032*(sin(t*3.+y*49.+side)+.49*cos(t*5.-y*55.))*(1.-smoothstep(.59,.903,y))
				drop+=.009*cos(t+.43*side)*sin(77.*y)*(1.-smoothstep(.59,.69,y))
				var p:=Vector3(side*(x+c*ripple),y+drop,z+s*ripple)
				var uv:=denim_uv(p,side,c*side,outfit)
				var fade:=smoothstep(-.05,.82,s)
				var hue:=tone.lightened(.045*c).darkened(.13*(1.-fade))
				weave(a,p,hue,uv,coverage*(.045+.955*fade))
			if row:ring(a,first+(row-1)*N,N,side<0.)
		a.bind_to(sk,"upperleg"+suffix)
		var calf:=sk.find_bone("lowerleg"+suffix)
		for j in range(first,a.verts.size()):
			var p:Vector3=a.verts[j]
			if p.y<.68:influence(a,j,calf,1.-smoothstep(.483,.634,p.y))
			elif p.y>.83:
				var t:=maxf(smoothstep(.836,1.008,p.y),1.-smoothstep(.0,.062,absf(p.x)))
				influence(a,j,hips,t)
		tops.append(a.verts.size()-N)
	var last:Array=[]
	for i in N:
		var l:=0 if i<=6 or i>=18 else 1
		last.append(tops[l]+(i if l==0 else posmod(12-i,N)))
	var waist:int=a.verts.size()
	for j in range(1,YOKE.size()):
		var row=YOKE[j]
		var next:Array=[]
		for i in N:
			var angle:=TAU*i/N
			var x:=cos(angle)
			var z:=sin(angle)
			var p:=Vector3(row[1]*x,row[0],row[3]+row[2]*z)
			var uv:=denim_uv(p,signf(x),x,outfit)
			if z<0. and outfit==0:uv=Vector2(854.+p.x*90.,445.+(1.179-p.y)*410.)
			next.append(a.verts.size())
			weave(a,p,tone,uv,coverage*(.046+.95*smoothstep(-.01,.57,z)))
		for i in N:quad(a,last[i],last[(i+1)%N],next[i],next[(i+1)%N])
		last=next
	a.bind_to(sk,"hips")
	for i in range(waist,a.verts.size()):
		var p:Vector3=a.verts[i]
		influence(a,i,sk.find_bone("spine"),smoothstep(1.024,1.175,p.y))
	tailor_normals(a,begin,face_start)
	for j in range(6,19):
		var i:int=tops[0]+j
		var k:int=tops[1]+j
		var normal:Vector3=(a.normals[i]+a.normals[k]).normalized()
		a.normals[i]=normal
		a.normals[k]=normal
	if outfit!=1:
		# Stitch rear pockets onto the seat, continuing around each hip.
		for side in [-1,1]:
			var first:int=a.verts.size()
			var faces:int=a.indices.size()
			for j in 9:
				var t:=j*.125
				for i in 11:
					var u:float=(i-5)*.2
					var x:float=.085*side+u*(.049-.005*t)
					var y:float=1.008+.112*t+.02*absf(u)*(1.-t)+side*.004*u
					var z:float=-surface(YOKE,x,y)-.005-.011*(1.-t)
					var edge:bool=i in [0,10] or j in [0,8]
					var thread:=tone.lerp(STITCH,.59 if edge else .0)
					var uv:=Vector2(1300.+(28.*u-13.*t)*side,497.-t*49.-absf(u)*10.*(1.-t))
					weave(a,Vector3(x,y,z),thread,uv,.42*coverage if outfit==0 else .0)
					var last_i:int=a.verts.size()-1
					if i and j:quad(a,last_i-12,last_i-11,last_i-1,last_i)
			tailor_normals(a,first,faces)
			a.bind_to(sk,"hips")
			for i in range(first,a.verts.size()):
				influence(a,i,sk.find_bone("spine"),smoothstep(1.024,1.175,a.verts[i].y))
	for side in [-1,1]:
		var first:int=a.verts.size()
		a.form(Vector3(.127*side,0,-.013),ROLL,Color("#edcda6"),20)
		for i in range(first,a.verts.size()):
			var p:Vector3=a.verts[i]
			var u:float=(p.x-.127*side)/.087
			var t:=clampf((.325-p.y)/.082,0.,1.)
			p.y+=u*.005*side
			a.verts[i]=p
			var uv:Vector2=[Vector2(810.+54.*side+u*26.,775.+t*25.),Vector2(246.+u*22.,762.+t*24.),Vector2(716.+u*22.,806.+t*25.),Vector2(1225.+u*22.,732.+t*29.)][outfit]
			a.paint(i,uv,.78 if outfit!=2 else .25)
		a.bind_to(sk,"lowerleg.l" if side>0 else "lowerleg.r")

# Offset clothing details follow the same cross-sections as the cloth below.
static func surface(shape:Array,x:float,y:float)->float:
	for i in range(1,shape.size()):
		var h=shape[i]
		if y>h[0] and i<shape.size()-1:continue
		var l=shape[i-1]
		var t:=clampf(inverse_lerp(l[0],h[0],y),0.,1.)
		var r:=lerpf(l[1],h[1],t)
		var d:=lerpf(l[2],h[2],t)
		return lerpf(l[3],h[3],t)+d*sqrt(maxf(.003,1.-x*x/(r*r)))
	return 0.

static func button(a,p:Vector3,s:float,tilt:float)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,[[-.006,.6*s,.6*s],[-.002,s,s],[.004,s,s],[.007,.82*s,.82*s],[.008,.54*s,.54*s],[.008,.001,.001]],COPPER,12)
	var b:=Basis(Vector3.UP,tilt)*Basis(Vector3.RIGHT,PI*.5)
	for i in range(start,a.verts.size()):
		var point:Vector3=b*a.verts[i]
		a.verts[i]=p+point
		a.normals[i]=b*a.normals[i]
		var sheen:=smoothstep(-s*.5,s*.66,point.y-point.x*.42)
		a.colors[i]=COPPER.darkened(.24).lerp(CREAM,sheen*.94)

static func blouse(a,sk:Skeleton3D,outfit:int,linen:Color,denim:Color,coverage:float,tint:float)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,SHIRT,linen,24)
	for i in range(start,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.z+=SHIRT[int((i-start)/24)][3]
		a.verts[i]=p
		var t:=clampf((1.478-p.y)/.26,0.,1.)
		var u:=p.x/.149
		var px:Vector2=[Vector2(748.+u*10.,293.+t*55.),Vector2(301.+u*17.,311.+t*55.),Vector2(783.+u*11.,268.+t*23.),Vector2(1214.+u*19.-t*36.,290.+t*66.+u*4.)][outfit]
		a.paint(i,px,tint)
	if outfit==1:
		for side in [-1,1]:
			var first:int=a.verts.size()
			for i in range(17):
				var t:=i/16.
				var y:=lerpf(1.47,1.205,t)
				var x:float=side*lerpf(.093,-.092,t)
				for k in 5:
					var u:=x+(k-2)*.0076
					var z:float=surface(SHIRT,u,y)+.006+.0025*side
					weave(a,Vector3(u,y,z),CREAM if k in [1,2,3] else Color("#bc443f"),Vector2.ZERO,0.)
					var j:int=a.verts.size()-1
					a.normals[j]=Vector3(3.*u,.2,1.).normalized()
					if i and k:quad(a,j-6,j-5,j-1,j)
		a.bow(Vector3(-.037,1.208,.133),.322,Color("#bf496b"))
	else:
		var bib:=denim if outfit!=2 else Color("#d5923f")
		for pocket in [false,true]:
			var first:int=a.verts.size()
			var faces:int=a.indices.size()
			for j in 10:
				var t:=j/9.
				for i in 17:
					var u:float=(i-8)*.125
					var y:=1.183+t*.222
					var x:=u*(.119-.013*t)
					if pocket:
						y=1.255+.104*t+.029*pow(absf(u),2.3)*(1.-t)
						x=u*.061
					var z:=surface(SHIRT,x,y)+(.012 if pocket else .005)
					var edge:bool=j==9 or i in [0,16] or (pocket and j==0)
					var paint:Color=bib.lightened(.136 if edge else .0)
					var px:=Vector2(817.+u*42.,clampf(913.-y*435.,302.,388.))
					if outfit==0:
						if not pocket:px=Vector2(786.+u*2.,381.-t*59.)
						else:px=Vector2(816.5+u*26.,clampf(913.-435.*y,322.,368.))
					elif outfit==2:
						px=Vector2(811.+u*26.,371.-t*61.) if pocket else Vector2(774.+u*3.,362.-t*47.)
					elif outfit==3:
						px=Vector2(1333.+u*26.,400.-t*67.) if pocket else Vector2(1299.+u*3.,391.-t*48.)
					weave(a,Vector3(x,y,z),paint,px,minf(.98,coverage*(1.15 if pocket else .76)))
					if j and i:
						var n:int=a.verts.size()-1
						quad(a,n-18,n-17,n-1,n,true)
			tailor_normals(a,first,faces)
		for side in [-1,1]:
			strap(a,side,denim if outfit!=2 else Color("#8a4827"))
			var x:float=.084*side
			button(a,Vector3(x,1.391,surface(SHIRT,x,1.391)+.011),.019,.3*side)
	var first:int=a.verts.size()
	a.form(Vector3.ZERO,BAND,denim.darkened(.08) if outfit!=2 else Color("#763916"),28)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var px:Vector2=[Vector2(817.+p.x*136.,391.+(1.206-p.y)*300.),Vector2(276.+p.x*120.,376.+(1.205-p.y)*395.),Vector2(818.+p.x*153.,425.+(1.205-p.y)*682.),Vector2(1318.+p.x*137.,413.+(1.205-p.y)*360.)][outfit]
		a.paint(i,px,coverage)
	for side in [-1,1]:
		button(a,Vector3(.077*side,1.182,.087),.014,side*.44)
	if outfit!=1:
		for side in [-1,1]:
			shoulder_leather(a,side)
	a.bind_to(sk,"chest")
	var spine:=sk.find_bone("spine")
	for i in range(start,a.verts.size()):
		influence(a,i,spine,1.-smoothstep(1.202,1.346,a.verts[i].y))

static func strap(a,side:int,tint:Color)->void:
	# Two folded straps, woven edge, return over each shoulder.
	var first:int=a.verts.size()
	var path:=[[.084,1.383,.091],[.09,1.414,.082],[.094,1.448,.071],[.099,1.472,.064],[.1,1.49,.045],[.1,1.496,.018],[.101,1.495,-.022],[.104,1.48,-.052],[.104,1.449,-.064],[.099,1.38,-.082],[.081,1.315,-.097],[.051,1.21,-.087],[.049,1.187,-.082]]
	for i in path.size():
		var p=path[i]
		var prev=path[maxi(0,i-1)]
		var next=path[mini(path.size()-1,i+1)]
		var across:=Vector3(0,prev[2]-next[2],next[1]-prev[1]).normalized()
		for k in 8:
			var t:=TAU*k/8.
			var at:=Vector3(side*p[0]+.018*cos(t),p[1],p[2])+across*.0045*sin(t)
			var thread:=tint.lerp(STITCH,.49 if k in [1,3] else .0)
			weave(a,at,thread,Vector2.ZERO,0.)
			a.normals[a.verts.size()-1]=(across*sin(t)+Vector3.RIGHT*.24*cos(t)).normalized()
		if i:ring(a,first+8*(i-1),8)

static func shoulder_leather(a,side:int)->void:
	var path:=[[.115,1.306,-.128],[.119,1.345,-.10],[.12,1.428,-.078],[.122,1.48,-.049],[.12,1.494,-.023],[.119,1.497,.0],[.118,1.49,.031],[.116,1.475,.055],[.113,1.44,.073],[.112,1.39,.082],[.12,1.334,.071],[.14,1.289,.019],[.132,1.27,-.065],[.107,1.26,-.148]]
	var first:int=a.verts.size()
	for i in path.size():
		var p=path[i]
		var prev=path[maxi(0,i-1)]
		var next=path[mini(path.size()-1,i+1)]
		var across:=Vector3(0,prev[2]-next[2],next[1]-prev[1]).normalized()
		for k in 8:
			var t:=TAU*k/8.
			var at:=Vector3(side*p[0]+.012*cos(t),p[1],p[2])+across*.0045*sin(t)
			var thread:=Color("#7c3d22") if k%2==0 else Color("#bc7840")
			weave(a,at,thread,Vector2.ZERO,0.)
			a.normals[a.verts.size()-1]=(across*sin(t)+Vector3.RIGHT*.32*cos(t)).normalized()
		if i:ring(a,first+8*(i-1),8)

static func neckwear(a,sk:Skeleton3D,red:Color,outfit:int)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,[[1.449,.061,.057],[1.499,.052,.054],[1.531,.044,.047],[1.561,.043,.045],[1.598,.047,.048],[1.652,.05,.054]],Color("#ffb189"),20)
	a.bind_to(sk,"neck")
	for i in range(start,a.verts.size()):influence(a,i,sk.find_bone("head"),smoothstep(1.55,1.638,a.verts[i].y))
	if outfit==1:return
	var scarf:int=a.verts.size()
	a.form(Vector3.ZERO,[[1.469,.067,.067],[1.474,.084,.085],[1.49,.09,.089],[1.505,.082,.084],[1.513,.08,.08],[1.525,.066,.07],[1.529,.047,.051]],red,32)
	for i in range(scarf,a.verts.size()):
		var p:Vector3=a.verts[i]
		p.y+=.006*sin(atan2(p.x,p.z))-.018*smoothstep(.036,.081,p.z)
		a.verts[i]=p
		a.colors[i]=red.lightened(.052*cos(p.y*281.)+.014)
	for side in [-1,1]:
		var first:int=a.verts.size()
		for i in 9:
			var t:=float(i)/8.
			for k in 8:
				var theta:=TAU*k/8.
				var w:=.001+.019*pow(maxf(0.,sin(PI*t)),.78)
				var x:float=side*(.011+.056*t)+cos(theta)*w
				var y:float=1.479-.066*t+.009*cos(theta)*side
				var z:=surface(SHIRT,x,y)+.016-.008*t-.012*sin(theta)+.002*cos(theta*3.)
				weave(a,Vector3(x,y,z),red.lightened(.065*cos(theta*2.)).darkened(.24*t),Vector2.ZERO,0.)
				a.normals[a.verts.size()-1]=Vector3(cos(theta),.4*side*cos(theta),-sin(theta)).normalized()
			if i:ring(a,first+(i-1)*8,8)
	a.puff(Vector3(0,1.477,.1),Vector3(.057,.062,.047),red.lightened(.085),.25)
	a.bind_to(sk,"chest")

static func build(a,sk:Skeleton3D,denim:Color,linen:Color,shoe:Color,red:Color,outfit:int,custom:Array)->void:
	var shade:Color=[denim,Color("#343342"),Color("#e4c49d"),denim][outfit] if custom[2]<0 else denim
	var amount:=.90 if custom[2]<0 else .13
	trousers(a,sk,outfit,shade,amount)
	blouse(a,sk,outfit,linen,denim,amount,.72 if custom[1]<0 else .1)
	neckwear(a,sk,red,outfit)
	Limbs.build(a,sk,outfit,custom,linen,shoe)
