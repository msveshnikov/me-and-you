class_name Activity
extends RefCounted
## What a character is busy with: a place from Places.DB, one of its spots and an action.

enum Phase { GO, SETTLE, DO }

var place := ""
var spot := 0
var action := {}
var phase := Phase.GO
var time := 0.0          # seconds in DO
var limit := -1.0        # an autonomous character leaves after this many seconds, -1 = stays
var together := false


func id() -> String:
	return action.get("as", action.get("id", ""))


func spot_data() -> Dictionary:
	return Places.DB[place].spots[spot]


func pose() -> String:
	return action.get("pose", spot_data().pose)


func body_position() -> Vector2:
	return spot_data().at + action.get("shift", Vector2.ZERO)


func is_timed() -> bool:
	return action.get("type", "hold") == "timed"
