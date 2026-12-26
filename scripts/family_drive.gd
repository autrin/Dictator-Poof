extends RefCounted
## Paths use metres in the chapter's XZ plane. Keep remaining samples in the
## existing road array so saves from the original waypoint system still load.
const HOME := Vector3(5.5, 0, -9)
const GRANDMA := Vector3(5.5, 0, -36)
const BAKERY := Vector3(-3.5, 0, -19)
const PARKING := {"bakery": BAKERY, "grandma": GRANDMA, "home": HOME, "visits": GRANDMA}
const QUARTER := 24

static func bend(road: Array[Vector3], a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for i in range(1, QUARTER+1):
		road.append(a.bezier_interpolate(b, c, d, float(i)/QUARTER))

## Return the number of samples to drive in reverse before shifting forward.
static func plan(road: Array[Vector3], trip: String) -> int:
	road.clear()
	match trip:
		"bakery":
			road.append(Vector3(5.5,0,-14))
			bend(road, road.back(), Vector3(5.5,0,-15.38), Vector3(4.38,0,-16.5), Vector3(3,0,-16.5))
			road.append(Vector3(-1,0,-16.5))
			bend(road, road.back(), Vector3(-2.38,0,-16.5), Vector3(-3.5,0,-17.62), BAKERY)
		"grandma":
			bend(road, BAKERY, Vector3(-3.5,0,-20.38), Vector3(-2.38,0,-21.5), Vector3(-1,0,-21.5))
			road.append(Vector3(3,0,-21.5))
			bend(road, road.back(), Vector3(4.38,0,-21.5), Vector3(5.5,0,-22.62), Vector3(5.5,0,-24))
			road.append(GRANDMA)
		"home", "visits":
			var start := GRANDMA if trip == "home" else HOME
			var along := Vector3.BACK if trip == "home" else Vector3.FORWARD
			var turn := start + Vector3.RIGHT * 3 + along * 3
			var exit := start + along * 6
			bend(road, start, start + along*1.66, turn - Vector3.RIGHT*1.66, turn)
			bend(road, turn, turn - Vector3.RIGHT*1.66, exit - along*1.66, exit)
			road.append(PARKING[trip])
			return QUARTER
	return 0

static func stopping_distance(at: Vector3, road: Array[Vector3], reverse: int) -> float:
	var distance := 0.0
	for i in range(reverse if reverse > 0 else road.size()):
		distance += at.distance_to(road[i])
		at = road[i]
		if distance > 4.0:
			break
	return distance
