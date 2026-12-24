extends Node
## Game time. One real second is one game minute. Time is only rewound to the morning
## when BOTH main characters are asleep (the game scene calls set_fast()).

signal minute_passed
signal day_changed
signal morning_came

const WAKE_HOUR := 7
const FAST_SPEED := 95.0   # game minutes per second while both are asleep
const MONTHS := ["января", "февраля", "марта", "апреля", "мая", "июня", "июля", "августа", "сентября", "октября", "ноября", "декабря"]
const MONTH_NAMES := ["Январь", "Февраль", "Март", "Апрель", "Май", "Июнь", "Июль", "Август", "Сентябрь", "Октябрь", "Ноябрь", "Декабрь"]
const WEEKDAYS := ["понедельник", "вторник", "среда", "четверг", "пятница", "суббота", "воскресенье"]

var year := 2026
var month := 1
var day := 1
var minutes := 480.0       # since midnight
var days_played := 0
var running := false
var fast := false


func _process(delta: float) -> void:
	if not running:
		return
	var before := int(minutes)
	minutes += delta * (FAST_SPEED if fast else 1.0)
	while minutes >= 1440.0:
		minutes -= 1440.0
		before -= 1440
		_next_day()
	if fast and _crossed_wake(before):
		minutes = WAKE_HOUR * 60.0
		fast = false
		morning_came.emit()
	if int(minutes) != before:
		minute_passed.emit()


func _crossed_wake(before: int) -> bool:
	var w := WAKE_HOUR * 60
	return before < w and int(minutes) >= w


func _next_day() -> void:
	days_played += 1
	day += 1
	if day > days_in(month, year):
		day = 1
		month += 1
		if month > 12:
			month = 1
			year += 1
	day_changed.emit()


func start_new() -> void:
	var d := Time.get_date_dict_from_system()
	year = d.year; month = d.month; day = d.day
	minutes = 8 * 60.0
	days_played = 0
	fast = false


func hour() -> int:
	return int(minutes) / 60


func hours_f() -> float:
	return minutes / 60.0


func is_night() -> bool:
	return minutes >= 22 * 60 or minutes < 6 * 60


func time_text() -> String:
	return "%02d:%02d" % [int(minutes) / 60, int(minutes) % 60]


func date_text() -> String:
	return "%d %s" % [day, MONTHS[month - 1]]


func weekday_text() -> String:
	return WEEKDAYS[weekday(year, month, day)]


## 0 = Monday
static func weekday(y: int, m: int, d: int) -> int:
	var t := [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4]
	if m < 3:
		y -= 1
	return (y + y / 4 - y / 100 + y / 400 + t[m - 1] + d + 6) % 7


static func days_in(m: int, y: int) -> int:
	if m == 2:
		return 29 if (y % 4 == 0 and y % 100 != 0) or y % 400 == 0 else 28
	return 30 if m in [4, 6, 9, 11] else 31


func to_dict() -> Dictionary:
	return {"year": year, "month": month, "day": day, "minutes": minutes, "days_played": days_played}


func from_dict(d: Dictionary) -> void:
	year = int(d.get("year", 2026))
	month = clampi(int(d.get("month", 1)), 1, 12)
	day = clampi(int(d.get("day", 1)), 1, days_in(month, year))
	minutes = clampf(d.get("minutes", 480.0), 0.0, 1439.0)
	days_played = int(d.get("days_played", 0))
	fast = false
