# =============================================================================
# game_data.gd — Глобальный синглтон (Autoload)
# Хранит все данные об героях, картах и текущем состоянии выбора.
# ТЕРМИНОЛОГИЯ: атака → ярость, здоровье → психика
# =============================================================================
extends Node

# ---------------------------------------------------------------------------
# КОНСТАНТЫ ЦВЕТОВ
# ---------------------------------------------------------------------------
const COLOR_BG_DARK := Color("#2c1810")
const COLOR_BG_PANEL := Color("#3d2817")
const COLOR_GOLD := Color("#d4af37")
const COLOR_GOLD_HOVER := Color("#f4d03f")
const COLOR_GOLD_PRESSED := Color("#b8860b")
const COLOR_TEXT_LIGHT := Color("#f5e6c8")
const COLOR_TEXT_DESCRIPTION := Color("#d4c5a0")
const COLOR_MANA := Color("#2471a3")
const COLOR_MANA_BRIGHT := Color("#3498db")
const COLOR_HEALTH := Color("#c0392b")          # психика
const COLOR_ATTACK := Color("#e67e22")          # ярость
const COLOR_OVERLAY := Color(0, 0, 0, 0.7)
const COLOR_PANEL_BORDER := Color("#5a3a1a")
const COLOR_SELECTED_GLOW := Color("#ffd700")

# Лейблы для UI
const LABEL_ATTACK := "Ярость"
const LABEL_HEALTH := "Психика"
const LABEL_MANA := "Мана"

# ---------------------------------------------------------------------------
# ДАННЫЕ ИГРЫ
# ---------------------------------------------------------------------------
var heroes: Array = []
var neutral_cards: Array = []
var selected_hero: Dictionary = {}
var game_mode: String = "bot"
var network_hero: Dictionary = {}

# ---------------------------------------------------------------------------
# ШРИФТЫ
# ---------------------------------------------------------------------------
const PATH_FONT_BELWE    = "res://assets/fonts/belwe.otf"
const PATH_FONT_FRANKLIN = "res://assets/fonts/franklin_gothic.otf"

var font_belwe:    FontFile = null
var font_franklin: FontFile = null

func _load_fonts():
	if ResourceLoader.exists(PATH_FONT_BELWE):
		font_belwe = load(PATH_FONT_BELWE)
	if ResourceLoader.exists(PATH_FONT_FRANKLIN):
		font_franklin = load(PATH_FONT_FRANKLIN)

func _ready():
	_load_fonts()
	_load_neutral_cards()
	_load_heroes()
	print("[GameData] Загружено героев: ", heroes.size())
	print("[GameData] Загружено нейтральных карт: ", neutral_cards.size())
	for hero in heroes:
		var deck_size: int = hero.get("class_deck", []).size()
		print("  → %s: %d классовых карт" % [hero.get("name", "?"), deck_size])

# ---------------------------------------------------------------------------
# НЕЙТРАЛЬНЫЕ КАРТЫ (8 карт, 10 экземпляров)
# ---------------------------------------------------------------------------
func _load_neutral_cards():
	neutral_cards = [
		{
			"id": "n_raigebaiter", "name": "Рейджбайтер", "cost": 5,
			"type": "minion", "attack": 3, "health": 4,
			"tribe": "Урод",
			"rarity": "rare",
			"description": "Пока жив, поджигает всех существ противника: они получают по 1 ед. урона каждый ход.",
			"keywords": ["аура_урон_врагам"],
			"copies": 1
		},
		{
			"id": "n_shablony", "name": "Скачать шаблоны для троллинга", "cost": 3,
			"type": "spell",
			"spell_school": "Наезд",
			"rarity": "common",
			"description": "Вы берёте 2 карты.",
			"copies": 1
		},
		{
			"id": "n_harchok", "name": "Харчок в ебало", "cost": 2,
			"type": "spell",
			"spell_school": "Наезд",
			"rarity": "common",
			"description": "Наносит 3 ед. урона выбранному существу.",
			"copies": 1
		},
		{
			"id": "n_pampers", "name": "Зеркальный памперс", "cost": 3,
			"type": "spell",
			"spell_school": "Тильт",
			"rarity": "common",
			"description": "+3 к броне и вы берёте карту.",
			"copies": 1
		},
		{
			"id": "n_pizza", "name": "Пицца с ананасиками", "cost": 2,
			"type": "spell",
			"spell_school": "Панч",
			"rarity": "common",
			"description": "Даёт существу +2/+2.",
			"copies": 1
		},
		{
			"id": "n_shkolnik", "name": "Школьник-вкачер", "cost": 1,
			"type": "minion", "attack": 1, "health": 1,
			"tribe": "Урод",
			"rarity": "common",
			"description": "Боевой клич: наносит 1 ед. урона выбранному существу противника.",
			"keywords": ["боевой_клич"],
			"copies": 2
		},
		{
			"id": "n_troll_xivivaid", "name": "Тролль с Ксививайда", "cost": 3,
			"type": "minion", "attack": 3, "health": 4,
			"tribe": "Урод",
			"rarity": "common",
			"description": "Провокация.",
			"keywords": ["провокация"],
			"copies": 2
		},
		{
			"id": "n_hueta", "name": "Хуета вкаченная", "cost": 2,
			"type": "minion", "attack": 1, "health": 2,
			"tribe": "Урод",
			"rarity": "common",
			"description": "Предсмертный хрип: вы берёте 1 карту.",
			"keywords": ["предсмертный_хрип"],
			"copies": 1
		},
	]

# ---------------------------------------------------------------------------
# ГЕРОИ И ИХ КОЛОДЫ
# ---------------------------------------------------------------------------
func _load_heroes():
	heroes = [
		_make_matvey(),
		_make_pablo(),
		_make_bogdan(),
		_make_timoha(),
		_make_oleg(),
	]

# ===== МАТВЕЙ ШАТАЛОВ — КОНТРОЛЬ =====
func _make_matvey() -> Dictionary:
	return {
		"id": "matvey",
		"name": "Матвей Шаталов",
		"color": Color("#27ae60"),
		"description": "Тихий стратег. Пока остальные орут, Матвей молча душнит и доводит до безумия. Слабое начало — убийственный лейт.",
		"hero_power": {
			"name": "Душним",
			"cost": 2,
			"description": "Увеличивает стоимость случайной карты в руке противника на 1 (макс. 10)."
		},
		"playstyle": "Контроль",
		"health": 30,
		"tagline": "«Ты не понимаешь, я тебе сейчас объясню...»",
		"class_deck": [
			{
				"id": "mat_vilka", "name": "Вилка в ногу", "cost": 2,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Наносит 2 ед. урона существу. Если оно союзное — берёте 2 карты.",
				"copies": 2
			},
			{
				"id": "mat_kinut", "name": "Кинуть в бою", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Следующий урон, получаемый вами на этом ходу, отменяется и перенаправляется в выбранное существо.",
				"copies": 2
			},
			{
				"id": "mat_kadyk", "name": "Удар в кадык", "cost": 2,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Наносит 1 ед. урона. Накладывает безмолвие. Если цель — вражеский герой, он не может использовать заклинания 1 ход.",
				"copies": 1
			},
			{
				"id": "mat_nerd", "name": "Нёрд🤓🤓", "cost": 3,
				"type": "minion", "attack": 1, "health": 4,
				"tribe": "Урод", "rarity": "common",
				"description": "В конце вашего хода увеличивает стоимость случайной карты врага на 1.",
				"copies": 2
			},
			{
				"id": "mat_micro", "name": "Усиление микрофона", "cost": 4,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Наносит 1 ед. урона всем вражеским персонажам 3 раза.",
				"copies": 1
			},
			{
				"id": "mat_neuroset", "name": "Нейросеть", "cost": 4,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "epic",
				"description": "Копирует 2 случайные карты из руки противника. Если у вас меньше 15 ед. психики — вместо этого ВОРУЕТ 1 карту.",
				"copies": 1
			},
			{
				"id": "mat_socio", "name": "Социофобия", "cost": 4,
				"type": "spell", "spell_school": "Тильт", "rarity": "epic",
				"description": "Ваш герой не может получить больше 1 урона за раз до начала вашего следующего хода. Вы берёте карту.",
				"copies": 1
			},
			{
				"id": "mat_travma", "name": "Детская травма", "cost": 4,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "rare",
				"description": "Наносит 3-м случайным вражеским персонажам по 3 урона.",
				"copies": 1
			},
			{
				"id": "mat_saper", "name": "Сапёр", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "common",
				"description": "Секрет: если вашего персонажа атакуют, враг получает 6 урона.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "mat_ulybka", "name": "Улыбка 15 см", "cost": 7,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "epic",
				"description": "Очаровывает случайное существо соперника — оно переходит на вашу сторону.",
				"copies": 1
			},
			{
				"id": "mat_kampus", "name": "Вонючий кампус", "cost": 2,
				"type": "spell", "spell_school": "Гниль", "rarity": "common",
				"description": "Наносит существу по 2 ед. урона каждый ход.",
				"copies": 1
			},
			{
				"id": "mat_gorshok", "name": "Горшок на голове", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Секрет: при получении урона отменяет его.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "mat_kasha", "name": "Каша", "cost": 3,
				"type": "spell", "spell_school": "Light Triad", "rarity": "common",
				"description": "Восстанавливает 6 ед. психики, но наносит вашим существам 1 урона.",
				"copies": 1
			},
			{
				"id": "mat_babka", "name": "Наебать бабку", "cost": 4,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Вы получаете 2 пустых кристалла маны.",
				"copies": 1
			},
			{
				"id": "mat_svat", "name": "Сват уёбка", "cost": 4,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "rare",
				"description": "Уничтожает случайное вражеское существо.",
				"copies": 1
			},
			{
				"id": "mat_dasha", "name": "Даша Сошникова", "cost": 8,
				"type": "minion", "attack": 8, "health": 8,
				"tribe": "Урод", "rarity": "legendary",
				"description": "Провокация. Если получает урон — противник сбрасывает случайную карту.",
				"keywords": ["провокация"],
				"copies": 1
			},
			{
				"id": "mat_passiv", "name": "Пассивная агрессия", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Секрет: когда враг использует заклинание, вы кладёте в руку его копию.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "mat_matanaliz", "name": "Мат. анализ", "cost": 2,
				"type": "spell", "spell_school": "Light Triad", "rarity": "common",
				"description": "Вы раскапываете заклинание из своей колоды.",
				"copies": 1
			},
		]
	}

# ===== КРУТОЙ ПАБЛО — КОМБО =====
func _make_pablo() -> Dictionary:
	return {
		"id": "pablo",
		"name": "Крутой Пабло",
		"color": Color("#c0392b"),
		"description": "Легендарный добряк... пока мама дома. Мастер комбо, исцелений и неожиданных превращений. Берегись Зелёного Гиганта.",
		"hero_power": {
			"name": "Фотосинтез",
			"cost": 2,
			"description": "Восстанавливает 2 ед. психики выбранному персонажу."
		},
		"playstyle": "Комбо",
		"health": 30,
		"tagline": "«Я добрый, пока мама дома»",
		"class_deck": [
			{
				"id": "pab_rostok", "name": "Росток", "cost": 2,
				"type": "minion", "attack": 0, "health": 2,
				"tribe": "Урод", "rarity": "common",
				"description": "В конце вашего хода восстанавливает союзникам 1 ед. психики.",
				"copies": 2
			},
			{
				"id": "pab_nipooon", "name": "НИПОООН", "cost": 3,
				"type": "spell", "spell_school": "Light Triad", "rarity": "rare",
				"description": "Секрет: когда вражеское существо наносит больше 3 урона — уничтожает его.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "pab_chivooo", "name": "Чивоооо?", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Секрет: отменяет вражеское заклинание. Пабло не понял смысл сложных слов.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "pab_taksa", "name": "Такса Моня", "cost": 5,
				"type": "minion", "attack": 2, "health": 4,
				"tribe": "Зверь", "rarity": "epic",
				"description": "Заклинания врага стоят на 2 больше.",
				"copies": 1
			},
			{
				"id": "pab_kaktus", "name": "Кактус", "cost": 3,
				"type": "spell", "spell_school": "Light Triad", "rarity": "common",
				"description": "Ваш герой получает щит на 5 ед. и наносит 1 ед. урона тому, кто его атакует.",
				"copies": 1
			},
			{
				"id": "pab_kubok", "name": "Кубок", "cost": 3,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Эхо. Кидает кубок, который наносит 3 ед. урона.",
				"keywords": ["эхо"],
				"copies": 2
			},
			{
				"id": "pab_arifmetika", "name": "Арифметика", "cost": 2,
				"type": "spell", "spell_school": "Light Triad", "rarity": "rare",
				"description": "Даёт маны, равное непотраченной мане противника на прошлом ходу.",
				"copies": 2
			},
			{
				"id": "pab_vikl_micro", "name": "Выключенный микрофон", "cost": 0,
				"type": "spell", "spell_school": "Light Triad", "rarity": "rare",
				"description": "Пабло не может использовать заклинания следующий ход, но восстанавливает 6 ед. психики.",
				"copies": 1
			},
			{
				"id": "pab_matadora", "name": "МАТАДОРА!", "cost": 7,
				"type": "spell", "spell_school": "Наезд", "rarity": "epic",
				"description": "Наносит 5 ед. урона всем противникам и замораживает их.",
				"keywords": ["замораживание"],
				"copies": 1
			},
			{
				"id": "pab_dobrota", "name": "Доброта", "cost": 5,
				"type": "spell", "spell_school": "Light Triad", "rarity": "rare",
				"description": "Говорит комплимент врагу. Враг в замешательстве сбрасывает случайную карту.",
				"copies": 1
			},
			{
				"id": "pab_vsmysle", "name": "Всмысле?", "cost": 4,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Пабло нихуя не понимает... Стоимость карт в руке уменьшается на 1.",
				"copies": 2
			},
			{
				"id": "pab_murino", "name": "Мурино-стайл", "cost": 5,
				"type": "spell", "spell_school": "Наезд", "rarity": "epic",
				"description": "Пабло вспоминает, что он из Мурино. Даёт +2 кристалла маны (постоянных).",
				"copies": 1
			},
			{
				"id": "pab_zeleniy", "name": "Зелёный человечек", "cost": 10,
				"type": "hero_card", "rarity": "legendary",
				"description": "Мама ушла в магазин. Пабло больше не добрый. Уничтожает всё поле молнией, восстанавливает 15 психики.",
				"new_hero_power": {
					"name": "Пересчёт",
					"cost": 2,
					"description": "Наносит урон, равный количеству карт в руке, случайно распределяемый между противниками."
				},
				"copies": 1
			},
			{
				"id": "pab_minecrafter", "name": "Майнкрафтер", "cost": 3,
				"type": "minion", "attack": 2, "health": 4,
				"tribe": "Урод", "rarity": "common",
				"description": "В конце вашего хода даёт «Булыжник» (0 маны) — наносит 1 ед. урона.",
				"copies": 2
			},
			{
				"id": "pab_dom_kaktus", "name": "Домашний кактус", "cost": 2,
				"type": "minion", "attack": 1, "health": 3,
				"tribe": "Урод", "rarity": "common",
				"description": "Яд.",
				"keywords": ["яд"],
				"copies": 1
			},
		]
	}

# ===== БОГДАН КОМАРОВ — АГРЕССИЯ =====
func _make_bogdan() -> Dictionary:
	return {
		"id": "bogdan",
		"name": "Богдан Комаров",
		"color": Color("#2980b9"),
		"description": "Агрессивный фидер из Боровичей. Бьёт первым, думает потом. Сильное начало, слабый лейт — побеждай быстро или умри.",
		"hero_power": {
			"name": "Гений фида",
			"cost": 2,
			"description": "Наносит 1 ед. урона существу, но оно получает +2 к ярости."
		},
		"playstyle": "Агрессия",
		"health": 30,
		"tagline": "«Феноменально!»",
		"class_deck": [
			{
				"id": "bog_smert_otca", "name": "Смерть отца", "cost": 1,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "common",
				"description": "Богдан берёт 2 карты, но теряет 3 психики.",
				"copies": 2
			},
			{
				"id": "bog_chipsy", "name": "Чипсы патруль", "cost": 4,
				"type": "spell", "spell_school": "Наезд", "rarity": "epic",
				"description": "Призывает Палыча: провокация 3/3. Пока он жив, все ваши существа получают +1/+1.",
				"copies": 1
			},
			{
				"id": "bog_belya", "name": "Кот Беля", "cost": 3,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Выпускает кота Белю (3/2, Рывок). После атаки Беля возвращается в колоду.",
				"copies": 1
			},
			{
				"id": "bog_0days", "name": "0 дней с женщиной", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Ваши существа получают маскировку.",
				"keywords": ["маскировка"],
				"copies": 1
			},
			{
				"id": "bog_punk", "name": "ПАНК", "cost": 1,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Богдан харкает под ноги выбранному существу — оно получает -2 к ярости.",
				"copies": 1
			},
			{
				"id": "bog_antimag", "name": "Антимаг", "cost": 3,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "rare",
				"description": "Считает количество заклинаний в руке противника и наносит ему урон, равный этому количеству.",
				"copies": 1
			},
			{
				"id": "bog_nisheta", "name": "Нищета", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "common",
				"description": "Замораживает у противника 1 кристалл маны до конца следующего хода.",
				"copies": 2
			},
			{
				"id": "bog_lesok", "name": "Пофармить лесок", "cost": 7,
				"type": "spell", "spell_school": "Наезд", "rarity": "epic",
				"description": "Призывает 3 нейтральных крипов: Петух 4/2 (неистовство ветра), Шишка 4/4 (провокация), Кентавр 2/4 (замораживание при атаке).",
				"copies": 1
			},
			{
				"id": "bog_fenomen", "name": "Феноменально", "cost": 2,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Секрет: когда враг использует заклинание, возвращает его в руку со стоимостью +3.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "bog_dattebayo", "name": "Даттебаё", "cost": 4,
				"type": "spell", "spell_school": "Наезд", "rarity": "epic",
				"description": "Техника теневого клонирования: призывает 6 копий 1/1. Копии, которые не поместились, дают +1/+1 тем, кто поместился.",
				"copies": 1
			},
			{
				"id": "bog_borovichi", "name": "Боровичское гетто", "cost": 7,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "legendary",
				"description": "Заменяет поле на Боровичи. На всех вражеских существ накладывается безмолвие. Союзники получают +1/+1.",
				"copies": 1
			},
			{
				"id": "bog_vertolet", "name": "Боевой Вертолет", "cost": 6,
				"type": "minion", "attack": 5, "health": 2,
				"tribe": "Урод", "rarity": "epic",
				"description": "Неистовство ветра. Игнорирует провокацию. Предсмертный хрип: наносит всем противникам 2 ед. урона.",
				"keywords": ["неистовство_ветра", "предсмертный_хрип"],
				"copies": 1
			},
			{
				"id": "bog_garbes", "name": "Гарбес Савелий", "cost": 2,
				"type": "minion", "attack": 2, "health": 2,
				"tribe": "Урод", "rarity": "common",
				"description": "Отсасывает у героя противника 1 ед. психики и добавляет себе.",
				"copies": 2
			},
			{
				"id": "bog_pacany", "name": "ПАЦАНЫ В ТАНКЕ", "cost": 3,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Богдан включает свой хит: наносит врагам 1 ед. урона, союзники получают +1 к психике.",
				"copies": 2
			},
			{
				"id": "bog_cumback", "name": "Cumback", "cost": 2,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Секрет: когда ваше существо убивают, призывает его копию 1/1.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "bog_edem", "name": "Едем едем едем едем!", "cost": 4,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Призывает 2 Т-34 3/2 с натиском.",
				"keywords": ["натиск"],
				"copies": 1
			},
		]
	}

# ===== ТИМОХА ЯГНАКОВ — РАНДОМ =====
func _make_timoha() -> Dictionary:
	return {
		"id": "timoha",
		"name": "Тимоха Ягнаков",
		"color": Color("#8e44ad"),
		"description": "Непредсказуемый хаос-мейкер. Никто, включая его самого, не знает, что он сделает в следующий ход. Рандом — его лучший друг.",
		"hero_power": {
			"name": "Заикание",
			"cost": 2,
			"description": "Наносит 1 ед. урона случайному противнику. С шансом 50% повторяется."
		},
		"playstyle": "Рандом",
		"health": 30,
		"tagline": "«Б-б-будь что б-будет»",
		"class_deck": [
			{
				"id": "tim_bloknot", "name": "Блокнот с шаблонами", "cost": 2,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Добавляет в руку 2 случайные карты (класса противника). Они стоят на 1 меньше.",
				"copies": 1
			},
			{
				"id": "tim_pricel", "name": "Косоглазый прицел", "cost": 4,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Наносит 6 ед. урона случайному противнику.",
				"copies": 1
			},
			{
				"id": "tim_anime", "name": "Главный герой аниме", "cost": 10,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "legendary",
				"description": "Тимоха включает опенинг. Разыгрывает 10 абсолютно случайных заклинаний из всей игры.",
				"copies": 1
			},
			{
				"id": "tim_spizdil", "name": "Спиздил в Магните", "cost": 3,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Тимоха ворует у врага 2 маны на этом ходу.",
				"copies": 1
			},
			{
				"id": "tim_shablonchiki", "name": "Шаблончики", "cost": 2,
				"type": "spell", "spell_school": "Тильт", "rarity": "common",
				"description": "Равновероятно применяет случайное заклинание, разыгранное на прошлом ходу.",
				"copies": 2
			},
			{
				"id": "tim_bonya", "name": "Кошка Боня", "cost": 2,
				"type": "minion", "attack": 1, "health": 3,
				"tribe": "Зверь", "rarity": "common",
				"description": "Ваш герой получает 1 ед. психики каждый ход. Предсмертный хрип: наносит 2 ед. урона убившему это существо.",
				"keywords": ["предсмертный_хрип"],
				"copies": 1
			},
			{
				"id": "tim_ochkarik", "name": "Очкарик-ботаник", "cost": 2,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Тимоха поправляет очки. Заклинания на этом ходу наносят +2 ед. урона.",
				"copies": 2
			},
			{
				"id": "tim_baran", "name": "Тёмный кудрявый баран", "cost": 8,
				"type": "hero_card", "rarity": "legendary",
				"description": "Тимоха превращается в сатанинского барана. +6 к ярости (на этот ход), +10 психики, но каждый ход теряете 2 ед.",
				"new_hero_power": {
					"name": "Бодаться",
					"cost": 1,
					"description": "Наносит 3 ед. урона."
				},
				"copies": 1
			},
			{
				"id": "tim_ozaboch", "name": "Озабоченный взгляд", "cost": 4,
				"type": "spell", "spell_school": "Тильт", "rarity": "epic",
				"description": "С вероятностью 50% вражеское существо переходит на вашу сторону, иначе получает +2 к ярости.",
				"copies": 1
			},
			{
				"id": "tim_babka", "name": "Ебанутая бабка", "cost": 7,
				"type": "minion", "attack": 4, "health": 5,
				"tribe": "Урод", "rarity": "epic",
				"description": "В начале вашего хода применяет случайное заклинание.",
				"copies": 2
			},
			{
				"id": "tim_dilemma", "name": "Дилемма инноватора", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "common",
				"description": "Добавляет врагу на стол «Книга» 0/2 (2 маны), которая наносит 1 ед. урона владельцу.",
				"copies": 2
			},
			{
				"id": "tim_perekur", "name": "Перекур", "cost": 2,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Вы берёте 2 карты. Они стоят на 1 меньше, но сгорают в конце вашего хода.",
				"copies": 1
			},
			{
				"id": "tim_dakimakura", "name": "Дакимакура", "cost": 2,
				"type": "minion", "attack": 2, "health": 3,
				"tribe": "Урод", "rarity": "common",
				"description": "В конце вашего хода случайное ваше существо получает +1/+1.",
				"copies": 2
			},
			{
				"id": "tim_zerkalo", "name": "Зеркальное измерение", "cost": 3,
				"type": "spell", "spell_school": "Dark Triad", "rarity": "rare",
				"description": "Секрет: после того как противник призывает существо, призывает его копию на вашу сторону.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "tim_oblako", "name": "Облако дыма", "cost": 3,
				"type": "spell", "spell_school": "Тильт", "rarity": "rare",
				"description": "Секрет: после того как существо атакует вашего героя, наносит 6 ед. урона случайно распределённого между противниками.",
				"keywords": ["секрет"],
				"copies": 1
			},
		]
	}

# ===== ОЛЕГ ЧЕКМАРЁВ — МИД-РЭНЖ =====
func _make_oleg() -> Dictionary:
	return {
		"id": "oleg",
		"name": "Олег Чекмарёв",
		"color": Color("#e67e22"),
		"description": "Самурай из пригорода. Мастер оружия, аниме и алкоголя. Сбалансированный боец, который в лейте может стать неуязвимым — если сёстры погибнут.",
		"hero_power": {
			"name": "Волосы",
			"cost": 2,
			"description": "Олег отращивает причёску и получает +2 ед. брони."
		},
		"playstyle": "Мид-рэнж",
		"health": 30,
		"tagline": "«Путь самурая — это путь пива»",
		"class_deck": [
			{
				"id": "ole_sborka", "name": "Сборка автомата", "cost": 4,
				"type": "spell", "spell_school": "Наезд", "rarity": "epic",
				"description": "Олег собирает АК-74 за 15 секунд. Наносит 3 выстрела по 1-3 ед. урона в случайные цели. Замешивает АК-74 (оружие 2/3, 4 маны, неуязвимость во время атаки) в колоду.",
				"copies": 1
			},
			{
				"id": "ole_butylka", "name": "Бутылка дешёвого алкоголя", "cost": 2,
				"type": "spell", "spell_school": "Тильт", "rarity": "common",
				"description": "Олег нажирается прямо во время батла. Получает 3 урона и +3 к ярости у вашего оружия.",
				"copies": 1
			},
			{
				"id": "ole_katana", "name": "Катана тян", "cost": 4,
				"type": "weapon", "attack": 4, "durability": 2,
				"rarity": "epic",
				"description": "Если вы убиваете цель — +1 к прочности.",
				"copies": 1
			},
			{
				"id": "ole_jpstyle", "name": "Японский стиль :3", "cost": 5,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Наносит урон, равный вашей ярости, всем противникам. Но вы получаете +1 ед. урона больше в этом ходу.",
				"copies": 1
			},
			{
				"id": "ole_sestra_s", "name": "Старшая сестра", "cost": 5,
				"type": "minion", "attack": 0, "health": 6,
				"tribe": "Урод", "rarity": "rare",
				"description": "Провокация. Не может получить больше 2 ед. урона за раз.",
				"keywords": ["провокация"],
				"copies": 1
			},
			{
				"id": "ole_sdacha", "name": "Сдача на права", "cost": 3,
				"type": "spell", "spell_school": "Наезд", "rarity": "common",
				"description": "Вы едете на машине в случайного противника. Наносите урон от вашей ярости, но получаете его урон от ярости в ответ.",
				"copies": 2
			},
			{
				"id": "ole_hardcore", "name": "Хардкор", "cost": 3,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "«Чото пиздец сложно» — уничтожает существо с ярости 5 и выше.",
				"copies": 1
			},
			{
				"id": "ole_brat_lev", "name": "Брат лев", "cost": 1,
				"type": "minion", "attack": 1, "health": 1,
				"tribe": "Урод", "rarity": "common",
				"description": "Божественный щит. Предсмертный хрип: ваш герой получает +3 к ярости на ход.",
				"keywords": ["божественный_щит", "предсмертный_хрип"],
				"copies": 1
			},
			{
				"id": "ole_pryshi", "name": "Прыщи", "cost": 4,
				"type": "spell", "spell_school": "Гниль", "rarity": "rare",
				"description": "Враги ослеплены — следующий ход враги не могут выбрать цель (она выбирается случайно).",
				"copies": 1
			},
			{
				"id": "ole_klizma", "name": "Пивная клизма", "cost": 3,
				"type": "spell", "spell_school": "Light Triad", "rarity": "common",
				"description": "Вливает литр пива через жопу и восстанавливает 6 ед. психики.",
				"copies": 1
			},
			{
				"id": "ole_slezy", "name": "Слёзы алкоголика", "cost": 2,
				"type": "spell", "spell_school": "Тильт", "rarity": "common",
				"description": "Олег плачет пьяными слезами: «Меня Даша бросила... а нет, не меня, но всё равно обидно!» Замораживает выбранное существо.",
				"keywords": ["замораживание"],
				"copies": 1
			},
			{
				"id": "ole_samurai", "name": "Путь самурая", "cost": 8,
				"type": "spell", "spell_school": "Light Triad", "rarity": "legendary",
				"description": "Если умерли все 3 ваших сестры — ваше оружие становится постоянным (не теряет прочность) и вы неуязвимы во время атаки.",
				"copies": 1
			},
			{
				"id": "ole_sestry", "name": "Сёстры", "cost": 4,
				"type": "spell", "spell_school": "Light Triad", "rarity": "rare",
				"description": "Призывает Младшую сестру 2/2 и Среднюю сестру 3/3. Если одна умирает — вторая получает +2 к ярости.",
				"copies": 1
			},
			{
				"id": "ole_mest", "name": "Месть самурая", "cost": 2,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Секрет: когда ваше существо убивают, наносит урон, равный его ярости, убившему.",
				"keywords": ["секрет"],
				"copies": 1
			},
			{
				"id": "ole_nastoika", "name": "Дедушкина настойка", "cost": 4,
				"type": "spell", "spell_school": "Гниль", "rarity": "epic",
				"description": "Вы обливаете своё оружие жесточайшей настойкой. Следующий удар гарантированно убивает существо. По герою наносит обычный урон.",
				"copies": 1
			},
			{
				"id": "ole_figurka", "name": "Аниме-фигурка", "cost": 2,
				"type": "minion", "attack": 1, "health": 2,
				"tribe": "Урод", "rarity": "common",
				"description": "Вы берёте оружие из колоды.",
				"keywords": ["боевой_клич"],
				"copies": 2
			},
			{
				"id": "ole_vpiska", "name": "Вписка", "cost": 3,
				"type": "minion", "attack": 0, "health": 3,
				"tribe": "Урод", "rarity": "rare",
				"description": "В конце вашего хода призывает 2 собутыльников 1/1.",
				"copies": 1
			},
			{
				"id": "ole_uklon", "name": "Уклонение", "cost": 2,
				"type": "spell", "spell_school": "Наезд", "rarity": "rare",
				"description": "Секрет: когда вашего героя атакуют — вы уклоняетесь.",
				"keywords": ["секрет"],
				"copies": 1
			},
		]
	}

# ---------------------------------------------------------------------------
# ПУБЛИЧНЫЕ МЕТОДЫ
# ---------------------------------------------------------------------------

## Возвращает "развёрнутую" колоду с учётом copies
func _expand_deck(cards: Array) -> Array:
	var result: Array = []
	for card in cards:
		var copies: int = card.get("copies", 1)
		for i in range(copies):
			var c: Dictionary = card.duplicate(true)
			c.erase("copies")
			result.append(c)
	return result

## Полная колода героя (нейтральные + классовые), развёрнутая
func get_full_deck(hero: Dictionary) -> Array:
	var neutral_expanded := _expand_deck(neutral_cards)
	var class_expanded := _expand_deck(hero.get("class_deck", []))
	var full_deck: Array = neutral_expanded + class_expanded
	full_deck.sort_custom(func(a, b): return a.get("cost", 0) < b.get("cost", 0))
	return full_deck

## Возвращает только уникальные карты (без дублей) для отображения в списке
## с полем "count" — сколько копий
func get_deck_display_list(hero: Dictionary) -> Array:
	var full := get_full_deck(hero)
	var seen: Dictionary = {}
	var result: Array = []
	for card in full:
		var cid: String = card.get("id", "")
		if seen.has(cid):
			seen[cid]["count"] += 1
		else:
			var entry: Dictionary = card.duplicate(true)
			entry["count"] = 1
			seen[cid] = entry
			result.append(entry)
	result.sort_custom(func(a, b): return a.get("cost", 0) < b.get("cost", 0))
	return result

## StyleBox для кнопок
func create_button_stylebox(bg_color: Color, border_color: Color, border_width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.border_width_left = border_width
	style.border_width_right = border_width
	style.border_width_top = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
