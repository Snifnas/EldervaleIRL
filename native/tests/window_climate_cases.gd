extends RefCounted

static func run() -> String:
	var c=preload("res://window_climate.gd")
	var clear: Vector4=c.state(1.0,0.0,0.0,{"cloud":0.1})
	var rain: Vector4=c.state(1.0,1.0,1.0,{"cloud":0.96})
	var night: Vector4=c.state(0.0,0.0,0.0,{"cloud":0.1})
	if c.refresh(clear,clear) or not is_equal_approx(c.confidence(clear,clear),1.0): return "R1.6 identical climate invalidated"
	if not c.refresh(clear,rain) or c.confidence(clear,rain)>0.01: return "R1.6 storm retained sunny reflection"
	if not c.refresh(clear,night) or c.confidence(clear,night)>0.01: return "R1.6 night retained daylight reflection"
	if c.refresh(clear,clear+Vector4(0.01,0.01,0,0)): return "R1.6 small climate change caused refresh"
	if c.state(2,-1,-1,{"cloud":3,"snow":0.8})!=Vector4(1,1,0,0.8): return "R1.6 climate clamping failed"
	var source:=Environment.new()
	var target:=Environment.new()
	source.fog_enabled=true
	source.fog_density=0.012
	source.fog_light_color=Color.BLUE
	c.copy_fog(target,source)
	if not target.fog_enabled or not is_equal_approx(target.fog_density,0.012) or target.fog_light_color!=Color.BLUE: return "R1.6 reflection fog mismatch"
	return ""
