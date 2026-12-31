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
			var d:=axis(a)
			var p:=axis(a)*(.387+.17*sin(a*3.99))+Vector3.UP*(.023+.026*sin(a))
			if j%2==0:
				bead(p,Vector3(.133,.098,.112),Color("#8b8290"),7,4)
			for k in 6:
				blade(p,k*1.047+a,.128,.042,.049+.065*sin(a+k),LEAF1,0,0)
			if j%3==0:spray(p+Vector3.UP*.137,Vector3(.083,.65,.79),.066,WHITE)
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
					var hue:=Color("#da558b").lightened(.076*((k+i)%4))
					bead(q,Vector3(.175,.133,.178),hue,7,4,Basis.IDENTITY,PETAL)
					for j in 4:
						var side:=axis(j*1.571+a)
						spray(q+side*.126+Vector3.UP*(.034+.056*(j%2)),side+Vector3.UP*.56,.087,Color("#fa8fad").lightened(.119*((i+j)%3)))
					continue
				var green:=LEAF0.lerp(Color("#93b826"),.136+.136*((i+k)%4))
				# Dark core and outward fanning leaves cast their own silhouette.
				bead(q,Vector3(.19,.109,.177),green.darkened(.256),7,3,Basis.IDENTITY,BLADE)
				for j in (6 if mango else 9):
					var turn:=2.39996*j+a
					var light:=green.lightened(.046*(j%3)).lerp(LEAF0,.284*(j%2))
					blade(q+Vector3.UP*.061,turn,.28+.039*sin(i+j),.098,-.091+.089*sin(2.31*j),light,0,0,.346*cos(turn))
			if not pink:
				var center:=end+d*.245+Vector3.UP*.125
				if i%2==0 or not mango:
					spray(center,d+Vector3.UP*.473,.103,Color("#ffb0bb") if not mango else Color("#ff504c"))
					spray(center+Vector3(-.067,.082,.029),Vector3.UP+d,.067,WHITE)
				if not mango:
					var fruit:=end+d*.303
					bead(fruit,Vector3(.073,.086,.073),Color("#dc3023"),9,5,Basis.IDENTITY,WAX,Color("#ffe279"))
					branch(fruit,fruit+Vector3.UP*.109,.014,.006,BARK,5)
		if mango and season!=0:
			var pos:=end+d*.211-Vector3.UP*.064
			var tilt:=aim(Vector3(.38*sin(i),1.,.26*cos(i)))
			bead(pos,Vector3(.139,.176,.141),HONEY,9,5,tilt,WAX,Color("#ea3721"))
			if i%2:
				bead(pos+axis(a+PI*.5)*.167-Vector3.UP*.041,Vector3(.099,.134,.112),Color("#ffbc0a"),7,4,tilt,WAX,Color("#fa6420"))

func pineapple(p:Vector3,s:float)->void:
	var center:=p+Vector3.UP*.246*s
	bead(center,Vector3(.177,.237,.166)*s,HONEY,8,5)
	var n:=7 if quality==0 else 9
	var rows:=4 if quality==0 else 6
	for i in rows:
		var t:=float(i)/(rows-1)
		var a:=(t-.5)*2.
		for j in n:
			var d:=axis(TAU*(j+.5*(i%2))/n)
			var pos:=center+(d*.146*cos(a)+Vector3.UP*.214*sin(a))*s
			var dye:=HONEY.lerp(Color("#ffd223"),t*.589)
			bead(pos,Vector3(.067,.067,.057)*s,dye,5,2,Basis.IDENTITY,WAX,Color("#ffe65e"))
	for i in 10:
		var j:=float(i)/10.
		blade(center+Vector3.UP*.201*s,2.4*i,(.27-.24*j)*s,.065*s,(.065+.291*j)*s,LEAF1,3,0)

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
			var rise:=-.378+.126*cos(a) if i<7 else .144+.061*sin(a)
			blade(top,a,long,.123,rise,LEAF1.lerp(TIP,i*.038),3,1)
			for j in 7:
				var t:=.106+j*.107
				var start:=top+axis(a)*long*t+Vector3.UP*(rise*t+.273*long*sin(t*PI))
				for side in [-1,1]:
					blade(start,a+.981*side,.211-.073*t,.056,-.164-.089*t,LEAF1.lerp(TIP,t*.471),3,0)
		for i in 12:
			blade(Vector3.ZERO,2.4*i,.392,.094,.116+.153*cos(i*3.2),LEAF1,3,0)
		spray(Vector3(-.374,.217,.227),Vector3(.0,.4,.7),.187,Color("#ff4a47"))
	if stage!=0:
		for j in 7:
			var place:=top+axis(j*2.4)*.233-Vector3.UP*(.126+.079*(j%3))
			bead(place,Vector3(.127,.151,.126),Color("#a06428") if j%2 else Color("#dcaa19"),10,6,Basis.IDENTITY,WAX,Color("#cfd846"))

func fir(p:Vector3,s:float,snow:bool)->void:
	var end:=p+Vector3.UP*s
	branch(p,end,.063*s,.026*s,BARK)
	for row in 4:
		var level:=p+Vector3.UP*(.406+.203*row)*s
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
			if snow:blade(level+Vector3.UP*.031*s,a,width*.863,.111*s,-.084*s,Color("#e9eeff"),3,0)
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
					for j in 12:
						blade(p,2.39996*j+a,.484,.085,.149+.246*sin(j*2.49),LEAF1.lerp(TIP,j*.027),3,0)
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
				for i in 10:
					var pos:=axis(i*2.4)*.473+Vector3.UP*.504
					blade(pos,i*2.4,.426,.146,-.194,Color("#e8f4fc"),0,0)
			if stage!=0:
				for i in 8:
					var d:=axis(i*2.4)
					var pos:=d*(.675*sqrt((i+.11)/8.))+Vector3.UP*(.57+.149*cos(i*2.66))
					if k==1:
						holly(pos,5,.078)
					else:
						var frame:=aim(d*.77+Vector3.UP+Vector3.BACK*.218)
						blossom(0,pos,frame,.212 if i<5 else .094,Color("#ff6a8e") if i%2 else WHITE,i>=5)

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
			var p:=d*radial+Vector3.UP*((.739 if bouquet else .39)+.078*sin(i*1.25))
			var r:=.378 if amount==1 or (i==0 and slot==2) else .192
			if bouquet:r=.221 if i==0 else .153
			var k:int=slot if not bouquet else mini(i,1)
			var direction:=Vector3.UP+Vector3.BACK*.881+d*.427
			if k==2 and i:direction=d*.406+Vector3.DOWN
			var hue:Color=[PINK,PLUM,RED][k]
			branch(bottom,p,.021,.017,STALK)
			blossom(k,p,aim(direction),r*.586 if k==2 and i else r,hue,k==2 and i==1)
		if detail and bouquet:
			for i in 12:
				var a:=i*2.4
				var p:=axis(a)*.279+Vector3.UP*(.829+.17*sin(a*3.071))
				branch(Vector3.UP*.477,p,.012,.008,STALK)
				bead(p,Vector3.ONE*.048,WHITE,6,3)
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
		var tip:=Vector3(.237,.782,.0)
		branch(Vector3.ZERO,tip,.027,.014,BARK)
		for j in (7 if detail else 4):
			var center:=tip*(.177+j*.103)
			for k in 6:
				blade(center,2.39996*k+j,.191,.049,.107+.071*sin(k*2.4),LEAF1,3,0)
		for i in 4:
			for j in 4:
				var p:=Vector3(.059,.182+.062*i,.169)+axis(j*PI*.5+.741*i)*.058
				bead(p,Vector3(.056,.067,.041),BARK,5,2)
	elif slot==17 or slot==18:
		for i in 5:blade(Vector3.UP*.046,i*2.39996,.446,.173,.221+.108*sin(i*2.081),LEAF1,4 if slot==17 else 0,quality)
		if slot==17:holly(Vector3(.0,.31,.073),4,.102)
		else:
			var p:=Vector3(.0,.39,.0)
			branch(Vector3.ZERO,p,.03,.021,LEAF1)
			blossom(0,p,aim(Vector3.UP+Vector3.BACK),.311,Color("#ffa2ac"))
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
				var tip:=p+dir*side*.077+Vector3(.0,.0,.046*sin(i))
				branch(tip,next+Vector3.BACK*.142,.038,.007,LEAF1.lightened(.037*(i%4)),4,BLADE)
			if j%4==0:holly(p+Vector3.BACK*.118,3,.038)
		bow(Vector3(.0,.191,.141),.513)
