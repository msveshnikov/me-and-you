extends Node
## Seasons follow the calendar strictly; the weather is drawn with odds that depend on the season.

signal changed

enum Kind { SUN, CLOUDS, RAIN, SNOW, FOG }
const NAMES := ["солнечно", "облачно", "дождь", "снег", "туман"]
const ICONS := ["w_sun", "w_cloud", "w_rain", "w_snow", "w_fog"]
const SEASONS := ["winter", "spring", "summer", "autumn"]
const SEASON_NAMES := {"winter": "зима", "spring": "весна", "summer": "лето", "autumn": "осень"}
const ODDS := {
	"winter": [22, 28, 0, 42, 8],
	"spring": [42, 26, 26, 0, 6],
	"summer": [64, 18, 18, 0, 0],
	"autumn": [22, 28, 38, 0, 12],
}

var kind := Kind.SUN
var hours_left := 6.0


func _ready() -> void:
	Clock.minute_passed.connect(_tick)


func season() -> String:
	return season_of(Clock.month)


static func season_of(m: int) -> String:
	return SEASONS[(m % 12) / 3]


func _tick() -> void:
	hours_left -= (Clock.FAST_SPEED / 60.0 if Clock.fast else 1.0) / 60.0
	if hours_left <= 0.0 or (kind == Kind.SNOW and season() != "winter"):
		roll()


func roll() -> void:
	var odds: Array = ODDS[season()].duplicate()
	if Clock.month in [11, 3]:   # first and last snow
		odds[Kind.SNOW] = 12
	odds[kind] = int(odds[kind] * 0.5)   # change happens more often than not
	var total := 0
	for o: int in odds:
		total += o
	var r := randi() % total
	for i in odds.size():
		r -= odds[i]
		if r < 0:
			kind = i as Kind
			break
	hours_left = randf_range(3.0, 9.0)
	changed.emit()


func icon() -> String:
	if kind == Kind.SUN and Clock.is_night():
		return "w_moon"
	return ICONS[kind]


func text() -> String:
	return "ясно" if kind == Kind.SUN and Clock.is_night() else NAMES[kind]


func to_dict() -> Dictionary:
	return {"kind": kind, "hours_left": hours_left}


func from_dict(d: Dictionary) -> void:
	kind = clampi(int(d.get("kind", 0)), 0, 4) as Kind
	hours_left = d.get("hours_left", 4.0)
	changed.emit()
