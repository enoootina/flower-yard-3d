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

# A pointed blade with a bowed outline. Store the signed distance from the
# central vein in the unused alpha of the opaque vertex colour. This keeps
# the vein on the leaf when it bends, without adding material slots or UVs.
static func garden_leaf(b,p:Vector3,a:float,length:float,w:float,rise:float,dye:Color)->void:
	var d:=axis(a)
	var crosswise:=Vector3(-d.z,0,d.x)
	var base:int=b.verts.size()
	var n:=Vector3.UP-d*rise/length
	var bow:=w*(.76+.14*cos(a*3.1))
	var curl:=sin(a*4.34)*.21
	point(b,p,n-d*.81,Color(dye.darkened(.53),.56))
	for band in 3:
		var t:float=[.219,.469,.724][band]
		var mid:=p+d*length*t+Vector3.UP*(rise*t+bow*sin(PI*t))
		mid+=crosswise*curl*length*t*t
		var forward:=n-d*bow/length*2.67*cos(PI*t)
		for j in [-1,0,1]:
			var width:float=w*[.79,1.,.844][band]
			var v:Vector3=mid+crosswise*j*width-Vector3.UP*(absf(j)*.307+curl*j)*width
			var normal:Vector3=forward+crosswise*(j*.65+curl)
			var color:=dye.lerp(Color("#a9c45e"),t*.26+(.061 if j==0 else .0)).darkened(.174*(1.-t)+.055*absf(j))
			point(b,v,normal,Color(color,.56+.3*j))
	# Round both shoulders before tapering to a short pointed end.
	var late:=p+d*length*.897+crosswise*curl*length*.805+Vector3.UP*(rise*.897+bow*.184)
	for j in [-1,1]:
		var color:=dye.lerp(Color("#a9c45e"),.24)
		point(b,late+crosswise*j*w*.43,n+d*.745+crosswise*j*.356,Color(color,.56+.3*j))
	point(b,p+d*length+crosswise*curl*length+Vector3.UP*rise,n+d*.88,Color(dye.lerp(Color("#b8c252"),.355),.56))
	for j in 2:
		b.indices.append_array(PackedInt32Array([base,base+1+j,base+2+j,base+7+j,base+10+j,base+8+j]))
		cell(b,base+j+1,3)
		cell(b,base+j+4,3)
	b.indices.append_array(PackedInt32Array([base+8,base+10,base+12,base+8,base+12,base+11]))

static func foliage(b,low:bool)->void:
	for ring in (1 if low else 3):
		var count:int=15 if low else [9,7,6][ring]
		for i in count:
			var a:=TAU*i/count+.38*ring+.088*cos(i*2.7)
			var p:=axis(a)*(.18 if not low else .13)+Vector3.UP*(.05+ring*.149)
			var dye:=Color("#12453a").lerp(Color("#809e38"),.287+.225*cos(i*2.63)+.104*ring)
			if low:dye=dye.darkened(.19)
			var lift:=.031 if low else .095+ring*.096+.096*sin(i*1.72)
			var reach:=.51 if low else .675-ring*.099
			garden_leaf(b,p,a,reach+.064*sin(i),(.151 if low else .22)+.019*cos(i),lift,dye)

# Build an overlapping petal as three arcs around the axis of the bloom.
# The shoulder rolls towards the centre above the widest part of the cup.
# The lip has a shallow notch and drops on both sides, with an asymmetric
# twist so neighbouring petals pass in front of one another like shingles.
static func peony_petal(b,p:Vector3,frame:Basis,a:float,ring:int,count:int,size:float,blush:float)->void:
	var wave:=sin(2.27*a+ring*3.)
	var top:float=[.13,.185,.228,.248][ring]*size*(1.+.053*wave)
	var radius:float=[.314,.247,.179,.114][ring]*size*(1.+.041*cos(3.28*a))
	var cream:=Color("#ffddae")
	var root:=Color("#a53b5b").lerp(cream,blush*.68)
	var middle:=Color("#db5175").lerp(cream,blush*.88+.046*(1.+wave))
	var high:=Color("#f9879a").lerp(cream,blush+.051*(1.+wave))
	var lip:=Color("#ffc8c9").lerp(Color("#fff1d2"),blush)
	var start:int=b.verts.size()
	point(b,p+frame*axis(a)*radius*.05,frame.y,Color(root,.025))
	for row in 3:
		var t:float=[.326,.663,1.][row]
		var w:float=[1.16,1.365,1.132][row]*PI/count
		var pigment:Color=[root.lerp(middle,.43),middle.lerp(high,.31),high.lerp(lip,.52)][row]
		var r:float=[.693,.963+.014*ring,.986-.047*ring][row]
		var columns:=7 if row==2 else 5
		for j in columns:
			var u:=2.*j/(columns-1)-1.
			var theta:=a+w*u+.103*t
			var radial:=frame*axis(theta)
			var tangent:=frame*axis(theta+PI*.5)
			var notch:=.012*cos(u*TAU+.36*wave)*t*t
			var off:=t*(1.-u*u*(.099+.127*t)+.062*u)-notch
			var v:=p+radial*radius*(r-(.068*u*u+.052*u)*t)+frame.y*top*off
			var slope:float=[.42,.916,1.21][row]+.122*ring
			var normal:=frame.y-radial*slope-tangent*(.32*u+.053*wave)
			var color:=pigment.darkened(.034*u*u).lightened(.011*sin(4.*u+.8*wave))
			point(b,v,normal,Color(color,.022+.19*t))
			if j==0:continue
			if row==0:b.indices.append_array(PackedInt32Array([start,start+j,start+j+1]))
			elif row==1:cell(b,start+j,5)
	# Five shoulder points to seven on the rolled lip. Link nearest
	# neighbours so the extra curved outline costs just two triangles.
	var left:=start+6
	var right:=start+11
	for step in [1,0,1,0,1,1,0,1,0,1]:
		if step==1:
			b.indices.append_array(PackedInt32Array([left,right,right+1]))
			right+=1
		else:
			b.indices.append_array(PackedInt32Array([left,right,left+1]))
			left+=1

# The tiny anthers use a pair of square pyramids, rather than a sphere
# per stamen. Their warm colour picks out the centre from across the yard.
static func peony_heart(b,p:Vector3,frame:Basis,s:float,depth:float)->void:
	var centre:=p+frame.y*depth*s
	b.shape("petal",centre,Vector3(.109,.065,.109)*s,Color("#fa8621"),frame.get_euler())
	for i in 8:
		var a:=i*TAU/8.
		var q:=centre+frame*(axis(a)*.047+Vector3.UP*(.024+.006*cos(i*2.)))*s
		var base:int=b.verts.size()
		point(b,q-frame.y*.044*s,-frame.y,Color("#d35412"))
		point(b,q+frame.y*.026*s,frame.y,Color("#fff5a2"))
		for j in 4:
			var d:=frame*axis(a+PI*.5*j)
			point(b,q+d*.015*s,d+frame.y*.57,Color("#ffb525") if j%2 else Color("#ffcf42"))
		for j in 4:
			var left:=base+2+j
			var right:=base+2+(j+1)%4
			b.indices.append_array(PackedInt32Array([base+1,left,right,base,right,left]))

# The violet has a broad lower lip and pale veins under the pollen.
# Poppies use the same fan with a crinkled rim and a dark basal blotch.
static func petal(b,k:int,p:Vector3,frame:Basis,a:float,size:float,blush:float)->void:
	var radial:=frame*axis(a)
	var across:=frame*axis(a+PI*.5)
	var up:=frame.y
	var h:=sin(2.27*a)
	var violet:=k==1
	var height:float=(.061 if violet else .143)*size*(1.+.129*h)
	var extent:float=(.276 if violet else .305)*size*(1.+.061*h)
	var span:float=(.134 if violet else .165)*size*(1.+.066*cos(a))
	var light:=Color("#e6d3ff") if violet else Color("#ffdade")
	var pigment:Color=FACE[k].lerp(light,blush*.72+.068*(1.+h))
	var edge:Color=LIP[k].lerp(light,blush)
	var valley:Color=ROOT[k].lerp(light,blush*.55)
	var start:int=b.verts.size()
	point(b,p+radial*.018*size,up,valley)
	for row in 3:
		var t:float=[.32,.718,1.][row]
		var width:float=[.613,1.,.817][row]
		var tone:=valley.lerp(pigment,smoothstep(.03,.63,t)).lerp(edge,.63*smoothstep(.72,1.,t))
		for j in 5:
			var u:float=(j-2)*.5
			var wing:float=absf(u)
			var crease:=.017*cos(u*5.) if violet else .046*cos(u*6.+a)
			var rim:=t*t*(.181*u*u+crease+.026*sin(3.*u+a))
			var lateral:=span*u*width
			var v:=p+radial*extent*(t-rim+.059*t*u)+across*lateral
			v+=up*(height*(t*t-rim*.45)+span*t*(u*u*.29+.093*u*h))
			var normal:=up-radial*(.156+t*(.24 if violet else .76))-across*(u*.47)
			var color:=tone.darkened(.075*wing).lightened(.025*sin(u*4.))
			if row==0 and j==2:color=color.lerp(Color("#fff3c2") if violet else Color("#3d1934"),.84)
			point(b,v,normal,color)
			if j==0:continue
			if row==0:b.indices.append_array(PackedInt32Array([start,start+j,start+j+1]))
			else:cell(b,start+(row-1)*5+j,5)

static func blossom(b,k:int,p:Vector3,size:float,frame:Basis,blush:=0.,solid:=false)->void:
	var start:int=b.indices.size()
	var close_up:=size>1.3 and not solid
	if k==0:
		var layers:PackedInt32Array=PackedInt32Array([10,8,6,4]) if close_up else PackedInt32Array([8,6,4])
		for layer in layers.size():
			var n:=layers[layer]
			for j in n:
				peony_petal(b,p,frame,j*TAU/n+layer*.53,layer,n,size,blush)
	else:
		var n:=5 if k==1 else 6
		for j in n:petal(b,k,p,frame,j*TAU/n,size,blush)
	# In the yard the wind shader is two-sided. Basket icons and stalls have
	# a single opaque material shared with their bodies, so add backs here.
	if solid:
		var stop:int=b.indices.size()
		for i in range(start,stop,3):
			b.indices.append(b.indices[i])
			b.indices.append(b.indices[i+2])
			b.indices.append(b.indices[i+1])
	if k==0:
		peony_heart(b,p,frame,size,.184 if close_up else .164)
		return
	var centre:Vector3=p+frame.y*size*(.054 if k==1 else .083)
	var color:Color=Color("#442739") if k==2 else CITRUS
	b.shape("petal",centre,Vector3(.126,.086,.126)*size,color,frame.get_euler())
	if k!=1:
		for i in 6:
			var dot:=centre+frame*(axis(i*TAU/6.)*.064+Vector3.UP*(.014+.009*cos(i*2.)))*size
			b.shape("petal",dot,Vector3(.028,.052,.028)*size,Color("#ffe079") if i%2 else Color("#ffa12d"),frame.get_euler())

static func peony_bud(b,at:Vector3,frame:Basis,s:float)->void:
	var top:=at+frame.y*.109*s
	b.shape("petal",top,Vector3(.171,.211,.171)*s,Color("#db587a"),frame.get_euler())
	for i in 5:
		var a:=TAU*i/5.
		var start:int=b.verts.size()
		for row in 4:
			var r:float=[.045,.114,.117,.038][row]
			var t:float=[.0,.38,.76,1.][row]
			var ink:Color=[Color("#9b3655"),Color("#db5579"),Color("#f58b9f"),Color("#ffbec6")][row]
			for j in 4:
				var u:=j*(2./3.)-1.
				var d:=frame*axis(a+.868*u+.18*t)
				var h:=.221*t*(1.-.11*u*u+.027*sin(a))
				var v:=at+(d*r*(1.-.088*u)+frame.y*h)*s
				point(b,v,d+frame.y*(t-.55)*2.1,Color(ink,.022+.19*t))
				if row>0 and j>0:cell(b,start+(row-1)*4+j-1,4)
		# A pointed green sepal follows each bud petal.
		var d:=frame*axis(a)
		var side:=frame*axis(a+PI*.5)
		var root:=at-frame.y*.016*s
		var tip:=at+(d*.126+frame.y*(.105+.018*cos(a*3.)))*s
		var mid:=at+d*.096*s+frame.y*.021*s
		var base:int=b.verts.size()
		point(b,root,d-frame.y,Color("#274d32"))
		point(b,mid-side*.062*s,d-side*.73,Color("#54833a"))
		point(b,mid+side*.062*s,d+side*.73,Color("#54833a"))
		point(b,tip,d+frame.y*.18,Color("#a3bc50"))
		cell(b,base,2)

static func bud(b,k:int,at:Vector3,frame:Basis,s:float)->void:
	if k==0:
		peony_bud(b,at,frame,s)
		return
	var top:=at+frame.y*.08*s
	b.shape("petal",top,Vector3(.164,.215,.164)*s,FACE[k],frame.get_euler())
	for i in 4:
		var turn:=frame*Basis(Vector3.UP,i*TAU/4.)*Basis(Vector3.FORWARD,.24)
		b.shape("petal",top+turn.x*.061*s,Vector3(.075,.176,.129)*s,FACE[k].lerp(LIP[k],.38+.10*(i%2)),turn.get_euler())
	b.shape("petal",at,Vector3(.153,.10,.153)*s,Color("#78a845"),frame.get_euler())

static func crown(b,k:int,closed:bool)->ArrayMesh:
	var offsets:=PackedVector2Array()
	var rhythm:=PackedVector2Array()
	var count:int=[7,9,5][k]
	for i in count:
		var a:=i*2.39996+k*.51
		var spread:float=.77*sqrt((i+.29)/count)
		var height:float=[.76,.468,.90][k]+.106*sin(2.*a)+.15*(1.-spread)
		if k==0:
			# One tall open peony, three smaller blooms and three buds
			# in the gaps. Heights and spacing keep the lips apart.
			a=[.21,2.01,4.32,.08,1.04,3.21,5.32][i]
			spread=[.048,.638,.683,.69,.759,.758,.733][i]
			height=[1.007,.816,.732,.638,.756,.821,.695][i]
		var p:=Vector3(cos(a)*spread,height,sin(a)*spread*.89)
		var root:=Vector3(p.x*.62,.055,p.z*.62)
		var stem:=p-root
		var basis:=Basis(Quaternion(Vector3.UP,stem.normalized()))
		b.shape("stalk",(root+p)*.5,Vector3(.042,stem.length(),.042),Color("#468349"),basis.get_euler())
		for j in (1 if k==1 else 2):
			if k==0:
				garden_leaf(b,root+stem*(.762-.268*j),a+PI*j+.62,.359,.135,.037,Color("#568538"))
			else:leaf(b,root+stem*(.59-.23*j),a+PI*j+.52,.35,.135,.118,Color("#6b9f47"))
		var hinge:int=b.verts.size()
		var frame:=Basis(Vector3.RIGHT,.16)*Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.40*spread)
		var s:float=(.843 if k==1 else 1.062)*(1.+.082*cos(i*3.94))
		if k==0:
			s=[1.555,1.319,1.165,1.055,1.355,1.031,1.19][i]
			frame=Basis(Vector3.RIGHT,.164)*Basis(Vector3.UP,-a)*Basis(Vector3.BACK,.62*spread)
		if closed or i==count-1 or (k==0 and i>=4):
			bud(b,k,p,frame,s if k==0 else .83)
		else:
			var tint:=.79 if k==0 and i==2 else .055*(i%3)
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
	var end:=p+(d*(.66+.374*cos(a*1.55))+Vector3.UP)*height
	var ink:=Color("#48773e").lerp(Color("#a9c45e"),.45+.374*sin(a))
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
	for i in (3 if bloom else 11):
		var a:=i*2.40
		var height:=.128+.168*fmod(i*.61,1.)
		var tip:=blade(b,axis(a)*(.078+.052*sin(a*1.72)),a,height,.014 if bloom else .017)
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
