class_name Hud
extends CanvasLayer
## Bedienoberfläche: Ressourcenleiste, Baumenü, Infotafel, Götter, Meldungen.
## Wird komplett im Code gebaut, damit sie ohne Editor anpassbar bleibt.

signal mode_changed(mode: String)   ## "" = nichts gewählt, sonst Gebäudetyp oder "scout"

const BUILD_ORDER := ["hut", "farm", "fish", "wood", "quarry", "temple", "hall", "barracks", "harbor", "tower"]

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
var _saga_button: Button
var _npc_label: Label
var _saga_panel: PanelContainer
var _saga_box: VBoxContainer
var _saga_key := ""
var _origin_panel: PanelContainer
var _female := false
var _war_button: Button
var _war_panel: PanelContainer
var _war_head: Label
var _war_raid: Label
var _war_def: Label
var _recruit: Array[Button] = []
var _targets: Dictionary = {}
var _root: Control
var _bottom: PanelContainer


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)
	_root = root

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
	_bottom = bottom
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 64
	bottom.add_child(scroll)
	var bar := HBoxContainer.new()
	scroll.add_child(bar)
	_saga_button = _button(bar, "Saga", _toggle_saga)
	_npc_label = Label.new()
	_npc_label.custom_minimum_size.x = 380
	_npc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar.add_child(_npc_label)
	for t in BUILD_ORDER:
		var b := _button(bar, Content.buildings[t].name, _pick.bind(t))
		b.toggle_mode = true
		_build_buttons[t] = b
	var sc := _button(bar, "Späher", _pick.bind("scout"))
	sc.toggle_mode = true
	_build_buttons["scout"] = sc
	_war_button = _button(bar, "Krieger", _toggle_war)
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

	# Saga
	_saga_panel = PanelContainer.new()
	_saga_panel.set_anchors_preset(Control.PRESET_CENTER)
	_saga_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_saga_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_saga_panel.custom_minimum_size = Vector2(560, 0)
	_saga_panel.visible = false
	root.add_child(_saga_panel)
	_saga_box = VBoxContainer.new()
	_saga_box.add_theme_constant_override("separation", 10)
	_saga_panel.add_child(_saga_box)

	# Krieg
	_war_panel = PanelContainer.new()
	_war_panel.position = Vector2(8, 56)
	_war_panel.visible = false
	root.add_child(_war_panel)
	_build_war()

	# Meldungen
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_box.position.y = 56
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toast_box)

	Game.state_changed.connect(refresh)
	Game.message.connect(toast)
	refresh()
	if Game.st.origin == "":
		_show_origins()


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
	var jarl := Saga.is_jarl(st)
	for t in BUILD_ORDER:
		_build_buttons[t].visible = jarl
		_build_buttons[t].disabled = not Economy.afford(st, Economy.cost(st, t))
	_npc_label.visible = not jarl
	_war_button.visible = jarl
	if War.warned(st):
		_war_button.text = "Angriff in %ds!" % ceili(float(st.attack.at) - st.clock)
	elif not st.raid.is_empty():
		_war_button.text = "Krieger (Raubzug %ds)" % ceili(float(st.raid.end) - st.clock)
	else:
		_war_button.text = "Krieger %d" % st.warriors
	if _war_panel.visible:
		_update_war()
	_saga_button.visible = st.origin != ""
	if not jarl:
		_npc_label.text = "%s lenkt den Aufbau. Du bist %s." % [Saga.data(st).get("npc_jarl", "Der alte Jarl"), Saga.rank_name(st)]
	var stat := Saga.status(st)
	match stat:
		"running": _saga_button.text = "Saga (%ds)" % ceili(Saga.remaining(st))
		"done": _saga_button.text = "Saga – entscheide!"
		"open": _saga_button.text = "Saga – neue Aufgabe"
		_: _saga_button.text = "Saga"
	var key := "%d%s" % [st.quest, stat]
	if key != _saga_key:
		if stat == "done" and _saga_key != "":
			_saga_panel.visible = true
		_saga_key = key
		if _saga_panel.visible:
			_fill_saga()
	elif _saga_panel.visible and stat == "running":
		_fill_saga()
	_build_buttons.scout.disabled = st.scouts.size() >= Economy.MAX_SCOUTS or not Economy.afford(st, Economy.scout_cost(st))
	_rag_button.disabled = st.cf < Economy.RAGNAROK
	_rag_button.text = "Ragnarök (%d/%d)" % [floori(st.cf), Economy.RAGNAROK]
	if _gods_panel.visible:
		_fill_gods()


func _toggle_gods() -> void:
	_war_panel.visible = false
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
		var fav := ""
		if st.favor.has(g):
			var f: float = st.favor[g]
			fav = "   Gunst %d%s" % [roundi(f), " (Zorn!)" if f < 0.0 else ""]
		b.text = "%s (Stufe %d) – %s\nOpfer: %d Glaube%s" % [d.name, st.gods[g], d.bonus, c, fav]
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


# ---------- Saga ----------

func _toggle_saga() -> void:
	_war_panel.visible = false
	_saga_panel.visible = not _saga_panel.visible
	if _saga_panel.visible:
		_fill_saga()


func _clear(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()


func _text(box: Node, text: String, size := 18, color := Color("e8dcc4")) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 520
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	box.add_child(l)
	return l


func _fill_saga() -> void:
	var st := Game.st
	_clear(_saga_box)
	var q := Saga.quest(st)
	var stat := Saga.status(st)
	var god: Dictionary = Content.gods.get(Saga.data(st).get("god", ""), {})
	_text(_saga_box, "%s  ·  Schutzgott: %s" % [Saga.rank_name(st), god.get("name", "keiner")], 15, Color("b8a27a"))
	if q.is_empty():
		_text(_saga_box, "Deine Saga bis zum Jarl ist erzählt.", 24)
		_text(_saga_box, "Wie es weitergeht, entscheiden die Götter. Und wir, sobald die nächsten Kapitel geschrieben sind.")
		_button(_saga_box, "Schließen", _toggle_saga)
		return
	_text(_saga_box, q.title, 24, Color("f0c860"))
	match stat:
		"open", "blocked":
			_text(_saga_box, q.text)
			var cost: Dictionary = q.get("cost", {})
			_text(_saga_box, "Dauer: %d s   Bedarf: %s" % [int(q.time), _cost_text(cost)], 16, Color("b8a27a"))
			var b := _button(_saga_box, "Aufbrechen", func(): Game.act("quest_start"); _fill_saga())
			b.disabled = stat == "blocked"
			if stat == "blocked":
				_text(_saga_box, Saga.missing(st), 16, Color("d0805a"))
		"running":
			_text(_saga_box, q.text)
			_text(_saga_box, "Unterwegs … noch %d s" % ceili(Saga.remaining(st)), 18, Color("b8a27a"))
		"done":
			_text(_saga_box, q.result)
			for k in (q.choices as Array).size():
				var c: Dictionary = q.choices[k]
				var label: String = c.text
				var ok := Saga.choice_ok(st, c)
				if not ok:
					label += "  (zu wenig Gunst)"
				var b := _button(_saga_box, label, _choose.bind(k))
				b.disabled = not ok
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_button(_saga_box, "Später", _toggle_saga)


func _choose(k: int) -> void:
	var was_jarl := Saga.is_jarl(Game.st)
	if not Game.act("quest_choose", k):
		return
	_clear(_saga_box)
	_text(_saga_box, Game.last_outcome)
	if Saga.is_jarl(Game.st) and not was_jarl:
		_text(_saga_box, "Du bist jetzt %s. Das Dorf gehört dir. Ab jetzt baust du." % Saga.rank_name(Game.st), 22, Color("f0c860"))
	_button(_saga_box, "Weiter", _fill_saga)


# ---------- Herkunft ----------

func _show_origins() -> void:
	_bottom.visible = false
	_origin_panel = PanelContainer.new()
	_origin_panel.set_anchors_preset(Control.PRESET_CENTER)
	_origin_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_origin_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_origin_panel)
	_fill_origins()


func _fill_origins() -> void:
	_clear(_origin_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	_origin_panel.add_child(box)
	_text(box, "Wer warst du, bevor die Halle brannte?", 26, Color("f0c860"))
	var g := HBoxContainer.new()
	box.add_child(g)
	var m := _button(g, "Mann", func(): _female = false; _fill_origins())
	var f := _button(g, "Frau", func(): _female = true; _fill_origins())
	m.toggle_mode = true
	f.toggle_mode = true
	m.set_pressed_no_signal(not _female)
	f.set_pressed_no_signal(_female)
	for id in Content.origins:
		var o: Dictionary = Content.origins[id]
		var playable := Content.sagas.has(id)
		var god: String = Content.gods.get(o.god, {}).get("name", "Loki")
		var b := _button(box, "%s  ·  %s\n%s" % [o.name, god, o.start if playable else "Kommt später."], _begin.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 560
		b.disabled = not playable


func _begin(id: String) -> void:
	Game.act("begin", id, _female)
	_origin_panel.queue_free()
	_origin_panel = null
	_bottom.visible = true
	_saga_panel.visible = true
	_saga_key = ""
	refresh()
	_clear(_saga_box)
	_text(_saga_box, "Midgards Erbe", 28, Color("f0c860"))
	_text(_saga_box, Saga.data(Game.st).intro)
	_button(_saga_box, "Weiter", _fill_saga)


# ---------- Krieg ----------

func _toggle_war() -> void:
	_gods_panel.visible = false
	_saga_panel.visible = false
	_war_panel.visible = not _war_panel.visible
	if _war_panel.visible:
		_update_war()


func _build_war() -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(450, 520)
	_war_panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)
	_war_head = _text(box, "", 18)
	_war_head.custom_minimum_size.x = 420
	var row := HBoxContainer.new()
	box.add_child(row)
	for n in [1, 5]:
		_recruit.append(_button(row, "", func(): Game.act("recruit", n)))
	_text(box, "Raubzüge", 22, Color("f0c860"))
	_war_raid = _text(box, "", 16, Color("b8a27a"))
	_war_raid.custom_minimum_size.x = 420
	for id in Content.raids:
		var b := _button(box, "", _send_raid.bind(id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 420
		_targets[id] = b
	_text(box, "Verteidigung", 22, Color("f0c860"))
	_war_def = _text(box, "", 16)
	_war_def.custom_minimum_size.x = 420


func _send_raid(id: String) -> void:
	if Game.act("raid", id, War.max_crew(Game.st)):
		toast("Das Langschiff legt ab nach %s." % Content.raids[id].name)


func _update_war() -> void:
	var st := Game.st
	_war_head.text = "Krieger: %d (zu Hause %d)   Platz: %d\nKampfkraft je Krieger: %.2f" % [st.warriors, War.home(st), War.cap(st), War.mult(st)]
	for k in _recruit.size():
		var n: int = [1, 5][k]
		_recruit[k].text = "+%d ausbilden (%s)" % [n, _cost_text(War.recruit_cost(n))]
		_recruit[k].disabled = not War.can_recruit(st, n)
	if War.cap(st) == 0:
		_war_head.text += "\nBau eine Kriegerhalle, um Krieger auszubilden."
	var n := War.max_crew(st)
	if not st.raid.is_empty():
		_war_raid.text = "Unterwegs nach %s: %d Krieger, zurück in %d s." % [Content.raids[st.raid.id].name, st.raid.n, ceili(float(st.raid.end) - st.clock)]
	elif War.crew(st) == 0:
		_war_raid.text = "Bau ein Bootshaus am Wasser, um auf Raubzug zu gehen."
	else:
		_war_raid.text = "An Bord gehen %d Krieger (Schiffsplatz %d)." % [n, War.crew(st)]
	for id in _targets:
		var d: Dictionary = Content.raids[id]
		var p := War.odds(n * War.mult(st), float(d.strength))
		_targets[id].text = "%s  ·  Stärke %d  ·  %d min  ·  Sieg %d %%\n%s" % [d.name, int(d.strength), ceili(War.raid_time(st, id) / 60.0), roundi(p * 100.0), d.desc]
		_targets[id].disabled = not War.can_raid(st, id, n)
	var dfn := War.defense(st)
	if War.warned(st):
		var s: float = st.attack.str
		_war_def.text = "Ulfrs Schiffe landen in %d s! Ihre Stärke: %d. Eure Abwehr: %.1f. Siegchance: %d %%.\nHol Krieger heim, bilde neue aus oder bete." % [ceili(float(st.attack.at) - st.clock), roundi(s), dfn, roundi(War.odds(dfn, s) * 100.0)]
		_war_def.add_theme_color_override("font_color", Color("e07050"))
	else:
		var when := "bald" if st.next_attack <= 0.0 else "in etwa %d min" % maxi(1, roundi((st.next_attack - st.clock) / 60.0))
		_war_def.text = "Eure Abwehr: %.1f (Krieger zu Hause, Wachtürme %d, du selbst).\nNächster Angriff erwartet: %s. Erwartete Stärke: %d.\nWachtürme verdoppeln die Vorwarnzeit." % [dfn, War.towers(st), when, roundi(War.attack_strength(st))]
		_war_def.add_theme_color_override("font_color", Color("e8dcc4"))
