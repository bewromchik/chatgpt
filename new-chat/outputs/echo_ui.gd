extends CanvasLayer

signal action(id: String)
var canvas: Control
var buttons: Array = []
var data: Dictionary = {}
var mode = ""
var choices: Array = []
var serif = SystemFont.new()
const INK = Color("#d6dfdb")
const GOLD = Color("#d8b27b")
const MINT = Color("#88bfb3")
const DARK = Color(0.075,0.12,0.16,0.94)

func _ready() -> void:
	serif.font_names = PackedStringArray(["Georgia", "Times New Roman"])
	canvas = Control.new()
	add_child(canvas)
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(paint)

func rect(p: Vector2, s: Vector2, c: Color) -> void:
	canvas.draw_rect(Rect2(p,s), c)

func txt(p: Vector2, text: String, size: int, color: Color, formal := false) -> void:
	canvas.draw_string(serif if formal else ThemeDB.fallback_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func card(p: Vector2, s: Vector2) -> void:
	rect(p,s,DARK)
	rect(p,Vector2(3,s.y),GOLD)

func paint() -> void:
	if mode == "title":
		rect(Vector2.ZERO,Vector2(600,720),Color(0.055,0.09,0.12,0.94))
		rect(Vector2(50,76),Vector2(70,3),GOLD)
		txt(Vector2(50,125),"ХРОНИКИ  /  04",14,MINT)
		txt(Vector2(48,205),"Предел",64,INK,true)
		txt(Vector2(48,269),"Эхо",64,GOLD,true)
		txt(Vector2(50,322),"Экспедиция сквозь четыре мира",19,INK)
		txt(Vector2(50,354),"Выбери путь и пройди испытания.",15,MINT)
		return
	if data.is_empty():
		return
	card(Vector2(22,20),Vector2(308,113))
	txt(Vector2(38,45),str(data.get("zone","")),19,INK,true)
	txt(Vector2(38,69),str(data.get("objective","")),13,MINT)
	bar(Vector2(38,82),274,float(data.get("hp",0))/float(data.get("max_hp",100)),Color("#b97970"))
	bar(Vector2(38,97),274,float(data.get("stamina",0))/100,Color("#73a99b"))
	txt(Vector2(38,123),"Ур. %s    ·    XP %s    ·    ◇ %s" % [data.get("level",1),data.get("xp",0),data.get("coins",0)],13,INK)
	card(Vector2(22,140),Vector2(308,38))
	txt(Vector2(38,157),"Резонанс",12,MINT)
	bar(Vector2(38,164),274,float(data.get("charge",0))/100,GOLD)
	card(Vector2(1038,20),Vector2(220,178))
	var center = Vector2(1148,105)
	canvas.draw_circle(center,66,Color("#24343d"))
	canvas.draw_arc(center,65,0,TAU,64,MINT,1)
	var p: Vector2 = data.get("pos",Vector2.ZERO)
	canvas.draw_circle(center + p * 2.6,4,GOLD)
	for e in data.get("dots",[]):
		canvas.draw_circle(center + Vector2(e)*2.6,3,Color("#cb8074"))
	txt(Vector2(1053,188),"Карта экспедиции",12,MINT)
	card(Vector2(22,638),Vector2(1236,62))
	txt(Vector2(38,663),"ЛКМ  Удар     ПКМ  Блок     Shift  Рывок     Space  Прыжок",15,INK)
	txt(Vector2(38,687),"Q  Умение     E  Лечение     R  Ульта     F1  Помощь     Esc  Пауза",14,MINT)
	if data.get("boss",false):
		card(Vector2(420,20),Vector2(438,48))
		txt(Vector2(435,40),"Страж предела",14,INK)
		bar(Vector2(435,47),405,float(data.get("boss_hp",0)),Color("#ad786e"))
	if str(data.get("toast","")) != "":
		txt(Vector2(480,104),str(data.toast),17,GOLD)
	if mode != "":
		rect(Vector2.ZERO,Vector2(1280,720),Color(0.035,0.065,0.09,0.78))
		card(Vector2(325,110),Vector2(630,500))
		txt(Vector2(355,161),str(data.get("modal_title","")),32,GOLD,true)
		txt(Vector2(355,196),str(data.get("modal_desc","")),16,INK)
		if mode == "help":
			txt(Vector2(355,280),"ПКМ · парирование     Shift · рывок",16,MINT)
			txt(Vector2(355,305),"Q · умение     R · ульта     Space · прыжок",16,MINT)
			txt(Vector2(355,337),"Страж защищается, Искатель делает выпад,",16,INK)
			txt(Vector2(355,364),"Хранитель наносит удар по площади.",16,INK)
			txt(Vector2(355,409),"Между волнами выбери усиление клавишами 1–3.",15,MINT)

func bar(p: Vector2, w: float, f: float, c: Color) -> void:
	rect(p,Vector2(w,7),Color("#283940"))
	rect(p,Vector2(w*clampf(f,0,1),7),c)

func clear_buttons() -> void:
	for b in buttons:
		b.queue_free()
	buttons.clear()

func button(label: String, p: Vector2, s: Vector2, id: String) -> void:
	var b = Button.new()
	canvas.add_child(b)
	b.position = p
	b.size = s
	b.text = label
	b.add_theme_font_size_override("font_size",17)
	var style = StyleBoxFlat.new()
	style.bg_color = Color("#30434a")
	style.border_color = Color("#758e86")
	style.set_border_width_all(1)
	style.set_corner_radius_all(7)
	b.add_theme_stylebox_override("normal",style)
	var hover = style.duplicate()
	hover.bg_color = Color("#455954")
	b.add_theme_stylebox_override("hover",hover)
	b.pressed.connect(func(): action.emit(id))
	buttons.append(b)

func title() -> void:
	clear_buttons()
	mode = "title"
	for i in range(3):
		button(["Страж · защита","Искатель · скорость","Хранитель · магия"][i],Vector2(50,390+i*62),Vector2(430,48),"class"+str(i))
	if FileAccess.file_exists("user://echo_expedition.json"):
		button("Продолжить экспедицию",Vector2(50,590),Vector2(430,48),"load")
	canvas.queue_redraw()

func modal(kind: String, heading: String, desc: String, options: Array) -> void:
	clear_buttons()
	mode = kind
	data["modal_title"] = heading
	data["modal_desc"] = desc
	for i in range(options.size()):
		button(options[i][0],Vector2(355,230+i*65),Vector2(570,49),options[i][1])
	canvas.queue_redraw()

func close() -> void:
	clear_buttons()
	mode = ""
	canvas.queue_redraw()

func update_view(d: Dictionary) -> void:
	for k in d:
		data[k] = d[k]
	canvas.queue_redraw()
