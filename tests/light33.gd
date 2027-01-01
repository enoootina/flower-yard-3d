extends "res://tests/climate.gd"
## Render settings must survive an old save without altering a running farm.
func run()->void:
	load_garden()
	await process_frame
	m.money=5432
	c.profile.erase("light33")
	c.day=60.
	c.weather="Ясно"
	a.light()
	var soft:Color=g.sun.light_color
	var values:=[]
	for mode in [0,1,2]:
		c.profile.light33=mode
		a.light()
		var tint:Color=g.sun.light_color
		var amount:float=g.fill.light_energy
		values.append(tint)
		a.light()
		check(tint==g.sun.light_color and is_equal_approx(amount,g.fill.light_energy),"stable lighting without accumulation")
		check(m.money==5432 and c.day==60. and c.weather=="Ясно","presentation only")
	check(values[0]==Color("#fff0d6") and values[1]==soft and values[0]!=values[1] and values[2]!=values[1],"legacy, soft default, amber")
	c.profile.light33=null
	a.light()
	check(g.sun.light_color==soft,"invalid saved data uses default")
	c.profile.light33=2
	m.save_game()
	dispose()
	load_garden()
	await process_frame
	check(m.money==5432 and c.profile.get("light33",-1)==2,"selected light and progress restored")
	for t in [0.,59.,151.,184.,229.]:
		c.day=t
		for mode in [2,0,1]:
			c.profile.light33=mode
			a.light()
			check(g.sun.light_energy>.0 and g.sun.light_energy<=1.05 and g.sun.shadow_opacity>.5 and g.sun.shadow_opacity<=.8,"day-night cycle")
			check(c.light_time26()==t,"clock preserved")
	dispose()
	DirAccess.remove_absolute(path)
	for i in 4:await process_frame
	print("Light ",checks," checks")
	if not failures:print("PASS: lighting, day cycle, old and new save")
	quit(1 if failures else 0)
