extends RefCounted
# Presentation only. Movement, combat simulation and player animation stay full-rate.
# Distance bands have hysteresis to avoid toggling the mixer every frame.
static func actor_rate(distance: float,previous: int,priority: bool,cinematic: bool=false) -> int:
	if priority: return 0
	var near: float=11.0 if cinematic else 9.0
	var far: float=19.0 if cinematic else 16.0
	if previous==0 and distance<near+1.5: return 0
	if distance<near-1.5: return 0
	if previous==15 and distance>far-1.5: return 15
	if distance>far+1.5: return 15
	return 30

static func effect_limit(profile: String) -> int:
	return 24 if profile=="classic" else 36 if profile=="balanced" else 64 if profile=="cinematic" else 48

static func impact_count(profile: String,strong: bool) -> int:
	var high: int=10 if profile=="cinematic" else 8 if profile in ["high","ultra"] else 5
	return high if strong else maxi(2,floori(float(high)*0.5))

static func trail_rate(profile: String) -> float:
	return 60.0 if profile in ["ultra","cinematic"] else 45.0 if profile=="high" else 30.0
