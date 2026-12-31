extends "res://scripts/botanic28.gd"
## Broad branch collars blend a bent trunk into a spreading canopy. Fruits
## are built separately so collecting a crop leaves the living plant intact.
const BARK:=Color("#844421")
const HONEY:=Color("#f68c13")
const BERRY:=Color("#d6182a")
const WHITE:=Color("#fff6e9")

func bough(curve:Array,radii:Array,shade:Color,n:=9)->void:
	var start:=verts.size()
	var x:=Vector3.RIGHT
	for i in curve.size():
		var p:Vector3=curve[i]
		var radius:float=radii[i]
		var y:Vector3=(curve[mini(i+1,curve.size()-1)]-curve[maxi(0,i-1)]).normalized()
		if absf(x.dot(y))>.984:x=Vector3.BACK
		var z:=x.cross(y).normalized()
		x=y.cross(z).normalized()
		var t:=float(i)/(curve.size()-1)
		for j in n:
			var a:=TAU*j/n+.62*t
			var normal:=x*cos(a)+z*sin(a)
			var pos:=p+normal*radius*(.978+.137*sin(3.*a+2.*t))
			var c:=shade.lerp(Color("#dc8536"),.098+.129*sin(j*3.1)+.202*t)
			point(pos,normal+y*.073,c.darkened(.166*(1.-t)),WOOD,float(j)/n,t)
			if i:
				var u:=start+(i-1)*n+j
				var v:=start+(i-1)*n+(j+1)%n
				tri(u,v,u+n)
				tri(v,v+n,u+n)

func spray(p:Vector3,dir:Vector3,r:float,hue:Color)->void:
	var b:=aim(dir)
	for j in 5:
		var frame:=b*Basis(Vector3.UP,TAU*j/5.)*Basis(Vector3.BACK,.293)
		var petal:=p+frame.x*r*.569
		bead(petal,Vector3(.504,.188,.38)*r,hue,5,2,frame,PETAL,hue.lightened(.47))
	bead(p+b.y*r*.189,Vector3.ONE*r*.263,YELLOW,5,2,b,WAX,CREAM)

func orchard(species:int,season:=2)->void:
	var pink:=species==1
	var mango:=species==2
	var fork:=Vector3(-.072,.458,-.014)
	if season!=1:
		var foot:=Vector3(-.159,.006,.02)
		bough([foot,Vector3(-.218,.156,-.023),Vector3(-.191,.247,.037),fork,Vector3(.067,.711,.0),Vector3(.043,1.016,-.016)],[.197,.128,.116,.099,.063,.029],BARK,12)
		for i in 6:
			var d:=axis(i*1.047+.351)
			bough([foot+d*.356,foot+d*.165+Vector3.UP*.082,foot+Vector3.UP*.125],[.021,.067,.088],BARK,6)
		for j in 9:
			var a:=j*2.39996+.35
			var p:=axis(a)*(.382+.089*sin(a*3.99))+Vector3.UP*(.03+.009*sin(a))
			if j%2==0:
				bead(p,Vector3(.133,.098,.112),Color("#8b8290"),7,4)
			for k in 6:
				blade(p,k*1.047+a,.163,.042,.079+.068*sin(a+k),LEAF1,0,0)
			if j%3==0:spray(p+Vector3.UP*.144,Vector3(.083,.65,.79),.081,WHITE)
	for i in 10:
		var a:=2.39996*i+.193
		var d:=axis(a)
		var h:=.859+.091*cos(i*4.06)+(.207 if i>5 else .0)
		var end:=d*(.603 if i<6 else .274)+Vector3.UP*h+Vector3.RIGHT*(.086 if i>4 else .012)
		if i==9:end=Vector3(.051,1.216,.061)
		if season!=1:
			var base:=fork if i<6 else fork+Vector3(.14,.238,.0)
			var join:=base.lerp(end,.39)+d*.091-Vector3.UP*.059
			bough([base,join,end.lerp(join,.49)+d*.068,end],[.067,.046,.039,.017],BARK,7)
			for k in 3:
				var q:=end+axis(a+2.094*k)*.139+Vector3.UP*.101
				branch(end-Vector3.UP*.056,q,.024,.009,BARK)
				if pink:
					var hue:=Color("#c3476f").lightened(.091*((k+i)%4))
					bead(q,Vector3(.159,.109,.147),hue,7,4,Basis.IDENTITY,PETAL,hue.lightened(.484))
					for j in 5:
						var side:=axis(j*1.257+a)
						var stamp:=q+side*.146+Vector3.UP*(.054+.068*(j%2))
						spray(stamp,side+Vector3.UP*.922,.097,Color("#fa799c").lightened(.128*((i+j)%3)))
						bead(stamp-Vector3.UP*.076,Vector3(.046,.047,.048),Color("#ed7197"),5,2,Basis.IDENTITY,PETAL)
					spray(q+Vector3.UP*.126,Vector3.UP,.099,Color("#ffb6ca"))
					continue
				var green:=LEAF0.lerp(Color("#b5ce1c"),.197+.137*((i+k)%4))
				# Dark core and outward fanning leaves cast their own silhouette.
				bead(q,Vector3(.19,.109,.177),green.darkened(.256),7,3,Basis.IDENTITY,BLADE)
				for j in (6 if mango else 8):
					var turn:=2.39996*j+a
					var light:=green.lightened(.046*(j%3)).lerp(LEAF0,.284*(j%2))
					blade(q+Vector3.UP*.061,turn,.28+.039*sin(i+j),.098,-.091+.089*sin(2.31*j),light,0,1 if quality>0 else 0,.325*cos(turn))
			if not pink:
				var center:=end+d*.341+Vector3.UP*.223
				if i%2==0 or not mango:
					spray(center,d+Vector3.UP*.711,.124,Color("#ffc4bf") if not mango else Color("#ff504c"))
					spray(center+Vector3(-.073,.052,.04),Vector3.UP+d,.076,WHITE)
					if not mango:
						bead(center-Vector3.UP*.086+axis(a-.86)*.067,Vector3(.052,.073,.052),Color("#f77094"),6,3,Basis.IDENTITY,PETAL,WHITE)
				if not mango:
					var fruit:=end+d*.341
					bead(fruit,Vector3(.073,.086,.073),Color("#dc3023"),9,5,Basis.IDENTITY,WAX,Color("#ffe279"))
					branch(fruit,fruit+Vector3.UP*.109,.014,.006,BARK,5)
		if mango and season!=0:
			var pos:=end+d*.292-Vector3.UP*.047
			var tilt:=aim(Vector3(.38*sin(i),1.,.26*cos(i)))
			bead(pos,Vector3(.139,.176,.141),HONEY,9,5,tilt,WAX,Color("#ea3721"))
			if i%2:
				bead(pos+axis(a+PI*.5)*.167-Vector3.UP*.041,Vector3(.099,.134,.112),Color("#ffbc0a"),7,4,tilt,WAX,Color("#fa6420"))

func pineapple(p:Vector3,s:float)->void:
	var center:=p+Vector3.UP*.246*s
	bead(center,Vector3(.183,.246,.181)*s,Color("#df761c"),11,6)
	var n:=7 if quality==0 else 9
	var rows:=4 if quality==0 else 6
	for i in rows:
		var t:=float(i)/(rows-1)
		var a:=(t-.5)*2.
		for j in n:
			var d:=axis(TAU*(j+.5*(i%2))/n)
			var pos:=center+(d*.146*cos(a)+Vector3.UP*.214*sin(a))*s
			var dye:=HONEY.lerp(Color("#ffd223"),t*.589)
			var frame:=aim(d+Vector3.UP*a*.867)
			var radius:=.075 if quality==0 else .067
			bead(pos,Vector3(radius,.064,radius*.987)*s,dye,5,2 if quality==0 else 4,frame,WAX,Color("#fff265"))
			if quality>0:bead(pos+frame.y*.061*s,Vector3(.013,.007,.011)*s,Color("#d78617"),4,2,frame)
	for i in 10:
		var j:=float(i)/10.
		blade(center+Vector3.UP*.201*s,2.4*i,(.201-.161*j)*s,.058*s,(.072+.228*j)*s,LEAF1.lerp(TIP,.559*j),3,1 if quality>0 else 0)

func palm(stage:int)->void:
	var top:=Vector3(.093,1.13,.0)
	if stage!=1:
		var path:Array=[]
		var radii:Array=[]
		for i in 12:
			var t:=i/11.
			path.append(Vector3(-.339,.0,.0).lerp(top,t)+Vector3(-.109,.0,.038)*sin(t*PI))
			radii.append(.082+.021*cos(t*PI))
		bough(path,radii,Color("#a05c23"))
		for i in range(1,11,2):
			branch(path[i],path[i].lerp(path[i+1],.26),radii[i]*1.128,radii[i],Color("#e5943e"),9)
		for i in 12:
			var a:=2.4*i
			var long:=.743 if i<7 else .571
			var rise:=-.228+.135*cos(a) if i<7 else .219+.083*sin(a)
			blade(top,a,long,.123,rise,LEAF1.lerp(TIP,i*.038),3,1)
			for j in 7:
				var t:=.106+j*.107
				var start:=top+axis(a)*long*t+Vector3.UP*(rise*t+.273*long*sin(t*PI))
				for side in [-1,1]:
					blade(start,a+.981*side,.211-.073*t,.056,-.104-.066*t,LEAF1.lerp(TIP,t*.585),3,0)
		for i in 12:
			blade(Vector3.ZERO,2.4*i,.392,.094,.116+.153*cos(i*3.2),LEAF1,3,0)
		spray(Vector3(-.374,.217,.227),Vector3(.0,.4,.7),.187,Color("#ff4a47"))
	if stage!=0:
		for j in 7:
			var place:=top+axis(j*2.4)*.247-Vector3.UP*(.199+.079*(j%3))
			branch(top,place,.027,.014,LEAF1,5)
			bead(place,Vector3(.141,.159,.138),Color("#a06428") if j%2 else Color("#dcaa19"),10,6,Basis.IDENTITY,WAX,Color("#cfd846"))

func fir(p:Vector3,s:float,snow:bool)->void:
	var end:=p+Vector3.UP*s
	branch(p,end,.063*s,.026*s,BARK)
	for row in 4:
		var level:=p+Vector3.UP*(.354+.219*row)*s
		for i in 11:
			var a:=i*TAU/11.+row*2.4
			var width:=(.496-.097*row)*s
			var bottom:=level+axis(a)*width-Vector3.UP*.138*s
			branch(level,bottom,.024*s,.008*s,LEAF1)
			var hue:=LEAF0.lerp(LEAF1,.192*row)
			blade(level,a,width,.093*s,-.141*s,hue,3,0)
			for j in 3:
				for side in [-1,1]:
					blade(level.lerp(bottom,.247+j*.175),a+.62*side,.154*s,.056*s,-.062*s,hue,3,0)
			if snow and (i+row*2)%4!=1:
				blade(level+Vector3.UP*.031*s,a,width*.857,.111*s,-.084*s,Color("#e9eeff"),3,0)
				var cap:=level+axis(a)*width*.61+Vector3.UP*.077*s
				bead(cap,Vector3(.141,.056,.084)*s,Color("#d4e5ff"),6,3,Basis(Vector3.UP,-a)*Basis(Vector3.BACK,-.39),WAX,WHITE)
	bead(end,Vector3(.061,.098,.061)*s,WHITE)

func holly(p:Vector3,count:int,s:float)->void:
	for i in count:
		var a:=i*2.4
		var pos:=p+axis(a)*s*sqrt(i+.61)*1.44+Vector3.UP*s*.658*cos(a)
		bead(pos,Vector3.ONE*s,BERRY,6 if quality==0 else 9,3 if quality==0 else 5,Basis.IDENTITY,WAX,Color("#ff5551"))
		bead(pos+Vector3.UP*s,Vector3.ONE*s*.149,Color("#411327"),4,2)

func regional(region:int,k:int,stage:int)->void:
	if region==1:
		if k==0:orchard(2,stage)
		elif k==1:palm(stage)
		else:
			for i in 3:
				var a:=i*2.4
				var p:=axis(a)*.37
				if stage!=1:
					branch(p,p+Vector3.UP*(.424 if i==2 else .24),.038,.052,LEAF1)
					for j in 16:
						blade(p,2.39996*j+a,.484,.079,.273+.182*sin(j*2.49),LEAF1.lerp(TIP,j*.021),3,0)
				if stage!=0:pineapple(p+Vector3.UP*(.37 if i==2 else .16),1.01 if i==2 else .826)
			if stage!=1:spray(Vector3(.0,.173,.593),Vector3(.0,.46,.88),.206,Color("#ff4246"))
	else:
		if k==0:
			if stage!=1:fir(Vector3.ZERO,1.29,true)
			if stage!=0:
				for i in 4:
					var base:=Vector3(.0,.018,.579)+axis(2.4*i)*.212
					for j in 4:
						var pos:=base+Vector3.UP*.051*j
						for n in 5:
							var d:=axis(n*1.26+j*.715)
							bead(pos+d*.061,Vector3(.05,.051,.041),BARK,5,2)
		else:
			if stage!=1:
				foliage(1 if k==1 else 0,false)
				for i in 8:
					var hue:=LEAF0.lerp(LEAF1,.59+.26*sin(i))
					var d:=axis(i*2.4)
					var pos:=d*(.675*sqrt((i+.11)/8.))+Vector3.UP*(.59+.109*cos(i*2.66))
					branch(pos*Vector3(.4,.1,.4),pos,.029,.016,hue)
					for j in 4:blade(pos-Vector3.UP*.07,i*2.4+j*1.52,.341,.11,.031+.084*sin(j+i),hue,4 if k==1 else 0,quality)
				for i in 10:
					var pos:=axis(i*2.4)*.473+Vector3.UP*.504
					blade(pos,i*2.4,.426,.146,-.194,Color("#e8f4fc"),0,0)
			if stage!=0:
				for i in 8:
					var d:=axis(i*2.4)
					var pos:=d*(.675*sqrt((i+.11)/8.))+Vector3.UP*(.62+.109*cos(i*2.66))
					if k==1:
						holly(pos,5,.078)
					else:
						var frame:=aim(d*.77+Vector3.UP+Vector3.BACK*.218)
						blossom(0,pos,frame,.257 if i<5 else .109,Color("#ff6a8e") if i%2 else WHITE,i>=5)

func bow(p:Vector3,s:float)->void:
	var velvet:=Color("#eb213d")
	var satin:=Color("#ff6869")
	for side in [-1,1]:
		var start:=verts.size()
		for j in 9:
			var t:=j*TAU/8.
			var x:float=side*(.061+.221*(1.-cos(t)))
			var y:=.038+.133*sin(t)
			var z:=.093*sin(t+.38)
			var width:=.083+.066*(1.-cos(t))
			for k in [-1,1]:
				var v:=p+Vector3(x,y+width*k,z)*s
				point(v,Vector3(.32*cos(t),.27*k,.76),velvet.lerp(satin,.39+.37*sin(t)),WAX)
			if j:quad(start+(j-1)*2,2)
		var behind:=p-Vector3.BACK*s*.043
		start=verts.size()
		for j in 4:
			var t:=j/3.
			for k in [-1,1]:
				point(behind+Vector3((.132+t*.189)*side+.12*k,-.601*t+.046*k,.094*sin(4.44*t))*s,Vector3(.09,.17,.82),velvet.lerp(satin,.213*(j%2)),WAX)
			if j:quad(start+(j-1)*2,2)
	bead(p+Vector3.BACK*.061*s,Vector3(.132,.157,.107)*s,velvet,7,4)

func wicker(p:Vector3,r:float,h:float,col:Color,spread:float)->void:
	var n:=22 if quality>0 else 10
	var start:=verts.size()
	for j in 3:
		var t:=j*.5
		for i in n:
			var a:=TAU*i/n
			var d:=axis(a)
			var v:=p+d*r*lerpf(1.-spread,1.,t)+Vector3.UP*t*h
			var dye:=col.darkened(.262*(1.-t)+.071*(i%2))
			point(v,d-Vector3.UP*.427,dye,WOOD,float(i)/n,t)
			if j:
				var k:=start+i+n*(j-1)
				var m:=start+(i+1)%n+n*(j-1)
				tri(k,m,k+n)
				tri(k+n,m,m+n)
	bead(p+Vector3.UP*h,Vector3(r,.054,r),col.lightened(.158),n,2)

func picked(slot:int)->void:
	var detail:=quality>0
	if slot<=3:
		var bouquet:=slot==3
		var amount:=1 if slot==0 else (3 if slot==1 or bouquet else 2)
		var bottom:=Vector3(.0,.0,.0)
		if bouquet:
			wicker(Vector3.UP*.073,.384,.546,Color("#dca468"),.79)
			bow(Vector3(.0,.241,.205),.449)
		for j in (6 if detail else 4):
			var a:=j*2.4+.22
			blade(bottom+Vector3.UP*(.501 if bouquet else .143),a,.349,.124,.091+.141*cos(j*2.74),LEAF1,slot if not bouquet else 0,1 if detail else 0)
		for i in amount:
			var a:=2.39996*i+.423
			var d:=axis(a)
			var radial:=.0 if amount==1 else .199
			var p:=d*radial+Vector3.UP*((.685 if bouquet else .456)+.078*sin(i*1.25))
			var r:=.378 if amount==1 or (i==0 and slot==2) else .192
			if bouquet:r=.214 if i==0 else .165
			var k:int=slot if not bouquet else mini(i,1)
			var direction:=Vector3.UP+Vector3.BACK*.881+d*.427
			if k==2 and i:direction=d*.406+Vector3.DOWN
			var hue:Color=[PINK,PLUM,RED][k]
			branch(bottom,p,.021,.017,STALK)
			blossom(k,p,aim(direction),r*.586 if k==2 and i else r,hue,k==2 and i==1)
		if detail and bouquet:
			for i in 12:
				var a:=i*2.4
				var p:=axis(a)*.296+Vector3.UP*(.783+.132*sin(a*3.071))
				branch(Vector3.UP*.477,p,.012,.008,STALK)
				spray(p,axis(a)*.586+Vector3.UP,.057,WHITE)
	elif slot==8:
		bead(Vector3.UP*.363,Vector3(.29,.397,.287),HONEY,16 if detail else 8,8 if detail else 5,aim(Vector3(.322,1.,.139)),WAX,Color("#da1e39"))
		branch(Vector3(.094,.69,.0),Vector3(.161,.821,.037),.026,.018,BARK)
		blade(Vector3(.141,.752,.012),2.507,.538,.117,-.242,LEAF1,0,quality)
	elif slot==9:
		var center:=Vector3(.0,.281,.0)
		var normal:=Vector3(-.43,.689,.63).normalized()
		var frame:=aim(normal)
		bead(center,Vector3(.337,.292,.332),BARK,15 if detail else 8,9 if detail else 5,frame,WOOD)
		bead(center+normal*.197,Vector3(.285,.121,.281),Color("#fff5df"),15 if detail else 8,5 if detail else 3,frame)
		bead(center+normal*.284,Vector3(.197,.033,.194),Color("#eac7a4"),9,3,frame)
		for j in 4:blade(center+Vector3.UP*.168,j*1.571+.963,.496,.037,.13,LEAF1,3,0)
	elif slot==10:pineapple(Vector3.ZERO,1.)
	elif slot==11:
		branch(Vector3.UP*.032,Vector3.UP*.195,.08,.102,Color("#f5b432"),10)
		bead(Vector3.UP*.028,Vector3(.213,.044,.213),Color("#c48221"),12,4)
		wicker(Vector3.UP*.146,.422,.314,Color("#64aabc"),.67)
		for i in (27 if detail else 12):
			var p:=axis(2.4*i)*.351*sqrt((i+.3)/(27. if detail else 12.))
			var d:=p+Vector3.UP*(.641-.377*p.length())
			var dye:Color=[HONEY,WHITE,BERRY,CREAM][i%4]
			bead(d,Vector3.ONE*.093,dye,5,3)
		spray(Vector3(.213,.617,.14),Vector3(.2,.52,.73),.14,PINK)
	elif slot==16:
		var tip:=Vector3(.432,.774,.0)
		branch(Vector3.ZERO,tip,.027,.014,BARK)
		for j in (7 if detail else 4):
			var center:=tip*(.177+j*.118)
			for k in 6:
				blade(center,2.39996*k+j,.182,.032,.047+.071*sin(k*2.4),LEAF1,3,0)
		for i in 4:
			for j in 4:
				var p:=Vector3(.059,.182+.062*i,.169)+axis(j*PI*.5+.741*i)*.058
				bead(p,Vector3(.056,.067,.041),BARK,5,2)
	elif slot==17 or slot==18:
		for i in 5:blade(Vector3.UP*.046,i*2.39996,.446,.173,.221+.108*sin(i*2.081),LEAF1,4 if slot==17 else 0,quality)
		if slot==17:
			for i in 3:blade(Vector3.UP*.061,2.247*i-.794,.437,.141,.51+.058*sin(i*2.081),LEAF0.lerp(LEAF1,.568),4,quality)
			holly(Vector3(.0,.294,.098),4,.102)
		else:
			var p:=Vector3(.0,.39,.0)
			branch(Vector3.ZERO,p,.03,.021,LEAF1)
			var b:=aim(Vector3.UP+Vector3.BACK)
			var hue:=Color("#ff8f9b")
			petals(p,b,.321,hue,4,6)
			petals(p+b.y*.013,b,.272,hue.lightened(.243),4,6,.487)
			pollen(p+b.y*.046,b,.271,false)
			for i in 2:
				var pos:=Vector3((i-.5)*.49,.407+.156*i,-.126)
				branch(Vector3.ZERO,pos,.021,.014,LEAF1)
				blossom(0,pos,aim(pos),.069,PINK,true)
	else:
		var center:=Vector3.UP*.51
		var n:=24 if detail else 16
		for j in n:
			var a:=j*TAU/n
			var dir:=Vector3(cos(a),sin(a),.0)
			var p:=center+dir*.374
			var next:=center+Vector3(cos(a+TAU/n),sin(a+TAU/n),.0)*.374
			branch(p,next,.067,.068,LEAF1,6)
			for i in (8 if detail else 3):
				var side:=1. if i%2 else -1.
				var tip:=p+dir*side*.049+Vector3(.0,.0,.046*sin(i))
				var end:=p+dir*side*(.097+.041*sin(i*2.4))+Vector3.BACK*(.111+.089*cos(i))+(next-p)*(.477+.38*sin(i*3.4))
				branch(tip,end,.026,.004,LEAF1.lightened(.037*(i%4)),4,BLADE)
			if j%4==0:holly(p+Vector3.BACK*.118,3,.038)
		bow(Vector3(.0,.191,.141),.513)
