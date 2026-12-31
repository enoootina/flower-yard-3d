extends RefCounted

# Body coordinates in metres, nose along +Z. One shared indexed mesh per
# stationary assembly. Wheel hubs stay separate on moving vehicles.
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const GOLD := Color("ea9a34")
const SUN := Color("ffd16c")
const IVORY := Color("fff0c8")
const WHITE := Color("fff9ea")
const TYRE := Color("302736")
const TREAD := Color("4a4050")
const SHADE := Color("382235")
const WOOD := Color("bf6732")
const HONEY := Color("efa353")
const TEAL := Color("13646c")
const RUBY := Color("d93c39")
const GLASS := Color("143452")
const METAL := 1
const WINDOW := 2
const TIMBER := 3
const LIGHT := 4
const MATTE := 5
const LENS := 6
var v:=PackedVector3Array()
var ns:=PackedVector3Array()
var cs:=PackedColorArray()
var ix:=PackedInt32Array()
var glazing:=PackedVector2Array()
static var coat:ShaderMaterial

func finish()->ArrayMesh:
	if not coat:
		coat=ShaderMaterial.new()
		coat.shader=preload("res://shaders/motor28.gdshader")
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=v
	a[Mesh.ARRAY_NORMAL]=ns
	a[Mesh.ARRAY_COLOR]=cs
	a[Mesh.ARRAY_INDEX]=ix
	if not glazing.is_empty():
		glazing.resize(v.size())
		a[Mesh.ARRAY_TEX_UV]=glazing
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	m.surface_set_material(0,coat)
	return m

func stamp(m:Mesh,p:=Vector3.ZERO,rot:=Basis.IDENTITY,scale_factor:=1.)->void:
	var data:=m.surface_get_arrays(0)
	var start:=v.size()
	v.append_array(Transform3D(rot.scaled(Vector3.ONE*scale_factor),p)*data[Mesh.ARRAY_VERTEX])
	ns.append_array(Transform3D(rot,Vector3.ZERO)*data[Mesh.ARRAY_NORMAL])
	cs.append_array(data[Mesh.ARRAY_COLOR])
	if data[Mesh.ARRAY_TEX_UV] is PackedVector2Array:
		glazing.resize(start)
		glazing.append_array(data[Mesh.ARRAY_TEX_UV])
	for i in data[Mesh.ARRAY_INDEX]:ix.append(i+start)

func point(p:Vector3,n:Vector3,c:Color,kind:int)->void:
	v.append(p)
	ns.append(n)
	c.a=kind*.125
	cs.append(c)

func face(i:int,j:int,k:int,l:int)->void:
	if (v[j]-v[i]).cross(v[k]-v[i]).dot(ns[i]+ns[j]+ns[k])>0.:
		ix.append(i);ix.append(l);ix.append(k);ix.append(i);ix.append(k);ix.append(j)
	else:
		ix.append(i);ix.append(j);ix.append(k);ix.append(i);ix.append(k);ix.append(l)

# Rounded enamel panels with an uninterrupted specular highlight across seams.
func panel(p:Vector3,size:Vector3,c:Color,r:=.025,kind:=0,rot:=Basis.IDENTITY)->void:
	var half:=size*.5
	r=minf(r,minf(half.x,minf(half.y,half.z))*.996)
	var inner:=half-Vector3.ONE*r
	var steps:=PackedFloat32Array([-1.,0.,0.,1.])
	if r>.06:steps=PackedFloat32Array([-1.,-.43,0.,0.,.43,1.])
	if r<.008:steps=PackedFloat32Array([-1.,1.])
	var count:=steps.size()
	for axis in 3:
		var b:=(axis+1)%3
		var d:=(axis+2)%3
		for side in [-1,1]:
			var q:=Vector3.ZERO
			q[axis]=side*half[axis]
			for i in count:
				q[b]=inner[b]*(-1. if i<count/2 else 1.)+r*steps[i]
				for j in count:
					q[d]=inner[d]*(-1. if j<count/2 else 1.)+r*steps[j]
					var center:=q.clamp(-inner,inner)
					var normal:=(q-center).normalized()
					if count==2:
						normal=Vector3.ZERO
						normal[axis]=side
						point(p+rot*q,rot*normal,c,kind)
					else:point(p+rot*(center+normal*r),rot*normal,c,kind)
					if i and j:
						var k:=v.size()-1
						face(k-count-1,k-count,k,k-1)

func ball(p:Vector3,size:Vector3,c:Color,kind:=0,rot:=Basis.IDENTITY,n:=8)->void:
	var h:=maxi(4,n/2)
	for j in h+1:
		var a:=PI*(j/float(h)-.5)
		for i in n:
			var b:=TAU*i/n
			var u:=Vector3(cos(b)*cos(a),sin(a),sin(b)*cos(a))
			point(p+rot*(size*u*.5),rot*(u/size).normalized(),c,kind)
			if j:
				var k:=v.size()-1
				var m:=k-1 if i else k+n-1
				if i:face(m-n,k-n,k,m)
				if i==n-1:face(k-n,k-2*n+1,k-n+1,k)

# Lathed parts. The contour is measured along the axle, then radially.
func lathe(p:Vector3,axis:Vector3,contour:PackedVector2Array,c:Color,kind:int,n:int)->void:
	var b:=axis.cross(UP if absf(axis.y)<.94 else X).normalized()
	var d:=axis.cross(b)
	var start:=v.size()
	for i in n:
		var a:=TAU*i/n
		var radial:=b*cos(a)+d*sin(a)
		for j in contour.size():
			var tangent:=(contour[mini(j+1,contour.size()-1)]-contour[maxi(j-1,0)]).normalized()
			point(p+axis*contour[j].x+radial*contour[j].y,radial*tangent.x-axis*tangent.y,c,kind)
			if i and j:
				var k:=v.size()-1
				var m:=k-contour.size()
				face(m-1,m,k,k-1)
				if i==n-1:face(k-1,k,start+j,start+j-1)

func pin(p:Vector3,axis:Vector3,r:float,h:float,c:Color,kind:=METAL,n:=12)->void:
	var b:=h*.5
	lathe(p,axis,PackedVector2Array([Vector2(-b,0),Vector2(-b,r*.94),Vector2(-b*.77,r),Vector2(b*.77,r),Vector2(b,r*.94),Vector2(b,0)]),c,kind,n)

func rod(p:Vector3,q:Vector3,r:float,c:Color,kind:=METAL,n:=8)->void:
	var delta:=q-p
	if delta.length_squared()<.000001:return
	var axis:=delta.normalized()
	var u:=axis.cross(X if absf(axis.y)>.9 else UP).normalized()
	var w:=axis.cross(u)
	var start:=v.size()
	for i in n:
		var a:=TAU*i/n
		var normal:=u*cos(a)+w*sin(a)
		point(p+normal*r,normal,c,kind)
		point(q+normal*r,normal,c,kind)
		var k:=v.size()-1
		if i:face(k-3,k-2,k,k-1)
		if i==n-1:face(k-1,k,start+1,start)

func daisy(p:Vector3,axis:Vector3,r:float,c:=WHITE)->void:
	var base:=axis.cross(UP if absf(axis.y)<.9 else X).normalized()
	for i in 7:
		var u:=base.rotated(axis,TAU*i/7.)
		ball(p+u*.57*r,r*Vector3(.92,.56,.336),c,MATTE,Basis(u,axis.cross(u),axis),6)
	ball(p+axis*.121*r,r*Vector3(.776,.776,.448),SUN,METAL,Basis(base,axis.cross(base),axis))

func wheel(r:float,w:float,terrain:=false)->void:
	var q:=w*.5
	lathe(Vector3.ZERO,X,PackedVector2Array([Vector2(-q*.77,r*.44),Vector2(-q,r*.69),Vector2(-q*.93,r*.9),Vector2(-q*.66,r),Vector2(q*.66,r),Vector2(q*.93,r*.9),Vector2(q,r*.69),Vector2(q*.77,r*.44)]),TYRE,MATTE,24)
	pin(Vector3.ZERO,X,r*.614,w*1.047,IVORY,0,24)
	for side in [-1,1]:
		var d:Vector3=X*side
		pin(d*q*1.037,d,r*.456,w*.129,GOLD,METAL,18)
		pin(d*q*1.106,d,r*.341,w*.107,WOOD,METAL,16)
		ball(d*q*1.211,Vector3(w*.361,r*.49,r*.49),SUN,METAL,Basis.IDENTITY,10)
		for i in 6:
			ball(d*q*1.21+UP.rotated(X,i*TAU/6.)*r*.32,Vector3.ONE*r*.097,IVORY,METAL,Basis.IDENTITY,6)
	if terrain:
		for i in 16:
			var a:=TAU*i/16.
			panel(UP.rotated(X,a)*r,Vector3(w,r*.13,r*.18),TREAD,.007,MATTE,Basis(X,a)*Basis(UP,.29*(-1 if i%2 else 1)))
