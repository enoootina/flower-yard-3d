extends RefCounted
## Analytic fan-shaped petals, folded lanceolate leaves and meadow clumps.
## Each builder appends into the caller's single surface. The per-stem
## displacements encode the same hinge for all three whorls of a corolla.
const ROOT := [Color("#cc345b"),Color("#513089"),Color("#802433")]
const FACE := [Color("#ee5475"),Color("#9456d1"),Color("#f64232")]
const LIP := [Color("#ffc4bf"),Color("#d0a6ff"),Color("#ff9071")]
const CITRUS := Color("#ffc44d")

static func point(b,p:Vector3,n:Vector3,c:Color)->void:
	b.verts.append(p)
	b.normals.append(n.normalized())
	b.colors.append(c)

static func cell(b,start:int,width:int)->void:
	b.indices.append_array(PackedInt32Array([start,start+width,start+1,start+1,start+width,start+width+1]))

static func axis(a:float)->Vector3:
	return Vector3(cos(a),0,sin(a))

# The raised cross rib, folded sides and tapered tip are actual geometry.
static func leaf(b,p:Vector3,a:float,length:float,w:float,rise:float,dye:Color)->void:
	var d:=axis(a)
	var crosswise:=Vector3(-d.z,0,d.x)
	var base:int=b.verts.size()
	var n:Vector3=Vector3.UP-d*rise/length
	point(b,p,n-d*.65,dye.darkened(.44))
	for band in 2:
		var t:=.38+band*.33
		var mid:=p+d*length*t+Vector3.UP*(rise*t+w*(.70-.13*band))
		for j in [-1,0,1]:
			var v:Vector3=mid+crosswise*j*w*(1.-.24*band)-Vector3.UP*absf(j)*w*.36
			var normal:Vector3=n+d*(band-.75)*.88+crosswise*j*.64
			var color:=dye.lightened(.13 if j==0 else .015).darkened(.10*(1-band))
			point(b,v,normal,color)
	point(b,p+d*length+Vector3.UP*rise,n+d*.7,dye.lightened(.19))
	for j in 2:
		b.indices.append_array(PackedInt32Array([base,base+1+j,base+2+j,base+4+j,base+7,base+5+j]))
		cell(b,base+j+1,3)

static func foliage(b,low:bool)->void:
	for ring in (1 if low else 2):
		var count:=15 if ring==0 else 10
		for i in count:
			var a:=TAU*i/count+.25*ring+.07*cos(i*2.7)
			var p:=axis(a)*(.17 if not low else .13)+Vector3.UP*(.05+ring*.14)
			var dye:=Color("#245e46").lerp(Color("#91b941"),.29+.21*cos(i*2.63)+.22*ring)
			if low:dye=dye.darkened(.24)
			var lift:=.03 if low else .13+ring*.17+.095*sin(i*1.72)
			var reach:=.51 if low else .63-ring*.16
			leaf(b,p,a,reach+.064*sin(i),.18+.02*cos(i),lift,dye)

# Five vertices across the petal provide a notched, rounded lip and two
# shallow lateral folds. The inner rings stand upright and curl back in.
static func petal(b,k:int,p:Vector3,frame:Basis,a:float,ring:int,size:float,blush:float)->void:
	var radial:=frame*axis(a)
	var across:=frame*axis(a+PI*.5)
	var up:=frame.y
	var h:=sin(2.27*a+ring*3.)
	var y_max:float=[.099+.045*ring,.05,.11][k]*size*(1.+.102*h)
	var extent:float=[.279-.057*ring,.261,.295][k]*size*(1.+.059*h)
	var span:float=[.144-.023*ring,.125,.158][k]*size
	var light:=Color("#ffe6c5") if k==0 else Color("#ffdade")
	var pigment:Color=FACE[k].lerp(light,blush*.72+.068*(1.+h))
	var edge:Color=LIP[k].lerp(light,blush)
	var valley:Color=ROOT[k].lerp(light,blush*.55)
	var start:int=b.verts.size()
	var rings:=4 if k!=1 else 3
	for row in rings:
		var t:=row/float(rings-1)
		var dy:=t*t*(1.-.16*ring)+t*.16*ring
		var x:=t+sin(PI*t)*ring*.119
		var tone:=valley.lerp(pigment,smoothstep(.03,.63,t)).lerp(edge,.63*smoothstep(.72,1.,t))
		for j in 5:
			var u:float=(j-2)*.5
			var wing:float=absf(u)
			var rim:=t*t*(.145*u*u+.035*cos(u*5.)+.026*sin(3.*u+a))
			var lateral:=span*u*(.13+.87*sin(t*2.25))
			var v:=p+radial*extent*(.04+x-rim-.11*wing*t)+across*lateral
			v+=up*(y_max*(dy-rim*.45)+span*t*(u*u*.29+.093*u*h))
			var normal:=up-radial*(.17+t*(.24+.33*ring)) - across*(u*.36)
			if k==1:normal+=radial*.27
			point(b,v,normal,tone.darkened(.09*wing).lightened(.025*sin(u*4.)))
			if row>0 and j>0:cell(b,start+(row-1)*5+j-1,5)

static func blossom(b,k:int,p:Vector3,size:float,frame:Basis,blush:=0.,solid:=false)->void:
	var start:int=b.indices.size()
	var close_up:=size>1.3 and not solid
	for layer in ((4 if close_up else 3) if k==0 else 1):
		var n:int=([10,8,6,4] if close_up else [8,6,4])[layer] if k==0 else (5 if k==1 else 6)
		for j in n:
			petal(b,k,p,frame,j*TAU/n+layer*.53,layer,size,blush)
	# In the yard the wind shader is two-sided. Basket icons and stalls have
	# a single opaque material shared with their bodies, so add backs here.
	if solid:
		var stop:int=b.indices.size()
		for i in range(start,stop,3):
			b.indices.append(b.indices[i])
			b.indices.append(b.indices[i+2])
			b.indices.append(b.indices[i+1])
	var centre:Vector3=p+frame.y*size*[(.191 if close_up else .153),.054,.083][k]
	var color:Color=Color("#442739") if k==2 else CITRUS
	b.shape("petal",centre,Vector3(.126,.086,.126)*size,color,frame.get_euler())
	if k!=1:
		for i in 6:
			var dot:=centre+frame*(axis(i*TAU/6.)*.064+Vector3.UP*(.014+.009*cos(i*2.)))*size
			b.shape("petal",dot,Vector3(.028,.052,.028)*size,Color("#ffe079") if i%2 else Color("#ffa12d"),frame.get_euler())

static func bud(b,k:int,at:Vector3,frame:Basis,s:float)->void:
	var top:=at+frame.y*.08*s
	b.shape("petal",top,Vector3(.164,.215,.164)*s,FACE[k],frame.get_euler())
	for i in 4:
		var turn:=frame*Basis(Vector3.UP,i*TAU/4.)*Basis(Vector3.FORWARD,.24)
		b.shape("petal",top+turn.x*.061*s,Vector3(.075,.176,.129)*s,FACE[k].lerp(LIP[k],.38+.10*(i%2)),turn.get_euler())
	b.shape("petal",at,Vector3(.153,.10,.153)*s,Color("#78a845"),frame.get_euler())

static func crown(b,k:int,closed:bool)->ArrayMesh:
	var offsets:=PackedVector2Array()
	var rhythm:=PackedVector2Array()
	var count:int=[5,9,5][k]
	for i in count:
		var a:=i*2.39996+k*.51
		var spread:float=.77*sqrt((i+.29)/count)
		var height:float=[.76,.468,.90][k]+.106*sin(2.*a)+.15*(1.-spread)
		var p:=Vector3(cos(a)*spread,height,sin(a)*spread*.83)
		var root:=Vector3(p.x*.62,.055,p.z*.62)
		var stem:=p-root
		var basis:=Basis(Quaternion(Vector3.UP,stem.normalized()))
		b.shape("stalk",(root+p)*.5,Vector3(.042,stem.length(),.042),Color("#468349"),basis.get_euler())
		for j in (1 if k==1 else 2):
			leaf(b,root+stem*(.59-.23*j),a+PI*j+.52,.35,.135,.118,Color("#6b9f47"))
		var hinge:int=b.verts.size()
		var frame:=Basis(Vector3.RIGHT,.16)*Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.40*spread)
		var s:float=[1.53-i*.19,.843,1.062][k]*(1.+.082*cos(i*3.94))
		if closed or i==count-1:
			bud(b,k,p,frame,1.42 if k==0 else .83)
		else:
			var tint:=.55 if k==0 and i==2 else .06*(i%3)
			blossom(b,k,p,s,frame,tint)
		if not closed:
			offsets.resize(hinge)
			rhythm.resize(hinge)
			for idx in range(hinge,b.verts.size()):
				var v:Vector3=b.verts[idx]-p
				offsets.append(Vector2(v.x,v.z))
				rhythm.append(Vector2(v.y,.064*(i%5)))
	return b.finish(offsets,rhythm)

# One inexpensive curved ribbon per blade. The foot stays still in the wind.
static func blade(b,p:Vector3,a:float,height:float,w:float)->Vector3:
	var d:=axis(a)
	var side:=axis(a+PI*.5)
	var base:int=b.verts.size()
	var mid:=p+(d*.18+Vector3.UP*.65)*height
	var end:=p+(d*.65+Vector3.UP)*height
	var ink:=Color("#70a142").lerp(Color("#b3c857"),.44+.36*sin(a))
	for sign_value in [-1.,1.]:
		point(b,p+side*w*.58*sign_value,Vector3.UP*.73-d,ink.darkened(.29))
	for sign_value in [-1.,1.]:
		point(b,mid+side*w*sign_value,Vector3.UP-d*.43+side*.31*sign_value,ink)
	point(b,end,Vector3.UP-d*.27,ink.lightened(.20))
	cell(b,base,2)
	b.indices.append_array(PackedInt32Array([base+2,base+4,base+3]))
	return end

# Tiny flowers share a single fan around an ochre disc. At distance the
# pale scalloped silhouette still reads, unlike thin crossed quads.
static func daisy(b,p:Vector3,r:float,hue:Color)->void:
	var centre:int=b.verts.size()
	point(b,p+Vector3.UP*r*.31,Vector3.UP,CITRUS)
	for j in 5:
		var d:=axis(j*TAU/5.)
		var t:=axis(j*TAU/5.+PI*.5)
		point(b,p+(d*.22-t*.16+Vector3.UP*.18)*r,Vector3.UP,CITRUS)
		point(b,p+(d*.76-t*.42+Vector3.UP*.24)*r,Vector3.UP-t*.31,hue)
		point(b,p+(d+Vector3.UP*.35)*r,Vector3.UP+d*.32,hue.lightened(.20))
		point(b,p+(d*.76+t*.42+Vector3.UP*.24)*r,Vector3.UP+t*.31,hue)
		var left:=centre+1+j*4
		var right:=centre+1+((j+1)%5)*4
		b.indices.append_array(PackedInt32Array([centre,left,right,left,left+1,left+2,left,left+2,right,right,left+2,left+3]))

static func meadow(b,bloom:bool)->void:
	for i in (3 if bloom else 7):
		var a:=i*2.40
		var height:=.135+.124*fmod(i*.61,1.)
		var tip:=blade(b,axis(a)*.075,a,height,.014 if bloom else .024)
		if bloom:
			var c:Color=[Color("#fffdf4"),Color("#ffe3cf"),Color("#fff5fd")][i]
			daisy(b,tip,.075+.016*sin(i*3.2),c)

static func tree(b,k:int)->void:
	var oak:Color=[Color("#5f913f"),Color("#88ab45"),Color("#497b42"),Color("#2d7258")][k]
	var bark:Color=Color("#b79c72") if k==1 else Color("#754532")
	var v:=Vector3(.19,1.56,-.1)
	b.rod(Vector3.ZERO,v,.61,bark)
	b.rod(v,Vector3(-.2,3.98,.12),.44,bark)
	for j in 4:
		b.rod(Vector3.UP*.53,axis(j*1.52)*.65,.23,bark)
	if k==3:
		# Distinct stepped, swept branches. They catch the seasonal snow mask.
		for layer in 5:
			var width:=1.52-layer*.26
			var y:=1.32+layer*.81
			var top:=Vector3.UP*(y+1.79)
			for i in 12:
				var a:=i*TAU/12.+layer
				var next:=a+TAU/12.
				var shade:=oak.lightened(.04*layer+.064*(i%2))
				var base:int=b.verts.size()
				point(b,axis(a)*width+Vector3.UP*(y+.17*(i%2)),axis(a)+Vector3.UP*.45,shade.darkened(.19))
				point(b,top,Vector3.UP*.73+axis(a),shade.lightened(.22))
				point(b,axis(next)*width+Vector3.UP*(y+.17*((i+1)%2)),axis(next)+Vector3.UP*.45,shade)
				b.indices.append_array(PackedInt32Array([base,base+2,base+1]))
		return
	for i in 8:
		var a:=i*2.39996
		var p:=axis(a)*(1.08 if i<6 else .51)+Vector3.UP*(2.70+i*.30)
		var s:=1.-.18*sin(a)
		var tint:=oak.lightened(.025*i+.033*(i%3))
		if i<6:b.rod(v+Vector3.UP*(i*.19),p,.204,bark)
		b.orb(p,2.1*s,1.73*s,2.03*s,tint)
		# Irregular edge clusters and a few sculpted twig tips break up the
		# silhouette of distant trees without individual per-leaf draw calls.
		for j in 3:
			var angle:=a+(j-1)*1.30
			var lobe:=p+(axis(angle)*.77+Vector3.UP*(.33+.21*cos(angle)))*s
			b.shape("petal",lobe,Vector3(1.13,.97,1.14)*s,tint.lightened(.046*j))
			var tip:=lobe+(axis(angle)*.31+Vector3.UP*.32)*s
			for n in 3:
				leaf(b,tip,angle+(n-1)*1.11,.48*s,.147,.10*cos(angle*2.),tint.lightened(.071*n))
			if k==1 and j==1:daisy(b,tip+Vector3.UP*.14,.215,Color("#ffe1d1"))


# Lavender beside the distillery forms one tapered spray per waypoint.
# The shared path uses a single-sided surface, so give the blade undersides
# the same diffuse normal without creating a separate transparent material.
static func lavender(b,p:Vector3)->void:
	var angle:=p.x*3.57+p.z*1.72
	var start:int=b.indices.size()
	for i in 12:
		var a:=i*2.39996+angle
		var d:=axis(a)
		var green:=Color("#487755").lerp(Color("#87af69"),.32+.25*cos(a))
		leaf(b,p+Vector3.UP*.024+d*.035,a,.164+.058*cos(i),.041,.124+.074*sin(a*2.12),green)
	var stop:int=b.indices.size()
	for i in range(start,stop,3):
		b.indices.append_array(PackedInt32Array([b.indices[i],b.indices[i+2],b.indices[i+1]]))
	for i in 4:
		var a:=i*2.39996+angle
		var d:=axis(a)
		var stem:=d*(.133 if i else .035)+Vector3.UP*(.284+.065*sin(a)+(.062 if i==0 else 0.))
		var turn:=Basis(Quaternion(Vector3.UP,stem.normalized()))
		b.shape("stalk",p+stem*.5,Vector3(.021,stem.length(),.021),Color("#628657"),turn.get_euler())
		for j in 3:
			var col:=Color("#8b60bb").lerp(Color("#d3b2fb"),.43*j)
			var tip:=p+stem+turn.y*.043*j
			b.shape("petal",tip,Vector3(.094,.082,.087)*(1.-.145*j),col,turn.get_euler())
