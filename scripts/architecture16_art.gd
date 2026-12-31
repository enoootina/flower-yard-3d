extends "res://scripts/district15_art.gd"
## Decorations are merged by stage. Keep the centre line free for animated
## doors, crop rigs and workers. A second surface is only shown at dusk.
static var facades:={}
const WINDOWS:=[13,19,23,27,20,21,24,28,30,31,29]
const GRAND:=[24,28,29,30,31]
const GARDENS:=[9,10,12,17,32,34]
const ACCENTS:=[TURQUOISE,BRINE,FIRE,SUN,SAGE,BRINE,BRINE,FIRE,NAVY,TERRA,TILES,FIRE,FIRE,NAVY,LILAC,TURQUOISE,NAVY,FIRE,TURQUOISE,BRINE,ROSE,NAVY,TURQUOISE,NAVY,SAGE,ROSE,LILAC]

static func lit(n:int,grade:int)->bool:
	return grade>=3

static func details16(n:int,grade:int,dusk:=false)->Mesh:
	var id:=n*20+grade+(10 if dusk else 0)
	if not facades.has(id):
		var a=load("res://scripts/architecture16_art.gd").new()
		if dusk:a.glass(n,grade)
		else:a.style(n,grade)
		facades[id]=a.finish()
		if not dusk and grade>=4:Market26.glaze(facades[id])
	return facades[id]

func style(n:int,grade:int)->void:
	var color:Color=ACCENTS[n-8]
	for side in [-1,1]:
		var p:=corner(n,side)
		planter(p,color,n)
		if grade>=3:
			beacon(p,color)
			threshold16(n,side,p,color)
		if grade>=4 and n in PREMISES:trellis(p,grade,side,color,n)
	if grade>=4 and n not in PREMISES:signature16(n,grade,color)

# Grade four adds side trellises on the parcel boundary. The last tier
# trains coloured flowers over them. Neither needs a specific roof height.
func trellis(p:Vector3,grade:int,side:int,tint:Color,n:int)->void:
	var reach:=3.84 if n in GRAND else 3.55
	var post:=p+Vector3(.095*side,0,-.55)
	for i in 3:
		var q:=post+Vector3.FORWARD*(reach*.5*i)
		coin(q+Vector3.UP*.94,.078,1.88,NAVY)
		coin(q+Vector3.UP*1.813,.13,.072,SUN)
		cone(q+Vector3.UP*1.88,.17,.23,tint)
	for y in [.34,1.71]:
		block(post+Vector3(0,y,-.5*reach),.134,.136,reach+.18,WOOD)
	for j in 8:
		var q:=post+Vector3.FORWARD*(reach*j/8.)
		rod(q+Vector3.UP*.38,q+Vector3(0,1.68,-reach/8.),.059,PALE)
		rod(q+Vector3.UP*1.68,q+Vector3(0,.38,-reach/8.),.059,PALE)
		if grade<5:continue
		var sprig:=q+Vector3(0,1.82-.24*sin(j*2.7),0)
		orb(sprig,.53,.45,.65,MOSS if j%2 else SAGE)
		orb(sprig+Vector3(.17*side,.128,.085),.272,.279,.263,tint if j%2 else VANILLA)
		orb(sprig+Vector3(.17*side,.172,.177),.113,.107,.116,SUN)

func corner(n:int,side:int)->Vector3:
	var w:=3.93 if n in GRAND else (3.56 if n in GARDENS else 3.17)
	if n==33:w=3.63
	return Vector3(w*side,.03,2.12 if n!=31 else 2.01)

func planter(p:Vector3,tint:Color,n:int)->void:
	coin(p+Vector3.UP*.31,.397,.578,tint)
	for h in [.15,.59]:coin(p+Vector3.UP*h,.431,.113,VANILLA)
	orb(p+Vector3.UP*.768,.964,.755,.942,MOSS)
	for j in 5:
		var r:=float(j)*TAU/5.
		var q:=p+Vector3(.326*cos(r),.984+.041*(j%2),.326*sin(r))
		orb(q,.256,.257,.268,SUN if j%2==0 else (ROSE if n%2 else DAWN))

func beacon(p:Vector3,tint:Color)->void:
	coin(p+Vector3.UP*1.568,.083,1.517,NAVY)
	for y in [1.32,2.23]:coin(p+Vector3.UP*y,.136,.136,SUN)
	coin(p+Vector3.UP*2.39,.273,.114,tint)
	coin(p+Vector3.UP*2.727,.241,.586,VANILLA)
	for side in [-1,1]:
		block(p+Vector3(.217*side,2.693,.128),.05,.658,.061,NAVY)
	coin(p+Vector3.UP*3.04,.343,.132,NAVY)
	cone(p+Vector3.UP*3.07,.364,.321,tint)
	orb(p+Vector3.UP*3.392,.167,.167,.167,SUN)

func glass(n:int,grade:int)->void:
	for side in [-1,1]:
		if n==0:
			for j in 3:
				var u:float=side*(8.+j*7.)
				coin(Vector3(u,2.37,-3.04),.212,.492,DAWN)
				if j!=2:coin(Vector3(u,2.37,3.16),.212,.492,DAWN)
		if grade>=3:coin(corner(n,side)+Vector3.UP*2.727,.249,.555,DAWN)

# Facing trim doubles as the support for the awnings and winter gardens.
func threshold16(n:int,side:int,p:Vector3,tint:Color)->void:
	var high:=2.46 if n!=29 else 1.77
	var x0:=p.x-.65*side
	if n in [19,20,21,24,28,31,33]:
		# Hanging baskets leave stalls, stairways and terraces readable.
		rod(p+Vector3.UP*2.15,p+Vector3(-.486*side,2.15,.161),.064,NAVY)
		rod(p+Vector3(-.486*side,2.15,.161),p+Vector3(-.486*side,1.76,.161),.037,SUN)
		var k:=p+Vector3(-.486*side,1.65,.161)
		coin(k,.232,.193,TERRA)
		orb(k+Vector3.UP*.172,.604,.368,.534,MOSS)
		for i in 3:orb(k+Vector3(.171*(i-1),.213,.21),.16,.193,.165,ROSE if i==1 else VANILLA)
	elif n in GARDENS or n in [14,15,25,26]:
		# Pendant bunting marks outdoor stalls without adding a fence.
		var a:=p+Vector3.UP*2.28
		for i in 6:
			var u:=float(i)/6.
			var v:=float(i+1)/6.
			var b:=Vector3(lerpf(p.x,0.,u),a.y-.409*sin(u*PI*.5),a.z)
			var c:=Vector3(lerpf(p.x,0.,v),a.y-.409*sin(v*PI*.5),a.z)
			rod(b,c,.04,NAVY)
			var tip:=(b+c)*.5-Vector3.UP*.31
			var edge:=(c-b)*.736
			var tone:Color=[tint,DAWN,SUN][i%3]
			triangle(b,b+edge,tip,tone)
			triangle(b+edge,b,tip,tone)
	else:
		var width:=1.52 if n!=29 else 2.224
		var b:=Vector3(x0-.332*side,high,2.316)
		rod(p+Vector3.UP*(high-.32),b+Vector3(-.44*side,0.,0),.089,NAVY)
		rod(p+Vector3.UP*high,b,.063,NAVY)
		for i in 5:
			var q:=b+Vector3((i-2)*width*.2,0,0)
			var tone:=tint if i%2==0 else VANILLA
			block(q,width*.2,.136,.938,tone,Vector3(.362,0,0))
			orb(q+Vector3(0,-.196,.438),width*.214,.264,.17,tone)

func gallery16(p:Vector3,width:float,tone:Color)->void:
	soft(p,width,.182,.754,.067,PALE)
	block(p+Vector3(0,.61,.298),width,.093,.132,SUN)
	for i in 8:
		var u:float=(float(i)/7.-.5)*(width-.14)
		coin(p+Vector3(u,.308,.298),.043,.568,NAVY)
	for i in 4:
		var x0:=width*(i-1.5)/4.
		orb(p+Vector3(x0,.264,.166),width*.293,.51,.502,MOSS)
		orb(p+Vector3(x0,.48,.316),.245,.23,.26,tone)
		orb(p+Vector3(x0-.163,.422,.348),.165,.175,.157,VANILLA)

func loft16(p:Vector3,w:float,tone:Color)->void:
	# A dormer turned across the old roof, with a projecting sill.
	soft(p+Vector3.UP*.431,w,1.04,1.36,.1,VANILLA)
	window(p+Vector3(0,.551,.691),w*.658,.713,tone)
	Eaves26.roof(self,p+Vector3.UP*.922,1.687,w*1.174,w*.298,tone,true)
	var tip:=p+Vector3(0,.959+w*.258,.686)
	var left:=p+Vector3(-.478*w,.902,.686)
	var right:=p+Vector3(.478*w,.902,.686)
	triangle(left,right,tip,PALE)
	triangle(left,tip,right,PALE)

func crown16(p:Vector3,tone:Color,chime:bool)->void:
	# Octagonal lantern roof with a clock for producers and a finial for villas.
	coin(p+Vector3.UP*.321,.721,.94,PALE)
	coin(p+Vector3.UP*.711,.75,.615,BRINE)
	for i in 8:
		var v:=TAU*i/8.
		block(p+Vector3(.741*sin(v),.732,.741*cos(v)),.076,.65,.083,VANILLA,Vector3(0,v,0))
	coin(p+Vector3.UP*1.072,.933,.174,Eaves26.CAP)
	coin(p+Vector3.UP*.944,.884,.068,SUN)
	if not chime:Eaves26.seal(self,p+Vector3(0,.644,.759),.296,tone)
	if chime:
		var c:=p+Vector3(0,.657,.815)
		emblem(c,.564,.174,tone)
		emblem(c+Vector3.BACK*.102,.471,.083,DAWN)
		rod(c+Vector3.BACK*.171,c+Vector3(.201,.161,.171),.087,NAVY)
		rod(c+Vector3.BACK*.171,c+Vector3(-.231,.247,.171),.063,NAVY)
		orb(c+Vector3.BACK*.19,.132,.132,.109,SUN)
		cone(p+Vector3.UP*1.125,.983,.873,tone)
	else:
		orb(p+Vector3.UP*1.263,1.711,1.436,1.711,tone)
		cone(p+Vector3.UP*1.65,.507,.349,tone)
	orb(p+Vector3.UP*2.017,.323,.34,.325,SUN)
	coin(p+Vector3.UP*2.28,.05,.424,SUN)

func garden16(n:int,grade:int,tone:Color)->void:
	# The arch spans the rear of outdoor plots, away from livestock and crops.
	var height:=3.84 if n in [10,34] else 3.06
	if n==9:height=4.78
	for side in [-1,1]:
		for z in [-1.88,-.63]:
			var p:=Vector3(side*3.141,0,z)
			block(p+Vector3.UP*height*.5,.204,height,.219,NAVY if n==34 else WOOD)
			block(p+Vector3.UP*(height-.221),.358,.179,.364,PALE)
			rod(p+Vector3.UP*(height-.922),p+Vector3(-.89*side,height,-.021),.157,DARK)
			for i in 4:
				var a:=p+Vector3(.178*side*cos(i*2.8),height-.37*i,.127)
				orb(a,.568,.551,.625,MOSS)
				orb(a+Vector3(.104,.04,.28),.231,.214,.241,tone)
	for z in [-1.859,-.667]:block(Vector3(0,height,z),7.069,.212,.187,DARK)
	for i in 11:
		var q:=Vector3((i-5)*.622,height+.154,-1.27)
		block(q,.236,.163,2.296,PALE)
		orb(q+Vector3(.004,.099,.96),.851,.493,.789,SAGE if i%3==0 else MOSS)
		orb(q+Vector3(0,.217,1.24),.321,.283,.34,tone if i%2 else DAWN)
	if grade<5:return
	if n in [9,10,32]:
		for i in 13:
			var r:=float(i-6)/6.
			block(Vector3(3.43*r,height+.656+.443*(1.-r*r),-1.241),.571,.134,2.394,tone if i%2==0 else VANILLA,Vector3(0,0,-r*.251))
			block(Vector3(3.43*r,height+.574+.443*(1.-r*r),-.076),.577,.243,.094,tone if i%2==0 else VANILLA,Vector3(0,0,-r*.251))
		for s in [-1,1]:pennant(Vector3(2.94*s,height+.228,-.735),tone,1.688)
	else:
		for s in [-1,1]:
			cone(Vector3(2.83*s,height+.267,-1.158),.919,1.106,tone)
			orb(Vector3(2.83*s,height+1.38,-1.158),.403,.409,.403,SUN)
		crown16(Vector3(0,height+.163,-1.292),tone,n!=34)

func transport16(n:int,grade:int,tone:Color)->void:
	if n in [14,15]:
		awning15(Vector3(-1.28,2.013,1.339),2.71,tone)
		gallery16(Vector3(-1.28,.678,1.283),2.517,FIRE)
		if grade==5:crown16(Vector3(-1.28,2.94,-.249),tone,false)
	elif n in [25,26]:
		for i in 10:
			var a:=Vector3((i-4.5)*.574,3.966,1.285)
			coin(a,.038,.679,NAVY)
			rod(a+Vector3.UP*.24,a+Vector3(.571,-.218,0),.061,PALE)
		block(Vector3(.23,4.234,1.285),6.143,.133,.154,tone)
		soft(Vector3(1.569,4.283,-.737),1.743,1.134,1.446,.125,NAVY)
		for h in 4:block(Vector3(1.569,4.+.174*h,.019),1.43,.068,.062,PALE)
		if grade==5:
			var mast:=Vector3(-.261,6.178,-.677)
			for s in [-1,1]:
				rod(mast,Vector3(s*2.219,3.768,1.251),.182,tone)
				rod(mast,Vector3(s*2.961,3.664,-.766),.125,NAVY)
			coin(mast,.277,.174,SUN)
			orb(mast+Vector3.UP*.236,.312,.353,.312,FIRE)
	elif n==29:
		soft(Vector3(-.119,2.554,.367),3.49,.946,2.85,.204,BRINE)
		for i in 7:block(Vector3(-1.732+i*.532,2.564,1.823),.047,.909,.094,PALE)
		soft(Vector3(-.119,3.015,.367),3.821,.221,3.158,.23,SKY)
		if grade==5:
			gallery16(Vector3(-.119,2.193,1.943),3.671,ROSE)
			var radar:=Vector3(-.383,3.771,.35)
			coin(radar,.158,1.357,NAVY)
			orb(radar+Vector3.UP*.543,1.587,1.515,1.587,DAWN)
			coin(radar+Vector3.UP*.519,.813,.176,FIRE)

func signature16(n:int,grade:int,tone:Color)->void:
	if n in GARDENS:
		garden16(n,grade,tone)
		return
	if n in [14,15,25,26,29]:
		transport16(n,grade,tone)
		return
	if n in [8,22]:
		soft(Vector3(0,4.07,0),4.576,.752,.991,.087,SKY)
		soft(Vector3(0,4.451,0),4.84,.186,1.28,.141,tone)
		for i in 7:block(Vector3(.722*(i-3),4.123,.523),.09,.748,.064,DAWN)
		if grade==5:
			coin(Vector3(0,4.757,.0),1.032,.544,PALE)
			orb(Vector3(0,5.193,0),2.023,1.419,2.023,tone)
			rosette(n%3,Vector3(0,5.13,.913),1.413)
		return
	if n==18:
		for side in [-1,1]:
			gallery16(Vector3(1.931*side,.772,2.253),1.744,ROSE)
			if grade==5:
				crown16(Vector3(2.671*side,3.641,-.637),tone,false)
		return
	if n==33:
		# This plot has between one and three independent buildings.
		soft(Vector3(0,3.661,.0),6.781,.214,1.1,.086,tone)
		for side in [-1,1]:
			coin(Vector3(side*3.17,1.851,0),.114,3.623,NAVY)
			pennant(Vector3(side*2.89,3.73,0),tone,1.291)
		if grade==5:crown16(Vector3(0,3.677,0),NAVY,true)
		return
	if n in [20,21,28,30,31]:
		var top:=6.638 if n==21 else (4.791 if n in GRAND else 2.956)
		for s in [-1,1]:
			var w:=2.597 if n in GRAND else 1.947
			gallery16(Vector3(w*s,top-.204,2.372),2.239,ROSE if n!=28 else SUN)
			if grade==5 and n in GRAND:crown16(Vector3(2.718*s,5.323,1.182),tone,false)
		if grade==5 and n not in GRAND:crown16(Vector3(0,top+1.035,-.09),tone,false)
		return
	var eaves:=3.13 if n==16 else (2.891 if n==11 else 3.21)
	var width:=2.611 if n==24 else 1.954
	for s in [-1,1]:
		loft16(Vector3(width*s,eaves,1.293),1.469 if n!=24 else 1.926,tone)
	if grade==5:
		if n==24:
			for s in [-1,1]:pennant(Vector3(2.581*s,4.191,0),FIRE,1.982)
		elif n==27:
			for s in [-1,1]:gallery16(Vector3(1.844*s,.748,2.196),1.972,FIRE)
		else:crown16(Vector3(0,3.337 if n==16 else 3.977,-.258),tone,true)
