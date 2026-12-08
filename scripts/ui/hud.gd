class_name Hud
extends CanvasLayer
## Bedienoberfläche: Ressourcenleiste, Baumenü, Infotafel, Götter, Meldungen.
## Wird komplett im Code gebaut, damit sie ohne Editor anpassbar bleibt.

signal mode_changed(mode: String)   ## "" = nichts gewählt, sonst Gebäudetyp oder "scout"

const BUILD_ORDER := ["hut", "farm", "fish", "wood", "quarry", "temple", "hall"]

var mode := ""
var selected := -1

var _res_labels: Dictionary = {}
var _pop_label: Label
var _info: PanelContainer
var _info_text: RichTextLabel
var _info_buttons: HBoxContainer
var _build_buttons: Dictionary = {}
var _gods_panel: PanelContainer
var _gods_box: VBoxContainer
var _toast_box: VBoxContainer
var _rag_button: Button


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	# Ressourcenleiste oben
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	root.add_child(top)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	top.add_child(row)
	for r in Economy.RES:
		var l := Label.new()
		row.add_child(l)
		_res_labels[r] = l
	_pop_label = Label.new()
	row.add_child(_pop_label)

	# Baumenü unten
	var bottom := PanelContainer.new()
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(bottom)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 64
	bottom.add_child(scroll)
	var bar := HBoxContainer.new()
	scroll.add_child(bar)
	for t in BUILD_ORDER:
		var b := _button(bar, Content.buildings[t].name, _pick.bind(t))
		b.toggle_mode = true
		_build_buttons[t] = b
	var sc := _button(bar, "Späher", _pick.bind("scout"))
	sc.toggle_mode = true
	_build_buttons["scout"] = sc
	_button(bar, "Götter", _toggle_gods)
	_rag_button = _button(bar, "Ragnarök", _ragnarok)

	# Infotafel rechts
	_info = PanelContainer.new()
	_info.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_info.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_info.custom_minimum_size = Vector2(320, 0)
	_info.visible = false
	root.add_child(_info)
	var iv := VBoxContainer.new()
	_info.add_child(iv)
	_info_text = RichTextLabel.new()
	_info_text.bbcode_enabled = true
	_info_text.fit_content = true
	_info_text.custom_minimum_size.x = 300
	iv.add_child(_info_text)
	_info_buttons = HBoxContainer.new()
	iv.add_child(_info_buttons)

	# Götter
	_gods_panel = PanelContainer.new()
	_gods_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_gods_panel.custom_minimum_size = Vector2(360, 0)
	_gods_panel.visible = false
	root.add_child(_gods_panel)
	_gods_box = VBoxContainer.new()
	_gods_panel.add_child(_gods_box)

	# Meldungen
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.position.y = 56
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_box)

	Game.state_changed.connect(refresh)
	Game.message.connect(toast)
	refresh()


func _make_theme() -> Theme:
	var th := Theme.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.07, 0.05, 0.86)
	sb.border_color = Color("6b4a2a")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(10)
	th.set_stylebox("panel", "PanelContainer", sb)
	var bn := sb.duplicate()
	bn.bg_color = Color("2b1f15")
	bn.set_content_margin_all(12)
	var bp := bn.duplicate()
	bp.bg_color = Color("6b4a2a")
	var bd := bn.duplicate()
	bd.bg_color = Color("1a1410")
	bd.border_color = Color("3a2a1a")
	th.set_stylebox("normal", "Button", bn)
	th.set_stylebox("hover", "Button", bp)
	th.set_stylebox("pressed", "Button", bp)
	th.set_stylebox("hover_pressed", "Button", bp)
	th.set_stylebox("disabled", "Button", bd)
	th.set_color("font_color", "Button", Color("e8dcc4"))
	th.set_color("font_disabled_color", "Button", Color("7a6e5c"))
	th.set_color("font_color", "Label", Color("e8dcc4"))
	th.set_color("default_color", "RichTextLabel", Color("e8dcc4"))
	th.default_font_size = 18
	return th


func _button(parent: Node, text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.pressed.connect(cb)
	parent.add_child(b)
	return b


func _pick(t: String) -> void:
	set_mode("" if mode == t else t)


func set_mode(m: String) -> void:
	mode = m
	for k in _build_buttons:
		_build_buttons[k].set_pressed_no_signal(k == mode)
	mode_changed.emit(mode)
	if mode != "":
		var text := ""
		if mode == "scout":
			text = "Späher: tippe auf ein Nebelfeld am Rand des Bekannten. Kosten: %s" % _cost_text(Economy.scout_cost(Game.st))
		else:
			var d: Dictionary = Content.buildings[mode]
			text = "%s: %s\nKosten: %s" % [d.name, d.desc, _cost_text(Economy.cost(Game.st, mode))]
		toast(text)


func show_tile(i: int) -> void:
	selected = i
	if i < 0:
		_info.visible = false
		return
	var st := Game.st
	var t := st.b[i]
	var lines: Array[String] = []
	if not st.seen[i]:
		lines.append("[b]Nebel[/b]\nNiemand weiß, was hier liegt. Schick einen Späher.")
	else:
		lines.append("[b]%s[/b]" % Economy.TERRAIN_NAME[st.terrain[i]])
		var p: String = st.poi.get(i, "")
		if p == "barrow":
			lines.append("Ein altes Hügelgrab. Opferstätten daneben gewinnen Glauben.")
		elif p == "grove":
			lines.append("Ein heiliger Hain. Opferstätten daneben erzeugen doppelten Glauben.")
		if Economy.is_road(st, i):
			lines.append("Ein festgetretener Weg: +10 % für Gebäude daneben.")
	for c in _info_buttons.get_children():
		c.queue_free()
	if t != "":
		var d := Economy.bdef(t)
		var lvl := Economy.level(st, i)
		lines[0] = "[b]%s[/b] – Stufe %d" % [d.name, lvl]
		lines.append(d.desc)
		var y := Economy.output(st, i, t)
		for r in y:
			if y[r] > 0.0:
				lines.append("%s: %.2f/s" % [Economy.RES_NAME[r], y[r]])
		if lvl < Economy.MAX_LEVEL:
			var uc := Economy.upgrade_cost(st, i)
			var ud := Economy.upgrade_delta(st, i)
			var gain := "+%.2f Ertrag" % ud.yield if ud.yield > 0.0 else "+%d Wohnraum" % ud.cap
			var ub := _button(_info_buttons, "Ausbauen (%s)" % _cost_text(uc), func(): Game.act("upgrade", i); show_tile(i))
			ub.disabled = not Economy.afford(st, uc)
			ub.tooltip_text = gain
			lines.append("Ausbau bringt %s." % gain)
		if t != "long":
			_button(_info_buttons, "Abreißen", func(): Game.act("demolish", i); show_tile(i))
	_info_text.text = "\n".join(lines)
	_info.visible = true


func _cost_text(c: Dictionary) -> String:
	var parts: Array[String] = []
	for r in c:
		parts.append("%d %s" % [ceili(c[r]), Economy.RES_NAME[r]])
	return ", ".join(parts) if parts.size() > 0 else "nichts"


func refresh() -> void:
	var st := Game.st
	if st == null or _pop_label == null:
		return
	var c := Economy.calc(st)
	for r in Economy.RES:
		var rate: float = c.rate[r]
		_res_labels[r].text = "%s %d (%s%.1f/s)" % [Economy.RES_NAME[r], floori(st.res[r]), "+" if rate >= 0.0 else "", rate]
	_pop_label.text = "Leute %d/%d   Arbeit %d%%   Weltalter %d   Einherjar %d" % [floori(st.pop), c.cap, roundi(c.eff * 100.0), st.cycle, st.einherjar]
	for t in BUILD_ORDER:
		_build_buttons[t].disabled = not Economy.afford(st, Economy.cost(st, t))
	_build_buttons.scout.disabled = st.scouts.size() >= Economy.MAX_SCOUTS or not Economy.afford(st, Economy.scout_cost(st))
	_rag_button.disabled = st.cf < Economy.RAGNAROK
	_rag_button.text = "Ragnarök (%d/%d)" % [floori(st.cf), Economy.RAGNAROK]
	if _gods_panel.visible:
		_fill_gods()


func _toggle_gods() -> void:
	_gods_panel.visible = not _gods_panel.visible
	if _gods_panel.visible:
		_fill_gods()


func _fill_gods() -> void:
	var st := Game.st
	if _gods_box.get_child_count() == 0:
		var title := Label.new()
		title.text = "Die Götter in deiner Halle"
		_gods_box.add_child(title)
		for g in GameState.GOD_IDS:
			var b := _button(_gods_box, "", func(): Game.act("offer", g))
			b.name = g
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for g in GameState.GOD_IDS:
		var d: Dictionary = Content.gods[g]
		var b: Button = _gods_box.get_node(g)
		var c := Economy.god_cost(st, g)
		b.text = "%s (Stufe %d) – %s\nOpfer: %d Glaube" % [d.name, st.gods[g], d.bonus, c]
		b.tooltip_text = d.personality
		b.disabled = st.res.glaube < c


func _ragnarok() -> void:
	var gain := Economy.einherjar_gain(Game.st)
	if Game.act("ragnarok"):
		toast("Ragnarök! %d Einherjar kehren zurück." % gain)


func toast(text: String) -> void:
	var p := PanelContainer.new()
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 420
	p.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_child(p)
	while _toast_box.get_child_count() > 3:
		_toast_box.get_child(0).free()
	var tw := p.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)
