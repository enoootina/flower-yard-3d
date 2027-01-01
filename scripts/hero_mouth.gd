extends RefCounted
## A continuous lip contour, rolled inside to form the oral cavity.
## All points are local to the head joint. Teeth and tongue live behind
## the opening in the same cached mesh and share the skin material.

# Horizontal allowance, upper/lower roll, upper/lower relief, tints,
# fraction of the studio lighting occluded by the lips.
const FOLDS:=[
	[.0090,.0090,.0100,.0000,-.0004,"f1a182","e99b7e",.0],
	[.0052,.0057,.0067,.0007,.0006,"e79479","e68d72",.0],
	[.0029,.0042,.0052,.0023,.0033,"de7860","e77b67",.0],
	[.0013,.0022,.0029,.0034,.0056,"c95d4c","ef8774",.0],
	[.0000,.0000,.0000,.0021,.0039,"913930","d85b53",.12],
	[-.0005,-.0010,-.0011,.0000,.0000,"6a2829","a43a40",.67],
	[.0007,-.0005,.0001,-.0052,-.0054,"4c1720","922f37",.94],
	[.0022,.0027,.0020,-.0140,-.0130,"451721","76242f",1.],
	[.0010,.0020,.0020,-.0250,-.0230,"39141f","511925",1.]]

# Resting lips meet in a soft seam. The inner fold must turn back
# before the opposite lip when the opening is this small.
const REST:=[
	[.0100,.0105,.0120,.0000,-.00045,"ef9f80","e99b7d",.0],
	[.0056,.0078,.0095,.0006,.0001,"e68f78","e68e75",.0],
	[.0029,.0056,.0070,.0019,.0020,"dd7661","ea8a75",.0],
	[.0013,.0028,.0038,.0029,.0034,"b95347","eb7e6a",.0],
	[.0000,.0000,.0000,.0020,.0021,"943f34","c4574c",.12],
	[-.0004,-.0002,-.0002,.0000,.0000,"692924","89312c",.67],
	[.0007,.0004,.0005,-.0052,-.0054,"4c1720","922f37",.94],
	FOLDS[7],FOLDS[8]]

static func point(a,p:Vector3,colour:Color,normal:Vector3,shade:float)->int:
	var index:int=a.verts.size()
	a.verts.append(p)
	a.normals.append(normal.normalized())
	a.colors.append(colour)
	# UV2.y above 1 is reserved for shadow inside the mouth.
	a.paint(index,Vector2.ZERO,0.,1.+shade)
	return index

static func sculpt(a,rim:PackedInt32Array,upper_steps:int,mood:String,skin:Callable)->void:
	var sad:=mood=="sad"
	var joy:=mood=="joy"
	var sip:=mood=="sip"
	var resting:=not sad and not joy
	var folds:=REST if resting else FOLDS
	var half:=.031 if sad else (.0405 if joy else .0315)
	var corner:=.053 if sad else (.077 if joy else .072)
	var high:=.062 if sad else (.069 if joy else .0634)
	var low:=.061 if sad else (.0448 if joy else .0623)
	if sip:
		half=.025
		corner=.062
		high=.063
		low=.059
	var n:=rim.size()
	var base:int=a.verts.size()
	var last:=rim
	for layer in folds.size():
		var f:Array=folds[layer]
		var outer:=Color(f[5])
		var lower:=Color(f[6])
		var next:=PackedInt32Array()
		for i in n:
			var upper:=i<=upper_steps
			var t:=float(i)/upper_steps if upper else float(i-upper_steps)/(n-upper_steps)
			var u:float=lerpf(cos(t*PI),1.-2.*t,.32)*(1. if upper else -1.)
			var edge:=absf(u)
			var mid:=maxf(.0,1.-u*u)
			var bow:=exp(-pow((edge-.27)/.19,2.))
			var x:float=u*(half+f[0])
			var y:=lerpf(corner,high if upper else low,mid)
			if resting:
				# A flatter centre, a slight dip below the philtrum, and
				# a small difference between the two corners.
				var line:=lerpf((high+low)*.5,corner,pow(edge,2.18))
				line+=.0008*u*edge-.00075*exp(-pow(u/.20,2.))+.00016*bow
				var gap:=.5*(high-low)*pow(mid,1.3)
				y=line+(gap if upper else -gap)
			if joy and not upper:
				# Drop the lower arch gently at the centre, rounding the
				# opening rather than tracing a second sharp point.
				y-=.0028*mid*edge
			var thickness:=pow(mid,.68 if resting else .65)
			if upper:
				var peak:=.00125 if resting else .00142
				if layer>=4:peak*=.0 if resting else .35
				y+=(f[1]+peak*bow)*thickness
			else:
				y-=f[2]*thickness
			var z:float=skin.call(x,y)
			var relief:float=f[3] if upper else f[4]
			var crease:=smoothstep(.72,1.,edge)
			z+=relief*(.15+.85*thickness if relief>0. else 1.)
			if sip:z+=.0055*mid*smoothstep(.0,3.,layer)
			z-=crease*(.0015 if layer==0 else .0026)*(.60 if resting else 1.)
			var tint:=outer if upper else lower
			if joy:
				# A lip sheen on the upper turn of the lower roll.
				if layer in [2,3]:
					tint=tint.lerp(Color("#c9433d" if upper else "#ee6559"),.44*mid)
				if layer==1 and not upper:tint=tint.lerp(Color("#cf6552"),.30*mid)
			# Carry the crease into the cheek instead of ending the
			# colour of the lip with an outline.
			if resting:
				if layer in [2,3,4]:tint=tint.lerp(Color("#e89a7e"),crease*.45)
				crease*=.80
			if layer<2:
				tint=tint.lerp(Color("#b55741"),crease*(.34 if layer==0 else .59))
			if layer in [2,3,4]:
				tint=tint.lerp(Color("#823738"),crease*.78)
			if layer==3 and not upper:
				tint=tint.lerp(Color("#ffd5b2"),(.48 if resting else .52)*exp(-pow((u+.19)/.33,2.)))
			next.append(point(a,Vector3(x,y,z),tint,Vector3.BACK,f[7]))
			# End the cheek's paint at its own texel. Crossing unrelated
			# areas of the atlas during interpolation leaves dark streaks.
			if layer==0:a.atlas[next[i]]=a.atlas[rim[i]]
		for i in n:
			var j:=(i+1)%n
			a.indices.append_array(PackedInt32Array([last[i],next[i],last[j],last[j],next[i],next[j]]))
		last=next
	# Close the back of the mouth. The surface turns away from the
	# viewer under the lip, so its highlights vanish in a profile view.
	var back:=point(a,Vector3(0,(high+low)*.5,.092),Color("#35111c"),Vector3.BACK,1.)
	for i in n:
		a.indices.append_array(PackedInt32Array([last[i],back,last[(i+1)%n]]))
	for r in folds.size():
		for i in n:
			var at:=base+r*n+i
			var delta:Vector3=a.verts[base+r*n+(i+1)%n]-a.verts[base+r*n+(i+n-1)%n]
			var prev:int=at-n if r else rim[i]
			var after:int=at+n if r+1<folds.size() else back
			var step:Vector3=a.verts[after]-a.verts[prev]
			var normal:=delta.cross(step).normalized()
			if normal.length_squared()<.1:normal=Vector3.BACK
			var p:Vector3=a.verts[at]
			var soft:=Vector3(p.x*11.,(p.y-.088)*4.,1.).normalized()
			a.normals[at]=normal.lerp(soft,[.67,.43,.31,.25,.16,.08,.04,.0,.0][r]).normalized()
	if joy:
		var arch_start:int=a.verts.size()
		arch(a,half,high,false)
		arch(a,half,low,true)
		a.set_meta(&"dental_arch",Vector2i(arch_start,a.verts.size()))

# Each cross-section folds back on itself. The warm upper shadow and
# rounded lower edge of the dental arch remain behind the upper lip.
const ENAMEL:=[
	[-.0048,-.0066,"a86d5e",-.85],[-.0011,-.0063,"f3ceb6",-.38],
	[.0,-.0050,"ffefdd",.08],[-.0004,-.0013,"eebfa9",.24],[-.0023,.0050,"bc8173",.54]]
const TONGUE:=[
	[-.006,-.0020,"882934",.1],[-.001,.0020,"bf404b",.45],
	[.0,.0045,"d55963",.63],[-.005,.0058,"9f3345",.7]]
static func arch(a,half:float,level:float,tongue:bool)->void:
	var sections:=TONGUE if tongue else ENAMEL
	var n:=13 if tongue else 17
	var base:int=a.verts.size()
	for j in sections.size():
		var row:Array=sections[j]
		for i in n:
			var u:=2.*i/(n-1)-1.
			var x:=u*half*(.65 if tongue else .90)
			var y:float=level+row[1]+(-.007 if tongue else .0073)*u*u
			if not tongue and j<=2:y+=.00019*cos(TAU*x/.014)
			var z:float=(.115 if tongue else .125)+row[0]-(.005 if tongue else .013)*u*u
			var col:=Color(row[2]).darkened(.54*pow(absf(u),2.6))
			if tongue:
				col=col.lerp(Color("#fe7566"),.37*exp(-pow((u+.13)/.69,2.)))
			elif j==2:
				col=col.lerp(Color("#fffcf0"),.41*(1.-u*u))
			point(a,Vector3(x,y,z),col,Vector3(.66*u,row[3],1.),.92 if tongue else .72)
			if i and j:
				var k:=base+j*n+i
				a.indices.append_array(PackedInt32Array([k-n-1,k-1,k-n,k-n,k-1,k]))
