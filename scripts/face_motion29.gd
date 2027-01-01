extends RefCounted
## Cache each artist-sculpted head once. A half-precision displacement
## per vertex rolls the lips, lifts the cheeks and moves the brow between
## the intact poses. The two eyes use their channel for a separate blink.
const Head=preload("res://scripts/hero_portrait.gd")

static func inside(i:int,pair:Vector2i)->bool:
	return i>=pair.x and i<pair.y

static func sew(a,neutral:Mesh,eyes:Vector4,child:bool)->ArrayMesh:
	var points:PackedVector3Array=a.verts
	var count:=points.size()
	var rest:=PackedVector3Array()
	var arch:Vector2i=a.get_meta(&"dental_arch",Vector2i.ZERO)
	var offset:=arch.y-arch.x
	if neutral:
		rest=neutral.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		# A welcoming smile may already have the same dental arch.
		if rest.size()==count:
			arch=Vector2i.ZERO
			offset=0
		if rest.size()+offset!=count:
			push_warning("Incompatible expression topology")
			rest.clear()
	var left:Vector2i=a.get_meta(&"lash_left",Vector2i.ZERO)
	var right:Vector2i=a.get_meta(&"lash_right",Vector2i.ZERO)
	var iris:=minf(.0245*eyes.y,.0236*eyes.x)
	var data:=PackedByteArray()
	data.resize(count*8)
	a.atlas.resize(count)
	a.dye.resize(count)
	for i in count:
		var p:=points[i]
		var d:=Vector3.ZERO
		var mark:=0.
		var lens:bool=a.dye[i].y>2.85
		if lens or inside(i,left) or inside(i,right):
			# The upper lid travels further than the lower. Keep the
			# corners still, settle the middle onto a gently curved seam
			# and roll the tips down to meet the outer edge.
			var shift:=.008 if child else .0
			var edge:float=(absf(p.x)-.056)/(.0318*eyes.x)
			var y:=.148-shift+eyes.z*.001*edge
			var t:=clampf((p.y-y)/(.0269*eyes.y),-1.,1.)
			y+=lerpf(-.009*eyes.y,.0018,minf(1.,edge*edge))
			y+=.0031*t if lens else (p.y-y)*.31
			var z:=Head.surface(p.x,y+shift)+(.0028 if lens else .0047)
			if lens:z+=.00095*(1.-t*t)-.0037*smoothstep(4.,4.014,a.dye[i].y)
			d=Vector3(0.,y-p.y,z-p.z)
			mark=.239/iris if lens else 1.
		elif not rest.is_empty():
			if inside(i,arch):
				# Hide enamel and tongue well behind the closing lip rolls.
				d=Vector3(-.18*p.x,.062-p.y,-.020)
			else:
				d=rest[i-offset if i>=arch.y else i]-p
		if d==Vector3.ZERO and mark==0.:continue
		data.encode_half(i*8,d.x)
		data.encode_half(i*8+2,d.y)
		data.encode_half(i*8+4,d.z)
		data.encode_half(i*8+6,mark)
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=points
	arrays[Mesh.ARRAY_NORMAL]=a.normals
	arrays[Mesh.ARRAY_COLOR]=a.colors
	arrays[Mesh.ARRAY_TEX_UV]=a.atlas
	arrays[Mesh.ARRAY_TEX_UV2]=a.dye
	arrays[Mesh.ARRAY_CUSTOM0]=data
	arrays[Mesh.ARRAY_INDEX]=a.indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_HALF << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return result
