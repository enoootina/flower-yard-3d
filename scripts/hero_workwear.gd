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
	[.561,.108,.074,.085,.015],[.584,.107,.074,.084,.013],
	[.608,.106,.073,.082,.011],[.66,.105,.075,.085,.008],
	[.741,.103,.08,.096,.003],[.785,.102,.083,.102,-.001],
	[.834,.101,.087,.108,-.004],[.863,.1,.090,.111,-.006],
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
const BAND:=[[1.155,.132,.099],[1.16,.139,.104],[1.164,.139,.104],
	[1.167,.138,.103],[1.179,.135,.102],[1.197,.132,.098],
	[1.2,.132,.098],[1.204,.131,.097],[1.209,.124,.092]]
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
	if outfit==1:
		# Follow the darker denim between the moving highlights. Mirroring
		# the weave keeps the left side seam at the outside on both legs.
		return Vector2(322.+u*side*15.-t*71.,571.+t*185.)
	if outfit==2:
		# Centre each knee on its own quilted pad, and let the pocket flap
		# continue out around the side seam instead of across the inseam.
		var leg:=lerpf(737.,696.,t) if side<0. else lerpf(855.,838.,t)
		var span:=lerpf(44.,31.,t)
		return Vector2(leg+u*span,497.+t*300.)
	if outfit==3:
		var outer:=u*side
		return Vector2(1256.-outer*22.-t*27.,504.+t*210.)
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
			var from_top:=TROUSER.size()-1-row
			var f:float=[1.,.54,.17][from_top] if from_top<3 else 0.
			for i in N:
				var t:=TAU*i/N
				var c:=cos(t)
				var s:=sin(t)
				var centre:float=r[1]
				var x:float=centre+c*r[2]
				if outfit>0:x+=c*.0087*(1.-smoothstep(.531,.992,y))*smoothstep(.295,.418,y)
				var z:float=r[4]+s*r[3]
				# At the crotch, half the tube fans out to a half-ellipse.
				# The inside folds down and meets the other side edge to edge.
				x=lerpf(x,maxf(0.,c)*.194,f)
				z=lerpf(z,-.006+s*.121,f)
				var drop:float=-.053*pow(maxf(0.,-c),1.6)*f
				var ripple:=.0036*(sin(t*3.+y*49.+side)+.49*cos(t*5.-y*55.))*(1.-smoothstep(.59,.903,y))
				# Alternating folds around the knee and the top of the turned hem.
				ripple+=.0028*sin(65.*y+c*2.7+side*.3)*smoothstep(.313,.37,y)*(1.-smoothstep(.57,.63,y))
				drop+=.009*cos(t+.43*side)*sin(77.*y)*(1.-smoothstep(.59,.69,y))
				ripple*=smoothstep(.31,.36,y)
				# The eased front panel bunches at the kneecap and rolls
				# once more before the cuff. Keep the inseam undisturbed.
				var fold_front:=smoothstep(.05,.91,s)
				var fold:=fold_front*smoothstep(.316,.36,y)*(1.-smoothstep(.484,.56,y))
				var ridge:=sin(70.*(y-.474)+c*2.7+.27*side)
				ripple+=.009*fold*ridge
				drop-=.007*fold*c
				var knee:=1.-smoothstep(.035,.151,absf(y-.563))
				ripple*=1.-.84*knee
				drop*=1.-.81*knee
				var p:=Vector3(side*(x+c*ripple),y+drop,z+s*ripple)
				if outfit==3:
					# Blend the outer fold into the waist, including on the lifted leg.
					p.x*=1.-.048*smoothstep(.842,.999,y)
					var shin:=1.-smoothstep(.283,.725,y)
					p.x=lerpf(p.x,.127*side,.093*shin)
					p.y+=.179*shin
				elif outfit==2:
					p.x+=side*c*(.009+.004*sin(y*66.+2.*s))*smoothstep(.24,.34,y)*(1.-smoothstep(.63,.86,y))
					p.y-=.036*(1.-smoothstep(.306,.43,y))
					var bunch:=smoothstep(.268,.309,y)*(1.-smoothstep(.348,.413,y))
					p.x+=side*c*.009*bunch
					p.z+=s*.007*bunch
				if outfit>0 and y<.354:
					# Gather the cloth inside the turned hem, including at the
					# back of the calf where the seam tilts during a step.
					var tuck:=1.-smoothstep(.306,.354,y)
					var ease:=.174 if outfit==2 else .104
					p.x=lerpf(p.x,.127*side,tuck*ease)
					p.z=lerpf(p.z,-.013,tuck*ease)
				var uv:=denim_uv(p,side,c*side,outfit)
				var fade:=smoothstep(-.05,.82,s)
				var hue:=tone.lightened(.045*c).darkened(.13*(1.-fade))
				if outfit in [1,3]:
					# Pick out the double outseam on dark cotton.
					hue=hue.darkened(.22*smoothstep(.82,.99,c))
					if i==1:hue=hue.lerp(STITCH,.218)
				hue=hue.darkened(.21*fold*(.52-ridge))
				fade*=1.-.26*fold
				if outfit==3:
					fade*=1.-smoothstep(.925,1.006,y)
					fade*=1.-.5*smoothstep(.129,.177,absf(p.x))
					fade*=1.-.95*(1.-smoothstep(.07,.147,absf(p.x)))*smoothstep(.709,.943,y)
				elif outfit==2:
					# Avoid mirroring the left cargo pocket onto the inner thigh.
					var thigh:=smoothstep(.684,.798,y)*(1.-smoothstep(.98,1.052,y))
					fade*=1.-.97*(1.-smoothstep(.019,.087,absf(p.x)))*thigh
					fade*=1.-.09*thigh
					fade*=1.-smoothstep(.908,1.004,y)
					var outer:=smoothstep(.12,.19,absf(p.x))
					fade*=1.-outer*smoothstep(.799,.915,y)
					fade*=1.-.86*outer*(1.-smoothstep(.478,.718,y))
				# Use the centre of the denim swatch on the seat, avoiding
				# the baked front pockets on the reverse side.
				if s<-.18 and outfit==0:
					uv=Vector2(773.+c*22.,clampf(911.-435.*y,520.,760.))
					fade=.34*smoothstep(.22,.88,-s)
				if i==0:hue=hue.darkened(.17)
				weave(a,p,hue,uv,coverage*(.045+.955*fade))
			if row:ring(a,first+(row-1)*N,N,side<0.)
		a.bind_to(sk,"upperleg"+suffix)
		var calf:=sk.find_bone("lowerleg"+suffix)
		for j in range(first,a.verts.size()):
			var p:Vector3=a.verts[j]
			# Both sides of the fabric should roll across the kneecap.
			# Spread the bend over more cloth behind the knee to avoid
			# folding the back of the trouser tube over itself.
			if p.y<.72:
				var width:=lerpf(.153,.092,smoothstep(-.072,.081,p.z))
				influence(a,j,calf,1.-smoothstep(.563-width,.563+width,p.y))
			else:
				# Ease the front into the pelvis earlier on a high step.
				# Keep the two sides fully welded along the inseam.
				var front:=smoothstep(-.112,.1,p.z)
				var seat:=smoothstep(.782-.073*front,1.008,p.y)
				var inseam:=(1.-smoothstep(.0,.082,absf(p.x)))*smoothstep(.789,.954,p.y)
				var t:=lerpf(seat,1.,inseam)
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
			if outfit==3:p.x*=1.-.048*(1.-smoothstep(1.007,1.15,p.y))
			var uv:=denim_uv(p,signf(x),x,outfit)
			var grain:=.046+.95*smoothstep(-.01,.57,z)
			if outfit==2:
				uv=Vector2(807.+p.x*339.,460.+(1.17-p.y)*316.)
			if outfit in [2,3]:grain*=.042+.925*smoothstep(1.009,1.070,p.y)
			if outfit==3:
				uv=Vector2(1327.+p.x*307.,440.+(1.16-p.y)*466.)
			if z<0. and outfit==0:
				uv=Vector2(773.+p.x*122.,520.+(p.y-1.008)*438.)
				grain=.046+.327*smoothstep(.22,.88,-z)
			next.append(a.verts.size())
			weave(a,p,tone.darkened(.12*(1.-smoothstep(-.86,.02,z))),uv,coverage*grain)
		for i in N:quad(a,last[i],last[(i+1)%N],next[i],next[(i+1)%N])
		last=next
	a.bind_to(sk,"hips")
	for i in range(waist,a.verts.size()):
		var p:Vector3=a.verts[i]
		influence(a,i,sk.find_bone("spine"),smoothstep(1.024,1.175,p.y))
	if outfit==1:
		# Tuck the trouser yoke below the wrap. Leave room behind the
		# high thigh on a stride, including at the two side seams.
		for i in range(begin,a.verts.size()):
			var p:Vector3=a.verts[i]
			var taper:=smoothstep(.817,.971,p.y)
			p.x*=1.-.226*taper
			p.z*=1.-.371*taper
			a.verts[i]=p
	tailor_normals(a,begin,face_start)
	for j in range(6,19):
		var i:int=tops[0]+j
		var k:int=tops[1]+j
		var normal:Vector3=(a.normals[i]+a.normals[k]).normalized()
		a.normals[i]=normal
		a.normals[k]=normal
	if outfit==3:
		# Rolled pocket welts, with a dark opening and two rows of topstitching.
		for side in [-1,1]:
			var first:int=a.verts.size()
			for j in 9:
				var t:=j/8.
				var cx:=.081+.092*t
				var cy:=1.154-.134*(1.-pow(1.-t,1.49))
				for i in 5:
					var d:=.006*(i-2)
					var x:float=side*(cx+d*(1.-t))
					var y:=cy+d*t
					var z:=surface(YOKE,x/(1.-.048*(1.-smoothstep(1.007,1.15,y))),y)
					z+=[.004,.012,.016,.013,.003][i]
					var ink:=tone.darkened(.48 if i<2 else .0)
					if i==3:ink=ink.lerp(STITCH,.82 if j%2==0 else .48)
					a.verts.append(Vector3(x,y,z))
					a.normals.append(Vector3(side*cx*3.,.21,1.).normalized())
					a.colors.append(ink)
					var k:int=a.verts.size()-1
					if i and j:quad(a,k-6,k-5,k-1,k,side<0)
			var rivet:int=a.verts.size()
			a.form(Vector3.ZERO,[[-.005,.011,.011],[.002,.012,.012],[.006,.009,.009],[.006,.0001,.0001]],COPPER,7)
			var b:=Basis(Vector3.UP,side*.73)*Basis(Vector3.RIGHT,PI*.5)
			for k in range(rivet,a.verts.size()):
				a.verts[k]=Vector3(side*.165,1.022,.054)+b*a.verts[k]
				a.normals[k]=b*a.normals[k]
				if k>=rivet+14:a.colors[k]=COPPER.lerp(CREAM,.45)
			a.bind_to(sk,"hips")
			for i in range(first,a.verts.size()):
				influence(a,i,sk.find_bone("spine"),smoothstep(1.024,1.175,a.verts[i].y))
	if outfit in [0,3]:
		# Stitch rear pockets onto the seat, continuing around each hip.
		for side in [-1,1]:
			var first:int=a.verts.size()
			var faces:int=a.indices.size()
			var width:=5 if outfit==3 else 11
			var rows:=4 if outfit==3 else 9
			for j in rows:
				var t:=float(j)/(rows-1)
				for i in width:
					var u:float=i*2./(width-1)-1.
					var x:float=.085*side+u*(.049-.005*t)
					var y:float=1.008+.112*t+.02*absf(u)*(1.-t)+side*.004*u
					var z:float=-surface(YOKE,x,y)-.006-.010*(1.-t)
					var edge:bool=i in [0,width-1] or j in [0,rows-1]
					var thread:=tone.lerp(STITCH,.59 if edge else .0)
					var uv:=Vector2(1304.+23.*u*side,497.-t*48.-absf(u)*10.*(1.-t))
					weave(a,Vector3(x,y,z),thread,uv,.78*coverage if outfit==0 else .0)
					var last_i:int=a.verts.size()-1
					if i and j:quad(a,last_i-width-1,last_i-width,last_i-1,last_i)
			tailor_normals(a,first,faces)
			a.bind_to(sk,"hips")
			for i in range(first,a.verts.size()):
				influence(a,i,sk.find_bone("spine"),smoothstep(1.024,1.175,a.verts[i].y))
	for side in [-1,1]:
		var first:int=a.verts.size()
		a.form(Vector3(.127*side,0,-.013),ROLL,Color("#edcda6"),20)
		for i in range(first,a.verts.size()):
			var p:Vector3=a.verts[i]
			var row:=int((i-first)/20)
			if outfit==3:p.y+=.177
			if outfit==2:
				p.y-=.006
				p.x=lerpf(p.x,side*.127,.104)
			if row==0 and outfit>0:
				# Fold the underside back over the lining instead of
				# ending in an open ring around the ankle.
				var lip:=.74 if outfit==3 else .85
				p.x=lerpf(.127*side,p.x,lip)
				p.z=lerpf(-.013,p.z,lip)
				p.y+=.003
				a.normals[i]=Vector3.DOWN
				a.colors[i]=a.colors[i].darkened(.32)
			var u:float=(p.x-.127*side)/.087
			var t:=clampf((.325-p.y+(.177 if outfit==3 else .0))/.082,0.,1.)
			p.y+=u*.005*side+.0035*sin(u*3.1+side*.4)
			a.verts[i]=p
			var uv:Vector2=[Vector2(810.+54.*side+u*26.,775.+t*25.),Vector2(230.+u*21.,783.+t*23.),Vector2(693.+u*24.,818.+t*14.),Vector2(1225.+u*22.,732.+t*26.)][outfit]
			a.paint(i,uv,.78 if outfit!=2 else .25)
			if outfit>0:
				# Softened creases tuck the denim into a folded edge. The
				# beekeeper wears a shorter, gathered rib-knit at the ankle.
				var shade:float=[.47,.26,.09,.024,.0,.033,.16,.41][row]
				if outfit==2:
					shade+=.104*cos(PI*(i-first))
					p.y=.246+.71*(p.y-.245)
					a.verts[i]=p
				a.colors[i]=Color("#f8e5cb" if outfit!=2 else "#f5d2ac").darkened(shade)
				a.dye[i].x=.26 if outfit==2 else .33
			if outfit==0:
				# A shadow inside the rolled lip keeps the fold legible.
				var ring_id:=int((i-first)/20)
				a.colors[i]=Color("#edcda6").darkened([.43,.2,.05,.0,.0,.05,.09,.43][ring_id])
				if ring_id in [0,1,7]:a.paint(i,uv,.22)
		if outfit==3:
			var shin:int=a.verts.size()
			a.form(Vector3(.125*side,0.,-.012),[[.126,.019,.021],[.157,.029,.031],[.192,.034,.037],[.232,.034,.037],[.287,.039,.043],[.362,.045,.052],[.428,.053,.058],[.473,.051,.056],[.481,.05,.05]],Color("#ffb17e"),10)
			for k in range(shin,a.verts.size()):
				a.colors[k]=Color("#ffb687").darkened(.22*smoothstep(.372,.45,a.verts[k].y)+.22*(1.-smoothstep(.168,.198,a.verts[k].y)))
				a.paint(k,Vector2.ZERO,0.,.51)
		var lower:=".l" if side>0. else ".r"
		a.bind_to(sk,"lowerleg"+lower)
		if outfit==3:
			for k in range(first+ROLL.size()*20,a.verts.size()):
				influence(a,k,sk.find_bone("foot"+lower),1.-smoothstep(.115,.171,a.verts[k].y))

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
	a.form(Vector3.ZERO,[[-.006,.6*s,.6*s],[-.002,s,s],[.004,s,s],[.007,.85*s,.85*s],[.005,.68*s,.68*s],[.007,.0001,.0001]],COPPER,12)
	var b:=Basis(Vector3.UP,tilt)*Basis(Vector3.RIGHT,PI*.5)
	for i in range(start,a.verts.size()):
		var point:Vector3=b*a.verts[i]
		a.verts[i]=p+point
		a.normals[i]=b*a.normals[i]
		var sheen:=smoothstep(-s*.5,s*.66,point.y-point.x*.42)
		var row:=int((i-start)/12)
		var gold:=COPPER.darkened(.18).lerp(CREAM,sheen*.58)
		if row==3:gold=gold.lightened(.20)
		elif row in [1,4]:gold=gold.darkened(.25)
		elif row==5:gold=COPPER.lightened(.16)
		a.colors[i]=gold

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
		if outfit==1 and p.y>1.43 and p.z>0.:
			# Recess the backing inside the V so no pink strip cuts across the throat.
			p.z-=.022*smoothstep(1.43,1.504,p.y)*(1.-smoothstep(.043,.068,absf(p.x)))
			a.verts[i]=p
		elif outfit!=1 and p.y>1.477:
			# A shallow V lets the neckline disappear behind the silk collar.
			p.z-=.026*smoothstep(1.477,1.51,p.y)*(1.-smoothstep(.0,.063,absf(p.x)))
			a.verts[i]=p
	if outfit!=1:
		# The centre pleat follows the blouse up to the kerchief.
		for j in 4:
			var y:=1.405+.021*j
			for i in 3:
				var x:=(i-1)*.0024
				var z:=surface(SHIRT,x,y)+(.002 if i==1 else .0007)
				weave(a,Vector3(x,y,z),linen.darkened(.29 if i==1 else .17),Vector2(748.,297.),.24*tint)
				var end:int=a.verts.size()-1
				a.normals[end]=Vector3(x*22.,.22,1.).normalized()
				if j and i:quad(a,end-4,end-3,end-1,end,true)
	if outfit==1:
		# The silk crosses below the throat. Continue the neck to the
		# crossing rather than leaving a high pink shirt between the folds.
		for row in 9:
			var f:=row/8.
			var y:=lerpf(1.377,1.523,f)
			for j in 9:
				var u:float=(j-4)*.25
				var x:=u*(.003+.066*f-.035*smoothstep(.74,1.,f))
				var z:=surface(SHIRT,x,y)+.0023-.021*smoothstep(1.491,1.523,y)
				var shade:=.09*absf(u)+.14*smoothstep(.62,1.,f)
				weave(a,Vector3(x,y,z),Color("#f8a77c").darkened(shade),Vector2.ZERO,0.)
				var n:int=a.verts.size()-1
				a.normals[n]=Vector3(x*5.,.13,1.).normalized()
				a.paint(n,Vector2.ZERO,0.,.39)
				if row and j:quad(a,n-10,n-9,n-1,n,true)
		for side in [-1,1]:
			for i in range(25):
				var t:=i/24.
				var y:=lerpf(1.527,1.205,t)
				var x:float=side*lerpf(.078,-.105,t)
				if y>1.49:x*=1.-.36*smoothstep(1.49,1.527,y)
				if side<0 and t>.425:break
				for k in 5:
					var u:=x+(k-2)*.0129
					y=lerpf(1.527,1.205,t)
					if side<0 and t>.36:u=lerpf(u,.017,smoothstep(.35,.461,t))
					var z:float=surface(SHIRT,u,y)+.0085+.003*side+.0015*sin(k*PI*.25)
					# Roll the silk around the base of the neck. Tuck both
					# squared ends down inside the rear shoulder seam.
					var rim:=smoothstep(1.472,1.527,y)
					var across:float=(k-2.)*.5
					if rim>0.:
						u=lerpf(u,side*(.053+.008*across*side),rim)
						z=lerpf(z,-.012+.009*across*side,rim*rim)
						y=lerpf(1.527,1.205,t)+.008*rim*(1.-absf(across))
					var trim:=Color("#aa5351") if k in [0,4] else (Color("#ffe6c4") if k<=2 else Color("#ed998d"))
					var shade:=.09 if k in [1,3] else .0
					if side<0:shade+=.27*(1.-smoothstep(.0,.072,absf(t-.5)))
					weave(a,Vector3(u,y,z),trim.darkened(shade),Vector2.ZERO,0.)
					var j:int=a.verts.size()-1
					a.normals[j]=Vector3(3.*u,.2,1.).normalized()
					if i and k:quad(a,j-6,j-5,j-1,j)
		kimono(a,sk,linen)
		sash(a)
	else:
		var bib:=denim if outfit!=2 else Color("#d5923f")
		for pocket in [false,true]:
			var first:int=a.verts.size()
			var faces:int=a.indices.size()
			for j in 10:
				# A narrow top row holds the gold selvedge of the bib.
				var t:=j/9. if pocket else minf(j/8.*.988,1.)
				for i in 17:
					var u:float=(i-8)*.125
					var y:=1.183+t*.225
					var x:=u*(.110+.006*sin(PI*t)-.004*t)
					if pocket:
						y=1.252+.109*t+.024*pow(absf(u),2.45)*(1.-t)
						x=u*.061
					var z:=surface(SHIRT,x,y)+(.012 if pocket else .005)
					var edge:bool=j==9 or i in [0,16] or (pocket and j==0)
					var paint:Color=bib.lightened(.077 if edge else .0)
					var px:=Vector2(817.+u*42.,clampf(913.-y*435.,302.,388.))
					if outfit==0:
						if not pocket:
							# Keep the centre seam continuous without duplicating the patch.
							px=Vector2(773.+22.*u,lerpf(610.,523.,t))
						else:px=Vector2(816.5+u*26.,clampf(913.-435.*y,322.,368.))
					elif outfit==2:
						px=Vector2(811.+u*26.,371.-t*61.) if pocket else Vector2(774.+u*3.,362.-t*47.)
					elif outfit==3:
						px=Vector2(1333.+u*26.,400.-t*67.) if pocket else Vector2(1299.+u*3.,391.-t*48.)
					var ink:=minf(.98,coverage*(1.15 if pocket else .76))
					if not pocket and outfit==0:
						# Set the denim a touch darker under the straps.
						paint=bib.darkened(.12+.14*smoothstep(.69,.93,absf(u)))
					if not pocket and j==9:
						paint=bib.lerp(STITCH,.76)
						ink*=.12
					weave(a,Vector3(x,y,z),paint,px,ink)
					if j and i:
						var n:int=a.verts.size()-1
						quad(a,n-18,n-17,n-1,n,true)
			tailor_normals(a,first,faces)
		if outfit==0:
			# Run the denim grain through a shadowed flat-felled seam.
			# Keep the thread close in value to the cloth at play distance.
			for ends in [Vector2(1.207,1.254),Vector2(1.36,1.406)]:
				for j in 4:
					var y:=lerpf(ends.x,ends.y,j/3.)
					for i in 5:
						var x:=(i-2)*.00165
						var z:=surface(SHIRT,x,y)+(.007 if i==2 else .006)
						var seam:=denim.darkened(.31 if i==2 else .12)
						if i in [1,3]:seam=seam.lerp(STITCH,.19)
						var uv:=Vector2(773.+200.*x,610.-87.*(y-1.183)/.225)
						weave(a,Vector3(x,y,z),seam,uv,coverage*.48)
						var end:int=a.verts.size()-1
						a.normals[end]=Vector3(x*38.,.055,1.).normalized()
						if j and i:quad(a,end-6,end-5,end-1,end,true)
		for side in [-1,1]:
			strap(a,side,denim if outfit!=2 else Color("#8a4827"))
			var x:float=.084*side
			button(a,Vector3(x,1.391,surface(SHIRT,x,1.391)+.011),.019,.3*side)
	var first:int=a.verts.size()
	a.form(Vector3.ZERO,BAND,denim.darkened(.08) if outfit!=2 else Color("#763916"),28)
	for i in range(first,a.verts.size()):
		var p:Vector3=a.verts[i]
		var px:Vector2=[Vector2(817.+p.x*136.,391.+(1.206-p.y)*300.),Vector2(276.+p.x*120.,376.+(1.205-p.y)*395.),Vector2(812.+p.x*233.,429.+(1.205-p.y)*439.),Vector2(1318.+p.x*137.,413.+(1.205-p.y)*360.)][outfit]
		# The buckle is on the front, with an uninterrupted leather
		# band around the hips and beneath the crossed braces.
		var belt_ink:=coverage*smoothstep(-.032,.053,p.z) if outfit==2 else coverage
		a.paint(i,px,belt_ink)
		if outfit==1:
			# The obi wraps over both panels, including the vent.
			var j:=int((i-first)/28)
			var fold:=sin(j*2.15+.77*p.x)
			a.colors[i]=Color("#98203f").darkened(.14*fold+.12 if j in [0,1,7,8] else .15*fold)
			a.dye[i].x=.055
			a.verts[i]=Vector3(p.x*(1.138+.017*fold),1.186+1.37*(p.y-1.179)+p.x*.05,p.z*(1.22+.023*fold))
		if outfit==0 and coverage>.5:
			var band_row:=int((i-first)/28)
			var thread:=band_row in [2,6]
			a.colors[i]=denim.darkened(.18 if band_row in [0,1,7,8] else .03)
			if thread:a.colors[i]=denim.lerp(STITCH,.61)
			a.paint(i,Vector2(773.+p.x*146.,596.-(p.y-1.155)*435.),.04 if thread else .59)
			p.y+=.004*pow(absf(p.x)/.14,2.)
			a.verts[i]=p
	if outfit in [0,3]:
		for side in [-1,1]:button(a,Vector3(.077*side,1.182,.087),.014,side*.44)
	if outfit in [1,2]:
		for side in [-1,1]:
			var p:=Vector3(.102*side,1.415,.111) if outfit==1 else Vector3(.093*side,1.435,.085)
			var width:=.021 if outfit==1 else .018
			for i in [-1,1]:
				a.shape("box",p+Vector3(.0,i*.015,.0),Vector3(width*2.,.005,.007),COPPER.lightened(.12),Vector3(.0,side*.23,.0))
				a.shape("box",p+Vector3(i*width,0.,-side*i*.005),Vector3(.006,.035,.008),COPPER)
			a.shape("box",p+Vector3(0.,.008,.003),Vector3(.005,.021,.006),COPPER)
	if outfit in [0,1,3]:
		for side in [-1,1]:
			shoulder_leather(a,side,outfit==1)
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

static func shoulder_leather(a,side:int,over_silk:bool)->void:
	var path:=[[.115,1.306,-.128],[.119,1.345,-.10],[.12,1.428,-.078],[.122,1.48,-.049],[.12,1.494,-.023],[.119,1.497,.0],[.118,1.49,.031],[.116,1.475,.055],[.113,1.44,.073],[.112,1.39,.082],[.113,1.334,.067],[.126,1.289,.039],[.130,1.26,-.017],[.126,1.232,-.075],[.111,1.223,-.168]]
	if over_silk:
		# Arch around the kimono sleeve before rolling under the arm.
		# All samples must use the same path for both sides of their tangent.
		path=[[.115,1.306,-.128],[.119,1.345,-.10],[.12,1.428,-.078],
			[.118,1.496,-.065],[.115,1.511,-.029],[.111,1.518,.008],
			[.105,1.514,.055],[.103,1.491,.088],[.101,1.44,.104],
			[.102,1.39,.104],[.107,1.334,.096],[.121,1.289,.071],
			[.138,1.26,-.013],[.136,1.232,-.075],[.111,1.223,-.168]]
	var first:int=a.verts.size()
	for i in path.size():
		var p=path[i]
		var prev=path[maxi(0,i-1)]
		var next=path[mini(path.size()-1,i+1)]
		var across:=Vector3(0,prev[2]-next[2],next[1]-prev[1]).normalized()
		# As the strap rolls under the arm its wide axis turns from
		# transverse over the shoulder to upright along the ribs.
		var turn:=smoothstep(10.,12.,float(i))*PI*.5
		var width:=Vector3.RIGHT*cos(turn)-side*across*sin(turn)
		var depth:=across*cos(turn)+side*Vector3.RIGHT*sin(turn)
		for k in 8:
			var t:=TAU*k/8.
			var at:=Vector3(p[0]*side,p[1],p[2])+width*(.021 if over_silk else .014)*cos(t)+depth*.0045*sin(t)
			var thread:=Color("#7c3d22") if k%2==0 else Color("#bc7840")
			weave(a,at,thread,Vector2.ZERO,0.)
			a.normals[a.verts.size()-1]=(depth*sin(t)+width*.32*cos(t)).normalized()
		if i:ring(a,first+8*(i-1),8)

static func neckwear(a,sk:Skeleton3D,red:Color,outfit:int)->void:
	var start:int=a.verts.size()
	a.form(Vector3.ZERO,[[1.449,.061,.057],[1.499,.052,.054],[1.531,.044,.047],[1.561,.043,.045],[1.598,.047,.05],[1.65,.054,.058]],Color("#ffb189"),20)
	a.bind_to(sk,"neck")
	# Warm reflected colour from the scarf, falling off under the jaw.
	for i in range(start,a.verts.size()):
		var h:float=a.verts[i].y
		var shade:=smoothstep(1.496,1.608,h)
		a.colors[i]=Color("#f8a77c").lerp(Color("#9a4733"),.67*shade)
		a.paint(i,Vector2.ZERO,0.,.39)
		influence(a,i,sk.find_bone("head"),smoothstep(1.55,1.638,h))
	if outfit==1:return
	if outfit==2:
		var hood:=Color("#ffe6bd")
		a.form(Vector3(0,0,-.041),[[1.32,.014,.032],[1.351,.088,.089],[1.412,.124,.119],[1.46,.141,.129],[1.508,.138,.118],[1.535,.092,.085],[1.526,.042,.044]],hood,26)
		var collar:int=a.verts.size()
		var first_tri:int=a.indices.size()
		a.form(Vector3.ZERO,[[1.435,.084,.085],[1.446,.111,.098],[1.469,.124,.098],[1.493,.114,.091],[1.505,.094,.087],[1.525,.08,.079],[1.537,.066,.056]],hood,24)
		for i in range(collar,a.verts.size()):
			var p:Vector3=a.verts[i]
			var fold:=int((i-collar)/24)
			var gap:=smoothstep(.0,.065,p.z)*(1.-smoothstep(.0,.088,absf(p.x)))
			p.y+=.115*absf(p.x)-gap*(.013+.0063*fold)
			p.z+=.003*sin(PI*fold*.68)
			a.verts[i]=p
			a.colors[i]=hood.darkened(.11+.165*gap+.078*sin(PI*fold*.68))
		tailor_normals(a,collar,first_tri)
		a.shape("box",Vector3(0,1.438,.095),Vector3(.013,.079,.024),Color("#855027"))
		a.shape("post",Vector3(0,1.457,.113),Vector3(.026,.037,.019),COPPER)
		a.puff(Vector3(0,1.469,.119),Vector3(.014,.015,.013),Color("#ffe6a3"))
		a.bind_to(sk,"chest")
		return
	# The scarf folds down towards the knot at the breastbone.
	var scarf:int=a.verts.size()
	var rows:=[[1.477,.059,.059],[1.483,.083,.086],[1.496,.091,.092],[1.508,.087,.089],
		[1.516,.082,.084],[1.528,.075,.079],[1.543,.064,.065],[1.550,.056,.055],[1.549,.040,.043]]
	var claret:=red.darkened(.151 if outfit==0 else .015)
	var first_face:int=a.indices.size()
	a.form(Vector3.ZERO,rows,claret,32)
	for i in range(scarf,a.verts.size()):
		var p:Vector3=a.verts[i]
		var j:=int((i-scarf)/32)
		var front:=maxf(.0,sin(TAU*((i-scarf)%32)/32.))
		var fold:=front*front
		p.y-=(.017+.043*j/8.)*fold+.008*(1.-front)
		p.y+=p.x*(.082-.19*front)
		p.z+=.008*fold
		a.verts[i]=p
		var occlusion:float=[.52,.62,.97,1.08,.88,.98,1.10,.81,.45][j]
		occlusion*=1.-.4*fold*exp(-absf(p.x)*48.)
		a.colors[i]=claret*Color(occlusion,occlusion,occlusion)
	tailor_normals(a,scarf,first_face)
	# Rolled, pointed kerchief ends with a raised ridge along the centre.
	for side in [-1,1]:
		var first:int=a.verts.size()
		for i in 9:
			var t:=float(i)/8.
			var bulge:=pow(maxf(0.,sin(PI*t)),.76)
			var w:=.001+.023*bulge
			for k in 12:
				var theta:=TAU*k/12.
				var u:=cos(theta)
				var v:=-sin(theta)
				var x:float=side*(.004+.063*t)+u*w*.75
				var y:float=1.489-(.064+.002*side)*t+u*w*.65*side
				var z:=surface(SHIRT,x,y)+.020-.009*t+.012*v*bulge-.004*absf(u)*bulge
				var pigment:=claret.lightened(.15*maxf(0.,v)*(1.-absf(u)))
				pigment=pigment.darkened(.08*t+.22*(1.-smoothstep(.04,.44,t))+.22*absf(u))
				weave(a,Vector3(x,y,z),pigment,Vector2.ZERO,0.)
				a.normals[a.verts.size()-1]=Vector3(.68*u,.62*side*u,v).normalized()
			if i:ring(a,first+(i-1)*12,12)
	var knot:int=a.verts.size()
	a.puff(Vector3(-.002,1.488,.101),Vector3(.036,.045,.037),claret,.18)
	for i in range(knot,a.verts.size()):
		var p:Vector3=a.verts[i]
		var crease:=sin(310.*(p.x+.18*(p.y-1.488)))
		a.colors[i]=claret.darkened(.05-.26*crease)
	a.bind_to(sk,"chest")

static func build(a,sk:Skeleton3D,denim:Color,linen:Color,shoe:Color,red:Color,outfit:int,custom:Array)->void:
	var shade:Color=[denim,Color("#343342"),Color("#e4c49d"),denim][outfit] if custom[2]<0 else denim
	var amount:=.90 if custom[2]<0 else .13
	trousers(a,sk,outfit,shade,amount)
	blouse(a,sk,outfit,linen,denim,amount,.72 if custom[1]<0 else .1)
	neckwear(a,sk,red,outfit)
	Limbs.build(a,sk,outfit,custom,linen,shoe)

# Overlapping skirt panels with a vent and folded contrast edge. Sorted
# by anatomical position, with the waist following the spine.
static func kimono(a,sk:Skeleton3D,linen:Color)->void:
	var start:int=a.verts.size()
	var shape:=[[.899,.23,.153],[.907,.228,.151],[.94,.217,.146],[1.016,.192,.135],[1.084,.165,.124],[1.147,.146,.11],[1.205,.127,.097]]
	for j in shape.size():
		var row:Array=shape[j]
		for k in 37:
			var u:=k/36.
			var slit:=.105*(1.-smoothstep(.92,1.097,row[0]))
			var t:=lerpf(slit,TAU-slit,u)-.326
			var x:float=sin(t)*row[1]
			var y:float=row[0]+.196*x+.014
			var sweep:=1.-smoothstep(.947,1.173,y)
			var z:float=cos(t)*row[2]*(1.+.117*sweep)
			z+=.004*sweep*sin(7.*t+.92)+.009*sweep*exp(-k*k*.44)
			z-=.005*sweep*exp(-.30*(k-36.)*(k-36.))
			var colour:=linen.darkened(.05+.18*(.5+.5*sin(t*4.1+2.*y)))
			if j==0 or k==0 or k==36:colour=Color("#b14652")
			if j==1:colour=linen.lightened(.13)
			var idx:int=a.verts.size()
			var ink:=.89*smoothstep(-.056,.027,x)*smoothstep(.0,.09,z)
			ink*=1.-smoothstep(.126,.172,x)*smoothstep(.966,1.059,y)
			ink*=1.-smoothstep(1.077,1.143,y)
			if j<2:ink*=.12
			weave(a,Vector3(x,y,z),colour,Vector2(319.+x*360.,527.-(y-.917)*388.),ink)
			a.normals[idx]=Vector3(sin(t),.32,cos(t)).normalized()
			if j==1 or k in [1,35]:
				a.colors[idx]=linen.lightened(.23)
				a.dye[idx].x=.21
			if j and k:quad(a,idx-38,idx-37,idx-1,idx,true)
	a.bind_to(sk,"hips")
	var spine:=sk.find_bone("spine")
	for i in range(start,a.verts.size()):influence(a,i,spine,smoothstep(.993,1.165,a.verts[i].y))


# Rolled loops, pleated tails and a wrapped knot, all skinned into the sash.
static func sash(a)->void:
	var silk:=Color("#94233d")
	for side in [-1,1]:
		var start:int=a.verts.size()
		var faces:int=a.indices.size()
		# Follow the fold from the knot into the loop and back out.
		for j in 11:
			var t:=float(j)/10.
			var rise:=maxf(.0,sin(PI*t))
			var bulge:=.012+.023*pow(rise,.72)
			var y:=1.179-.012*t-.039*sin(PI*t*.96)
			var x:float=-.072+side*(.004+.013*t+.072*rise)
			var z:float=.134+.028*cos(PI*t)+.011*side*rise
			for i in 12:
				var u:=cos(TAU*i/12.)
				var w:=sin(TAU*i/12.)
				var pinch:float=.062*rise*side*u
				var crease:=.0038*cos(4.5*u+t*4.)
				var p:=Vector3(x+pinch*.33-.012*w*rise*side,y+bulge*u,z+.008*w*cos(PI*t)+crease)
				var col:=silk.lightened(.09+.18*maxf(0.,w)).darkened(.14-.225*cos(4.5*u+t*2.)+.1*t)
				weave(a,p,col,Vector2.ZERO,0.)
			if j:ring(a,start+(j-1)*12,12,side>0)
		tailor_normals(a,start,faces)
		start=a.verts.size()
		faces=a.indices.size()
		# The hanging ribbons move clear of the skirt near its raised edge.
		for j in 9:
			var t:float=[.0,.165,.33,.495,.66,.82,.955,.984,1.][j]
			var x:float=-.072-.062*t+side*(.007+.044*t)+.006*sin(3.1*t)
			var y:float=1.173-(.213+.022*side)*t
			var z:float=.132+.05*t+.009*sin(5.3*t)+.013*side*t
			for k in 12:
				var u:float=[-1.,-.92,-.59,.0,.59,.92,1.,.92,.59,.0,-.59,-.92][k]
				var v:=1. if k<6 else -1.
				var dx:float=u*(.018+.016*smoothstep(.0,.57,t))
				var p:=Vector3(x+dx,y-.28*dx+.009*t*u*side,z+.008*cos(4.*u+.25+t)+dx*.49+.0035*v)
				var col:=silk.darkened(.053-.155*cos(4.*u+.25+t)+.20*(1.-t))
				if k in [1,5,7,11] or j==7:col=col.lightened(.106)
				weave(a,p,col,Vector2.ZERO,0.)
			if j:ring(a,start+(j-1)*12,12,true)
		Limbs.cap(a,a.verts.size()-12,12,true)
		tailor_normals(a,start,faces)
	var knot:int=a.verts.size()
	a.form(Vector3(-.072,0.,.158),[[1.145,.016,.012],[1.149,.021,.022],[1.174,.024,.021],[1.198,.022,.021],[1.203,.017,.016],[1.204,.001,.001]],silk,14)
	for i in range(knot,a.verts.size()):
		var p:Vector3=a.verts[i]
		var crease:=sin(276.*(p.x-.32*(p.y-1.17)))
		a.colors[i]=silk.lightened(.097).darkened(.18*crease)
		p.z+=.0023*crease
		a.verts[i]=p
