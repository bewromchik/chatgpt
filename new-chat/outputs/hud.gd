extends CanvasLayer

signal command(action: String, value: Variant)
const MapScript = preload("res://minimap.gd")
var root: Control
var game_ui: Control
var menu_ui: Control
var menu_content: Control
var modal_ui: Control
var modal_card: Panel
var marker_layer: Control
var marker_pool: Array = []
var map_view
var title_label: Label
var quest_label: Label
var quest_text: Label
var level_label: Label
var hp_label: Label
var hp_bar: ColorRect
var stamina_bar: ColorRect
var energy_bar: ColorRect
var xp_bar: ColorRect
var stats_label: Label
var compass: Label
var boss_panel: Panel
var boss_label: Label
var boss_bar: ColorRect
var hint: Label
var toast_label: Label
var dialogue_panel: Panel
var dialogue_name: Label
var dialogue_text: Label
var class_buttons: Array = []
var continue_button: Button
var skill_buttons: Array = []
var selected = "mage"
var serif = SystemFont.new()
const INK = Color("#f7efdc")
const GOLD = Color("#ffda91")
const MINT = Color("#8be7d0")
const MUTED = Color("#b9ccc6")
const BG = Color(0.085, 0.17, 0.20, 0.91)
const LINE = Color(0.78, 0.87, 0.83, 0.24)

func style(bg: Color, radius := 14, border := LINE) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0.02, 0.08, 0.1, 0.28)
	s.shadow_size = 8
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	return s

func panel(parent: Control, pos: Vector2, sz: Vector2, bg := BG) -> Panel:
	var p = Panel.new()
	parent.add_child(p)
	p.position = pos
	p.size = sz
	p.add_theme_stylebox_override("panel", style(bg))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

func label(parent: Control, txt: String, pos: Vector2, sz: Vector2, font_size: int, color := INK, formal := false) -> Label:
	var l = Label.new()
	parent.add_child(l)
	l.text = txt
	l.position = pos
	l.size = sz
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	if formal:
		l.add_theme_font_override("font", serif)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func button(parent: Control, txt: String, pos: Vector2, sz: Vector2, action: String, value: Variant = null, primary := false) -> Button:
	var b = Button.new()
	parent.add_child(b)
	b.position = pos
	b.size = sz
	b.text = txt
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color("#302922") if primary else INK)
	b.add_theme_color_override("font_hover_color", Color("#302922") if primary else GOLD)
	b.add_theme_stylebox_override("normal", style(Color("#f4bd75") if primary else Color("#263e44"), 10, GOLD if primary else LINE))
	b.add_theme_stylebox_override("hover", style(Color("#ffda99") if primary else Color("#37565b"), 10, GOLD))
	b.add_theme_stylebox_override("pressed", style(Color("#c98e50") if primary else Color("#1c3439"), 10, GOLD))
	b.pressed.connect(func(): command.emit(action, value))
	return b

func bar(parent: Control, pos: Vector2, width: float, color: Color) -> ColorRect:
	var back = ColorRect.new()
	parent.add_child(back)
	back.position = pos
	back.size = Vector2(width, 8)
	back.color = Color(1, 1, 1, 0.13)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill = ColorRect.new()
	back.add_child(fill)
	fill.color = color
	fill.size = back.size
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return fill

func full(parent: Control) -> Control:
	var c = Control.new()
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _ready() -> void:
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman", "serif"])
	root = Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game_ui = full(root)
	var q = panel(game_ui, Vector2(18, 18), Vector2(290, 108))
	label(q, "ПУТЬ ГЕРОЯ", Vector2(15, 8), Vector2(240, 20), 11, GOLD)
	quest_label = label(q, "", Vector2(15, 29), Vector2(260, 28), 21, INK)
	quest_text = label(q, "", Vector2(15, 58), Vector2(260, 43), 13, MUTED)
	quest_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	compass = label(game_ui, "", Vector2(525, 18), Vector2(230, 34), 12, GOLD)
	compass.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mp = panel(game_ui, Vector2(1100, 18), Vector2(162, 187))
	label(mp, "ДОЛИНА", Vector2(9, 3), Vector2(144, 22), 11, GOLD).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_view = MapScript.new()
	mp.add_child(map_view)
	map_view.position = Vector2(11, 28)
	map_view.size = Vector2(140, 140)
	var v = panel(game_ui, Vector2(18, 542), Vector2(252, 160))
	title_label = label(v, "Астра", Vector2(14, 8), Vector2(155, 28), 23, INK, true)
	level_label = label(v, "", Vector2(165, 8), Vector2(77, 28), 12, GOLD)
	label(v, "Здоровье", Vector2(14, 37), Vector2(110, 17), 11, MUTED)
	hp_label = label(v, "", Vector2(132, 37), Vector2(105, 17), 11, INK)
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_bar = bar(v, Vector2(14, 56), 222, Color("#ffad80"))
	label(v, "Выносливость", Vector2(14, 69), Vector2(190, 16), 11, MUTED)
	stamina_bar = bar(v, Vector2(14, 87), 222, Color("#9cdeb0"))
	label(v, "Свет", Vector2(14, 100), Vector2(190, 16), 11, MUTED)
	energy_bar = bar(v, Vector2(14, 118), 222, MINT)
	xp_bar = bar(v, Vector2(14, 133), 222, GOLD)
	stats_label = label(v, "", Vector2(14, 139), Vector2(225, 19), 11, GOLD)
	var keys = [["✧", "Атака", "attack"], ["Q", "Класс", "cast"], ["F", "Парир.", "parry"], ["⇧", "Рывок", "dash"], ["R", "Вспышка", "ult"], ["1", "Лечение", "heal"], ["␣", "Прыжок", "jump"], ["E", "Действие", "use"]]
	for i in range(keys.size()):
		var b = button(game_ui, keys[i][0] + "\n" + keys[i][1], Vector2(754 + i * 64, 641), Vector2(60, 61), keys[i][2])
		b.add_theme_font_size_override("font_size", 12)
		skill_buttons.append(b)
	button(game_ui, "I  Сумка", Vector2(1005, 216), Vector2(122, 34), "bag")
	button(game_ui, "K  Навыки", Vector2(1133, 216), Vector2(129, 34), "skills")
	button(game_ui, "Esc  Пауза", Vector2(1133, 256), Vector2(129, 34), "pause")
	boss_panel = panel(game_ui, Vector2(470, 55), Vector2(340, 52))
	boss_label = label(boss_panel, "", Vector2(10, 4), Vector2(320, 24), 14, GOLD)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar = bar(boss_panel, Vector2(14, 33), 312, Color("#e77e83"))
	boss_panel.visible = false
	hint = label(game_ui, "", Vector2(420, 522), Vector2(440, 34), 16, GOLD)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label = label(game_ui, "", Vector2(360, 119), Vector2(560, 36), 17, GOLD)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dialogue_panel = panel(game_ui, Vector2(390, 447), Vector2(500, 70))
	dialogue_name = label(dialogue_panel, "", Vector2(14, 4), Vector2(470, 20), 11, GOLD)
	dialogue_text = label(dialogue_panel, "", Vector2(14, 24), Vector2(470, 41), 14, INK)
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_panel.visible = false
	marker_layer = full(game_ui)
	game_ui.visible = false
	build_menu()
	build_modal()

func build_menu() -> void:
	menu_ui = full(root)
	var shade = ColorRect.new()
	menu_ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader = Shader.new()
	shader.code = "shader_type canvas_item; void fragment(){float a=1.0-smoothstep(0.18,0.83,UV.x);COLOR=vec4(0.055,0.12,0.15,a*0.94);}"
	var sm = ShaderMaterial.new()
	sm.shader = shader
	shade.material = sm
	menu_content = Control.new()
	menu_ui.add_child(menu_content)
	menu_content.position = Vector2(68, 91)
	menu_content.size = Vector2(530, 540)
	menu_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label(menu_content, "◈   ХРОНИКИ СВЕТЛОЙ ДОЛИНЫ", Vector2(0, 0), Vector2(500, 24), 12, GOLD)
	label(menu_content, "Осколки", Vector2(0, 35), Vector2(530, 85), 76, INK, true)
	label(menu_content, "рассвета", Vector2(0, 111), Vector2(530, 85), 76, GOLD, true)
	label(menu_content, "Предел", Vector2(2, 198), Vector2(400, 30), 24, GOLD, true)
	var p = label(menu_content, "Три печати откроют затерянное святилище. Выбери путь, раскрой тайну рун и останови бурю.", Vector2(0, 238), Vector2(460, 54), 16, MUTED)
	p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(menu_content, "ПУТЬ ГЕРОЯ", Vector2(0, 308), Vector2(460, 22), 11, GOLD)
	var names = ["✦  Маг\nДальний свет", "»  Ловкач\nСкорость и рывок", "◈  Хранитель\nЗащита и волна"]
	var ids = ["mage", "rogue", "guard"]
	for i in range(3):
		var b = button(menu_content, names[i], Vector2(i * 156, 335), Vector2(150, 65), "class", ids[i])
		class_buttons.append(b)
	highlight_class("mage")
	button(menu_content, "Новое приключение  →", Vector2(0, 418), Vector2(218, 48), "new", null, true)
	continue_button = button(menu_content, "Продолжить", Vector2(224, 418), Vector2(133, 48), "continue")
	button(menu_content, "Управление", Vector2(363, 418), Vector2(125, 48), "help")
	label(menu_content, "GODOT 4  ·  3D ЭКШЕН-RPG  ·  АВТОСОХРАНЕНИЕ", Vector2(0, 482), Vector2(510, 22), 10, MUTED)

func highlight_class(id: String) -> void:
	selected = id
	var ids = ["mage", "rogue", "guard"]
	for i in range(class_buttons.size()):
		class_buttons[i].add_theme_stylebox_override("normal", style(Color("#485142") if ids[i] == id else Color("#263e44"), 10, GOLD if ids[i] == id else LINE))

func build_modal() -> void:
	modal_ui = full(root)
	modal_ui.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade = ColorRect.new()
	modal_ui.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.10, 0.13, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_card = panel(modal_ui, Vector2(370, 95), Vector2(540, 530))
	modal_card.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_ui.visible = false

func show_menu(has_save: bool) -> void:
	menu_ui.visible = true
	game_ui.visible = false
	continue_button.visible = has_save

func show_game() -> void:
	menu_ui.visible = false
	game_ui.visible = true
	modal_ui.visible = false

func hide_modal() -> void:
	modal_ui.visible = false

func show_modal(kind: String, data: Dictionary) -> void:
	for child in modal_card.get_children():
		child.queue_free()
	modal_ui.visible = true
	marker_layer.visible = false
	label(modal_card, "ХРОНИКИ ДОЛИНЫ", Vector2(23, 16), Vector2(490, 22), 11, GOLD)
	match kind:
		"confirm":
			label(modal_card, "Новое приключение", Vector2(23, 40), Vector2(490, 48), 34, GOLD, true)
			label(modal_card, "Текущее сохранение будет заменено.", Vector2(23, 105), Vector2(490, 36), 16, MUTED)
			button(modal_card, "Начать заново", Vector2(23, 164), Vector2(490, 45), "confirm_new", null, true)
		"pause":
			label(modal_card, "Пауза", Vector2(23, 41), Vector2(480, 48), 36, GOLD, true)
			button(modal_card, "Продолжить", Vector2(23, 108), Vector2(494, 45), "close", null, true)
			button(modal_card, "Управление", Vector2(23, 164), Vector2(494, 45), "help")
			button(modal_card, "Звук включён" if not data.muted else "Звук выключен", Vector2(23, 220), Vector2(494, 45), "mute")
			button(modal_card, "В главное меню", Vector2(23, 276), Vector2(494, 45), "menu")
		"help":
			label(modal_card, "Управление", Vector2(23, 40), Vector2(490, 48), 34, GOLD, true)
			var lines = ["WASD  ·  Движение", "Мышь  ·  Камера", "ЛКМ / J  ·  Атака", "Q  ·  Класс", "F  ·  Парирование", "Shift  ·  Рывок", "Пробел  ·  Прыжок", "Ctrl  ·  Бег", "R  ·  Вспышка", "T  ·  Удар по площади", "1  ·  Лечение", "E  ·  Действие", "I / K  ·  Сумка / навыки"]
			for i in range(lines.size()):
				label(modal_card, lines[i], Vector2(23 + (i % 2) * 247, 102 + floori(i / 2.0) * 31), Vector2(245, 29), 14, INK)
			var help = label(modal_card, "Парируй перед ударом. Рывок даёт краткую неуязвимость. Попадания заряжают вспышку.", Vector2(23, 304), Vector2(490, 65), 15, MUTED)
			help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		"bag":
			label(modal_card, "Сумка реликвий", Vector2(23, 40), Vector2(490, 48), 34, GOLD, true)
			if data.items.is_empty():
				label(modal_card, "Реликвии выпадают с хранителей и звёздных осколков.", Vector2(23, 103), Vector2(490, 45), 15, MUTED)
			for i in range(data.items.size()):
				var r = data.items[i]
				label(modal_card, r.name, Vector2(23, 101 + i * 57), Vector2(320, 23), 16, INK)
				label(modal_card, r.desc, Vector2(23, 124 + i * 57), Vector2(320, 20), 12, MUTED)
				button(modal_card, "Снять" if r.equipped else "Надеть", Vector2(373, 104 + i * 57), Vector2(140, 38), "equip", r.id)
		"skills":
			label(modal_card, "Дерево навыков", Vector2(23, 40), Vector2(490, 48), 34, GOLD, true)
			label(modal_card, "Свободные очки · " + str(data.points), Vector2(23, 89), Vector2(490, 28), 15, MUTED)
			var names = ["Сила света", "Средоточие", "Стойкость", "Проворство", "Удача", "Обновление"]
			var desc = ["+3 к атаке", "+3 к магии, −6% перезарядки", "+10 здоровья, +скорость", "+0,18 к скорости", "+6% шанса критического удара", "+8 к лечению зельем"]
			var ids = ["power", "focus", "vigor", "agility", "fortune", "renewal"]
			for i in range(6):
				label(modal_card, names[i] + " · " + str(data.ranks[ids[i]]) + "/3", Vector2(23, 121 + i * 55), Vector2(330, 25), 16, INK)
				label(modal_card, desc[i], Vector2(23, 144 + i * 55), Vector2(330, 20), 12, MUTED)
				if data.points > 0 and data.ranks[ids[i]] < 3:
					button(modal_card, "+ Ранг", Vector2(373, 124 + i * 55), Vector2(140, 36), "skill", ids[i], true)
		"shop":
			label(modal_card, "Лавка Лиры", Vector2(23, 40), Vector2(490, 48), 34, GOLD, true)
			label(modal_card, "Монет · " + str(data.coins) + "     Зелья · " + str(data.potions) + "/5", Vector2(23, 100), Vector2(490, 30), 16, MUTED)
			label(modal_card, "Зелье света · +55 здоровья", Vector2(23, 148), Vector2(320, 35), 16, INK)
			button(modal_card, "20 монет", Vector2(373, 147), Vector2(140, 40), "buy", null, true)
		"victory":
			label(modal_card, "Победа", Vector2(23, 42), Vector2(490, 52), 34, GOLD, true)
			label(modal_card, "Новые пределы ждут за порталом.", Vector2(23, 110), Vector2(490, 42), 16, MUTED)
			button(modal_card, "Продолжить", Vector2(23, 170), Vector2(490, 45), "explore", null, true)
	if kind != "victory":
		button(modal_card, "Закрыть", Vector2(23, 471), Vector2(490, 40), "close")

func update_status(d: Dictionary) -> void:
	title_label.text = d.hero
	level_label.text = "Ур. " + str(d.level)
	hp_label.text = str(ceili(d.hp)) + " / " + str(d.max_hp)
	hp_bar.size.x = 222 * d.hp / d.max_hp
	stamina_bar.size.x = 222 * d.stamina / 100
	energy_bar.size.x = 222 * d.energy / 100
	xp_bar.size.x = 222 * d.xp / (d.level * 65)
	stats_label.text = "◈ " + str(d.coins) + " монет   ·   ✚ " + str(d.potions) + " зелий"
	quest_label.text = d.quest
	quest_text.text = d.desc
	compass.text = d.compass
	hint.text = d.hint
	boss_panel.visible = d.boss_visible
	boss_label.text = "Страж Бездны · фаза " + str(d.phase)
	boss_bar.size.x = 312 * d.boss_hp / 340
	map_view.update_map(d.pos, d.heading, d.stage, d.claimed, d.event_pos)
	marker_layer.visible = not modal_ui.visible

func set_map_world(w) -> void:
	map_view.setup(w)

func message(txt: String) -> void:
	toast_label.text = txt

func dialogue(who: String, txt: String) -> void:
	dialogue_name.text = who
	dialogue_text.text = txt
	dialogue_panel.visible = true

func clear_dialogue() -> void:
	dialogue_panel.visible = false

func markers(entries: Array, cam: Camera3D) -> void:
	var used = 0
	for e in entries:
		var p: Vector3 = e.pos
		if cam.is_position_behind(p):
			continue
		var screen = cam.unproject_position(p)
		if not Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size).has_point(screen):
			continue
		var b: Panel
		if used >= marker_pool.size():
			b = panel(marker_layer, Vector2.ZERO, Vector2(130, 25))
			label(b, "", Vector2(7, 0), Vector2(250, 25), 12, GOLD)
			marker_pool.append(b)
		else:
			b = marker_pool[used]
		var l: Label = b.get_child(0)
		l.text = e.text
		l.add_theme_color_override("font_color", Color("#ffb5a2") if e.get("enemy", false) else GOLD)
		b.size = Vector2(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16, 25)
		b.position = screen - Vector2(b.size.x * 0.5, 28)
		b.visible = true
		used += 1
	for i in range(used, marker_pool.size()):
		marker_pool[i].visible = false
