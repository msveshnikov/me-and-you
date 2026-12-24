class_name Places
## What can be done in the apartment and where. To add furniture or an activity, add an entry here.
##
## place:  name, focus (where the hint arrow is drawn), spots, pair (two neighbouring spots), actions
## spot:   approach (free floor in front of it), at (where the body is during the action), pose
## action: id, title (menu), status (what the character is doing)
##   type      "hold"  - lasts until the player leaves (autonomous characters leave after `auto` seconds)
##             "timed" - lasts `time` seconds, then `effect` happens
##   with      "partner": the second character is invited to the neighbouring spot
##   needs     change per second:  energy, food, fun, love, clean
##   ai        how attractive it is for an autonomous character (0 or missing = only on the player's order)
##   hours     hours of the day when an autonomous character may choose it
##   prop, loop, effect, face, pose - optional details

const SOFA_POSE := "sit_down"

const DB := {
	"bed": {
		"name": "Кровать", "focus": Vector2(152, 100), "pair": [0, 1],
		"spots": [
			{"approach": Vector2(94, 126), "at": Vector2(132, 115), "pose": "lie"},
			{"approach": Vector2(211, 126), "at": Vector2(171, 115), "pose": "lie"},
		],
		"actions": [
			{"id": "sleep", "title": "Лечь спать", "status": "спит", "type": "hold", "needs": {"energy": 0.35}, "ai": 1.0},
			{"id": "sleep2", "title": "Лечь спать вместе", "status": "спит", "type": "hold", "with": "partner", "as": "sleep", "needs": {"energy": 0.35, "love": 0.2}},
			{"id": "rest", "title": "Полежать", "status": "лежит в кровати", "type": "hold", "auto": [20, 40], "needs": {"energy": 0.5, "fun": 0.1}, "ai": 0.5, "hours": [10, 23]},
			{"id": "rest2", "title": "Полежать вместе", "status": "лежит в кровати", "type": "hold", "with": "partner", "as": "rest", "auto": [22, 40], "needs": {"energy": 0.4, "love": 0.6}},
		],
	},
	"sofa": {
		"name": "Диван", "focus": Vector2(382, 112), "pair": [0, 1],
		"spots": [
			{"approach": Vector2(358, 163), "at": Vector2(358, 159), "pose": SOFA_POSE},
			{"approach": Vector2(388, 163), "at": Vector2(387, 159), "pose": SOFA_POSE},
			{"approach": Vector2(422, 163), "at": Vector2(422, 159), "pose": SOFA_POSE},
		],
		"actions": [
			{"id": "sit", "title": "Посидеть", "status": "отдыхает на диване", "type": "hold", "auto": [18, 38], "needs": {"energy": 0.35, "fun": 0.2}, "ai": 0.8},
			{"id": "tv", "title": "Смотреть телевизор", "status": "смотрит телевизор", "type": "hold", "auto": [28, 60], "pose": "sit_right", "shift": Vector2(0, -6), "needs": {"energy": 0.1, "fun": 0.9}, "ai": 1.0, "hours": [9, 24]},
			{"id": "read", "title": "Почитать книгу", "status": "читает книгу", "type": "hold", "auto": [25, 50], "prop": "book", "needs": {"energy": 0.1, "fun": 0.7}, "ai": 0.7},
			{"id": "sit2", "title": "Посидеть вместе", "status": "сидит на диване вдвоём", "type": "hold", "with": "partner", "as": "sit", "auto": [22, 42], "needs": {"energy": 0.2, "fun": 0.3, "love": 0.35}, "ai": 0.8, "hours": [9, 24]},
			{"id": "tv2", "title": "Смотреть телевизор вместе", "status": "смотрит телевизор вдвоём", "type": "hold", "with": "partner", "as": "tv", "auto": [32, 64], "needs": {"fun": 0.9, "love": 0.25}, "ai": 0.9, "hours": [16, 24]},
		],
	},
	"armchair": {
		"name": "Кресло", "focus": Vector2(319, 56),
		"spots": [{"approach": Vector2(322, 105), "at": Vector2(320, 90), "pose": "sit_down"}],
		"actions": [
			{"id": "sit", "title": "Посидеть", "status": "сидит в кресле", "type": "hold", "auto": [18, 34], "needs": {"energy": 0.4, "fun": 0.2}, "ai": 0.6},
			{"id": "read", "title": "Почитать книгу", "status": "читает в кресле", "type": "hold", "auto": [25, 55], "prop": "book", "needs": {"energy": 0.1, "fun": 0.8}, "ai": 0.9},
		],
	},
	"balcony_chair": {
		"name": "Кресло на балконе", "focus": Vector2(596, 62),
		"spots": [{"approach": Vector2(584, 106), "at": Vector2(596, 98), "pose": "sit_left"}],
		"actions": [{"id": "sit", "title": "Посидеть на балконе", "status": "отдыхает на балконе", "type": "hold", "auto": [20, 42], "needs": {"energy": 0.3, "fun": 0.5}, "ai": 0.7, "hours": [8, 23]}],
	},
	"pouf": {
		"name": "Пуф", "focus": Vector2(83, 202),
		"spots": [{"approach": Vector2(84, 237), "at": Vector2(84, 223), "pose": "sit_down"}],
		"actions": [{"id": "sit", "title": "Присесть", "status": "сидит на пуфе", "type": "hold", "auto": [12, 24], "needs": {"energy": 0.3}, "ai": 0.3}],
	},
	"vanity": {
		"name": "Столик", "focus": Vector2(243, 60),
		"spots": [{"approach": Vector2(243, 112), "at": Vector2(243, 108), "pose": "sit_up"}],
		"actions": [{"id": "sit", "title": "Посидеть за столиком", "status": "сидит за столиком", "type": "hold", "auto": [14, 28], "needs": {"clean": 0.5, "fun": 0.3}, "ai": 0.4}],
	},
	"computer": {
		"name": "Компьютер", "focus": Vector2(562, 222),
		"spots": [{"approach": Vector2(545, 286), "at": Vector2(565, 282), "pose": "sit_up"}],
		"actions": [
			{"id": "work", "title": "Поработать", "status": "работает за компьютером", "type": "hold", "auto": [35, 75], "loop": "typing", "needs": {"energy": -0.15, "fun": 0.2}, "ai": 0.9, "hours": [9, 19]},
			{"id": "play", "title": "Поиграть", "status": "играет за компьютером", "type": "hold", "auto": [30, 60], "loop": "typing", "needs": {"fun": 1.0}, "ai": 0.8, "hours": [10, 24]},
		],
	},
	"table": {
		"name": "Обеденный стол", "focus": Vector2(420, 236), "pair": [0, 1],
		"spots": [
			{"approach": Vector2(403, 234), "at": Vector2(403, 249), "pose": "sit_down"},
			{"approach": Vector2(436, 234), "at": Vector2(436, 249), "pose": "sit_down"},
			{"approach": Vector2(403, 311), "at": Vector2(403, 303), "pose": "sit_up"},
			{"approach": Vector2(436, 311), "at": Vector2(436, 303), "pose": "sit_up"},
		],
		"actions": [
			{"id": "sit", "title": "Сесть за стол", "status": "сидит за столом", "type": "hold", "auto": [18, 34], "needs": {"energy": 0.2, "food": 0.6}, "ai": 0.5, "hours": [8, 23]},
			{"id": "sit2", "title": "Посидеть за столом вместе", "status": "сидит за столом вдвоём", "type": "hold", "with": "partner", "as": "sit", "auto": [22, 42], "needs": {"food": 0.8, "love": 0.35}, "ai": 0.7, "hours": [8, 23]},
			{"id": "cake", "title": "Съесть кусочек торта", "status": "ест праздничный торт", "type": "timed", "time": 7.0, "if": "cake", "needs": {"food": 3.0, "fun": 3.0}, "effect": "cake", "ai": 1.2},
		],
	},
	"stove": {
		"name": "Плита", "focus": Vector2(449, 341),
		"spots": [{"approach": Vector2(449, 342), "at": Vector2(449, 342), "pose": "idle_down"}],
		"actions": [
			{"id": "tea", "title": "Заварить чай", "status": "заваривает чай", "type": "timed", "time": 6.0, "loop": "kettle", "end_sfx": "pour", "effect": "carry:tea", "ai": 0.6, "needs": {"food": 0.5}, "hours": [7, 23]},
			{"id": "coffee", "title": "Сварить кофе", "status": "варит кофе", "type": "timed", "time": 6.0, "loop": "kettle", "end_sfx": "pour", "effect": "carry:coffee", "ai": 0.6, "needs": {"food": 0.5}, "hours": [7, 17]},
		],
	},
	"kitchen_sink": {
		"name": "Мойка", "focus": Vector2(506, 341),
		"spots": [{"approach": Vector2(506, 342), "at": Vector2(506, 342), "pose": "idle_down"}],
		"actions": [{"id": "dishes", "title": "Помыть посуду", "status": "моет посуду", "type": "timed", "time": 8.0, "loop": "tap", "needs": {"clean": 0.6}, "effect": "", "ai": 0.35, "hours": [8, 23]}],
	},
	"fridge": {
		"name": "Холодильник", "focus": Vector2(580, 300),
		"spots": [{"approach": Vector2(549, 322), "at": Vector2(549, 322), "pose": "idle_right"}],
		"actions": [
			{"id": "snack", "title": "Взять что-нибудь перекусить", "status": "выбирает, что бы съесть", "type": "timed", "time": 2.6, "sfx": "fridge_open", "end_sfx": "fridge_close", "effect": "carry:snack", "ai": 0.8, "needs": {"food": 0.5}},
			{"id": "look", "title": "Заглянуть в холодильник", "status": "смотрит в холодильник", "type": "timed", "time": 3.0, "sfx": "fridge_open", "end_sfx": "fridge_close", "effect": ""},
		],
	},
	"bath_sink": {
		"name": "Раковина", "focus": Vector2(115, 256),
		"spots": [{"approach": Vector2(115, 291), "at": Vector2(115, 291), "pose": "idle_up"}],
		"actions": [
			{"id": "wash", "title": "Умыться", "status": "умывается", "type": "timed", "time": 5.0, "loop": "tap", "needs": {"clean": 7.0}, "effect": "", "ai": 0.7},
			{"id": "teeth", "title": "Почистить зубы", "status": "чистит зубы", "type": "timed", "time": 6.0, "loop": "brush", "needs": {"clean": 7.0}, "effect": "", "ai": 0.6},
		],
	},
	"washer": {
		"name": "Стиральная машина", "focus": Vector2(170, 334),
		"spots": [{"approach": Vector2(168, 338), "at": Vector2(168, 338), "pose": "idle_down"}],
		"actions": [{"id": "laundry", "title": "Запустить стирку", "status": "загружает стирку", "type": "timed", "time": 4.0, "needs": {"clean": 2.0}, "effect": "laundry", "ai": 0.25, "hours": [9, 21]}],
	},
	"wardrobe": {
		"name": "Шкаф", "focus": Vector2(48, 128),
		"spots": [{"approach": Vector2(66, 150), "at": Vector2(66, 150), "pose": "idle_left"}],
		"actions": [{"id": "sort", "title": "Разобрать вещи", "status": "разбирает вещи в шкафу", "type": "timed", "time": 6.0, "sfx": "blanket", "needs": {"clean": 1.5}, "effect": "", "ai": 0.25, "hours": [9, 22]}],
	},
	"bookshelf": {
		"name": "Полка с книгами", "focus": Vector2(284, 122),
		"spots": [{"approach": Vector2(299, 150), "at": Vector2(299, 150), "pose": "idle_left"}],
		"actions": [{"id": "browse", "title": "Полистать книги", "status": "листает книги", "type": "timed", "time": 6.0, "sfx": "page", "end_sfx": "page", "prop": "book", "needs": {"fun": 2.0}, "effect": "", "ai": 0.3}],
	},
	"window": {
		"name": "Окно", "focus": Vector2(396, 50),
		"spots": [{"approach": Vector2(384, 84), "at": Vector2(384, 84), "pose": "idle_up"}, {"approach": Vector2(410, 84), "at": Vector2(410, 84), "pose": "idle_up"}],
		"pair": [0, 1],
		"actions": [
			{"id": "look", "title": "Посмотреть в окно", "status": "смотрит в окно", "type": "hold", "auto": [9, 18], "needs": {"fun": 0.7}, "ai": 0.5},
			{"id": "look2", "title": "Посмотреть в окно вместе", "status": "смотрит в окно вдвоём", "type": "hold", "with": "partner", "as": "look", "auto": [12, 22], "needs": {"fun": 0.6, "love": 0.8}, "ai": 0.5},
		],
	},
	"tree": {
		"name": "Ёлка", "focus": Vector2(494, 28), "if": "tree",
		"spots": [{"approach": Vector2(503, 134), "at": Vector2(503, 134), "pose": "idle_up"}],
		"actions": [
			{"id": "admire", "title": "Полюбоваться ёлкой", "status": "любуется ёлкой", "type": "hold", "auto": [9, 16], "needs": {"fun": 0.9}, "ai": 0.5},
			{"id": "lights", "title": "Включить или выключить гирлянду", "status": "возится с гирляндой", "type": "timed", "time": 0.8, "effect": "garland"},
			{"id": "gift", "title": "Открыть подарок", "status": "открывает подарок", "type": "timed", "time": 3.0, "if": "gift", "effect": "gift", "needs": {"fun": 8.0}, "ai": 1.5},
		],
	},
	"tv": {
		"name": "Телевизор", "focus": Vector2(516, 146),
		"spots": [{"approach": Vector2(499, 176), "at": Vector2(499, 176), "pose": "idle_right"}],
		"actions": [{"id": "toggle", "title": "Включить или выключить", "status": "переключает телевизор", "type": "timed", "time": 0.6, "effect": "tv"}],
	},
	"lamp_left": {
		"name": "Лампа", "focus": Vector2(91, 54),
		"spots": [{"approach": Vector2(91, 107), "at": Vector2(91, 107), "pose": "idle_up"}],
		"actions": [{"id": "toggle", "title": "Включить или выключить", "status": "включает лампу", "type": "timed", "time": 0.4, "effect": "lamp:0"}],
	},
	"lamp_right": {
		"name": "Лампа", "focus": Vector2(212, 44),
		"spots": [{"approach": Vector2(212, 107), "at": Vector2(212, 107), "pose": "idle_up"}],
		"actions": [{"id": "toggle", "title": "Включить или выключить", "status": "включает лампу", "type": "timed", "time": 0.4, "effect": "lamp:1"}],
	},
	"bowls_yuna": {
		"name": "Миски Юны", "focus": Vector2(265, 316),
		"spots": [{"approach": Vector2(265, 345), "at": Vector2(265, 345), "pose": "idle_up"}],
		"actions": [{"id": "feed", "title": "Насыпать корм", "status": "кормит Юну", "type": "timed", "time": 2.5, "sfx": "eat", "effect": "feed:yuna", "ai": 0.3, "needs": {"fun": 1.0}}],
	},
	"bowls_richard": {
		"name": "Миски Ричарда", "focus": Vector2(297, 316),
		"spots": [{"approach": Vector2(297, 345), "at": Vector2(297, 345), "pose": "idle_up"}],
		"actions": [{"id": "feed", "title": "Насыпать корм", "status": "кормит Ричарда", "type": "timed", "time": 2.5, "sfx": "eat", "effect": "feed:richard", "ai": 0.3, "needs": {"fun": 1.0}}],
	},
	"plant_living": {
		"name": "Цветок", "focus": Vector2(290, 176),
		"spots": [{"approach": Vector2(304, 217), "at": Vector2(304, 217), "pose": "idle_left"}],
		"actions": [{"id": "water", "title": "Полить цветок", "status": "поливает цветок", "type": "timed", "time": 3.0, "sfx": "watering", "effect": "water", "ai": 0.2, "needs": {"fun": 1.0}, "hours": [8, 21]}],
	},
	"plant_hall": {
		"name": "Цветок", "focus": Vector2(330, 428),
		"spots": [{"approach": Vector2(314, 452), "at": Vector2(314, 452), "pose": "idle_right"}],
		"actions": [{"id": "water", "title": "Полить цветок", "status": "поливает цветок", "type": "timed", "time": 3.0, "sfx": "watering", "effect": "water", "ai": 0.2, "needs": {"fun": 1.0}, "hours": [8, 21]}],
	},
	"plant_balcony": {
		"name": "Цветок", "focus": Vector2(610, 170),
		"spots": [{"approach": Vector2(606, 184), "at": Vector2(606, 184), "pose": "idle_down"}],
		"actions": [{"id": "water", "title": "Полить цветок", "status": "поливает цветок", "type": "timed", "time": 3.0, "sfx": "watering", "effect": "water", "ai": 0.2, "needs": {"fun": 1.0}, "hours": [8, 21]}],
	},
	"plant_bedroom": {
		"name": "Цветок", "focus": Vector2(68, 38),
		"spots": [{"approach": Vector2(68, 92), "at": Vector2(68, 92), "pose": "idle_up"}],
		"actions": [{"id": "water", "title": "Полить цветок", "status": "поливает цветок", "type": "timed", "time": 3.0, "sfx": "watering", "effect": "water", "ai": 0.2, "needs": {"fun": 1.0}, "hours": [8, 21]}],
	},
}

## Tender things between Liza and Stepa.  dist: how far apart they stand, pose: frames of the pair sheet
const PAIR := {
	"hug": {"title": "Обнять", "status": "обнимается", "pose": "hug", "time": 5.0, "love": 22.0, "ai": 1.0},
	"kiss": {"title": "Поцеловать", "status": "целуется", "pose": "kiss", "time": 3.6, "love": 22.0, "ai": 0.8},
	"back": {"title": "Обнять со спины", "status": "обнимается", "pose": "back", "time": 5.0, "love": 22.0, "ai": 0.7},
	"pat": {"title": "Погладить по голове", "status": "гладит по голове", "pose": "pat", "time": 4.0, "love": 16.0, "ai": 0.7},
}


static func action(place: String, id: String) -> Dictionary:
	if DB.has(place):
		for a: Dictionary in DB[place].actions:
			if a.id == id:
				return a
	return {}
