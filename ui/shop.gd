extends Control
class_name Shop
## Tienda: se gastan ofrendas, y en las cosas malas (los poderes malos, la Luna de Sangre y los
## tiburones) también sacrificios (ver Game.buy). Va en pestañas, de a una por vez: la isla (decoraciones, que se
## cobran recién al colocarlas, ver DecorPlacer), los poderes malos (pistola, rayo, meteorito,
## tornado, diluvio, peste, espora y la manzana de la discordia), los buenos (curar, la vacuna, el
## escudo, la resurrección, el arco de Cupido y la pelota de la amistad), y el cielo y los tiburones
## (la Luna de Sangre y los tiburones).
## Las filas de tarjetas muestran de a MAX_CARDS y, si hay más, se corren con flechas (ver
## ArrowRow). Tiene el tamaño de la pestaña más grande, así no salta al cambiar. Se vuelve a abrir en la
## última que se miró, o en la del poder bloqueado que se tocó en la barra (ver HUD.open_shop).

enum Tab { ISLAND, EVIL, GOOD, SKY }
## Por pestaña: [título, ícono (ver HudIcon), color, lo que hay]
const TABS := {
	Tab.ISLAND: ["Isla", "island", Color(1.0, 0.86, 0.42),
			"Decoraciones: se cobran recién al colocarlas. Las palmeras dan cocos y los arbustos, bayas para los que tienen hambre."],
	Tab.EVIL: ["Poderes malos", "evil", UiStyle.C_EVIL, "Para castigar a tus aldeanos (y sacrificarlos). Cuestan ofrendas y sacrificios."],
	Tab.GOOD: ["Poderes buenos", "holy", UiStyle.C_HOLY, "Para cuidar a tus aldeanos y juntarlos."],
	Tab.SKY: ["Cielo y tiburones", "shark", UiStyle.C_DEVOTION,
			"La Luna de Sangre se come a los que le soltás encima; los tiburones patrullan el agua y el kraken agarra a los de la orilla. Cuestan ofrendas y sacrificios."],
}
const TAB_H := 34.0
const TAB_ICON := 18
const CARD_W := 96.0
const CARD_GAP := 8
const MAX_CARDS := 8           # Las que se ven a la vez en una fila; si hay más, flechas (ver ArrowRow)
const PREVIEW_SIZE := Vector2(76, 60)

## La pestaña que se está mirando (queda para la próxima vez, aunque se rearme la tienda).
static var _tab := Tab.ISLAND

var hud: HUD
var _balance: Label
var _sacrifice_balance: Label
var _desc: Label
var _tab_btns := {}           # Tab -> Button
var _pages := {}              # Tab -> Control
var _deco_buttons := {}       # kind -> Button
var _power_btns := {}         # Power -> Button
var _moon_btn: Button
var _sharks: Array[Dictionary] = []   # Por tarjeta: {btn, icon, price, status}
var _kraken := {}                     # Ídem

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	# Fondo oscurecido: click afuera del panel cierra
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.35)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			close())
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.window(0.96, Vector4(18, 16, 18, 18)))
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	col.add_child(head)
	head.add_child(UiStyle.label("Tienda", 20, UiStyle.C_TEXT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(HudIcon.make("coin", 18))
	_balance = UiStyle.label("", 16, UiStyle.C_OFFERING)
	head.add_child(_balance)
	var coin_gap := Control.new()
	coin_gap.custom_minimum_size = Vector2(6, 0)
	head.add_child(coin_gap)
	head.add_child(HudIcon.sacrifice(20))
	_sacrifice_balance = UiStyle.label("", 16, UiStyle.C_TEXT)
	head.add_child(_sacrifice_balance)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(8, 0)
	head.add_child(gap)
	head.add_child(VillagerCard.close_button(close))
	col.add_child(UiStyle.label("Las ofrendas te las dejan rezando (y cada muerte); los sacrificios, cada muerte (el altar da más). Las cosas malas cuestan las dos.", 12, UiStyle.C_MUTED))

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	col.add_child(tabs)
	for t: Tab in TABS:
		_tab_btns[t] = _tab_button(tabs, t)
	_desc = UiStyle.label("", 12, UiStyle.C_TEXT)
	col.add_child(_desc)

	# Las páginas, una encima de la otra: se ve la de la pestaña elegida
	var pages := MarginContainer.new()
	col.add_child(pages)
	for t: Tab in TABS:
		var page := HBoxContainer.new()
		page.add_theme_constant_override("separation", 22)
		pages.add_child(page)
		_pages[t] = page
	_build_island(_pages[Tab.ISLAND])
	_build_powers(_pages[Tab.EVIL], _pages[Tab.GOOD])
	_build_sky(_pages[Tab.SKY])
	for t: Tab in [Tab.ISLAND, Tab.EVIL, Tab.GOOD]:
		(_pages[t].get_child(0) as ArrowRow).set_items()   # Ya con sus tarjetas: muestra las primeras
	# Del tamaño de la más grande (las escondidas no cuentan para el tamaño)
	var most := Vector2.ZERO
	for page: Control in _pages.values():
		most = most.max(page.get_combined_minimum_size())
	pages.custom_minimum_size = most
	_set_tab(_tab)

## Decoraciones para la isla.
func _build_island(page: Control) -> void:
	var row := _arrow_row(page)
	for kind: String in Decoration.KINDS:
		var info: Dictionary = Decoration.KINDS[kind]
		var preview := DecorPreview.new()
		preview.kind = kind
		var b := _card(row, preview, info.name, info.price, "Colocar")
		b.pressed.connect(func():
			close()
			hud.decoration_chosen.emit(kind))
		_deco_buttons[kind] = b

## Los poderes malos y los buenos (como las pestañas de la barra, ver HUD.powers).
func _build_powers(evil_page: Control, good_page: Control) -> void:
	var rows := {false: _arrow_row(evil_page), true: _arrow_row(good_page)}   # bueno -> fila
	for power in hud.powers:
		if power.always:
			continue   # La comida no se compra: está desde el principio
		var icon := CenterContainer.new()
		icon.add_child(HudIcon.make(power.icon_kind(), 40))
		_power_btns[power] = _unlock_card(rows[power.good], icon, power.title, power.price, power.shop,
				Game.unlock_power.bind(power), power.sacrifices)

## El cielo (la Luna de Sangre y, próximamente, el Sol de Sangre) y los tiburones.
func _build_sky(page: Control) -> void:
	var sky_col := VBoxContainer.new()
	sky_col.add_theme_constant_override("separation", 10)
	page.add_child(sky_col)
	sky_col.add_child(_section("Cielo"))
	var sky_row := _row(sky_col)
	var moon_icon := CenterContainer.new()
	moon_icon.add_child(HudIcon.make("blood_moon", 44))
	_moon_btn = _unlock_card(sky_row, moon_icon, "Luna de Sangre", Moon.PRICE,
			"De noche, tocá la luna 5 veces. Soltale aldeanos encima para alimentarla.", Game.unlock_blood_moon, Moon.SACRIFICES)
	var sun_icon := CenterContainer.new()
	sun_icon.add_child(HudIcon.make("blood_sun", 44))
	sun_icon.modulate = Color(1, 1, 1, 0.45)
	_card(sky_row, sun_icon, "Sol de Sangre", -1, "Próximamente").disabled = true

	var shark_col := VBoxContainer.new()
	shark_col.add_theme_constant_override("separation", 10)
	page.add_child(shark_col)
	shark_col.add_child(_section(tr("Tiburones (máx. %d)") % Shark.MAX))
	var shark_row := _row(shark_col)
	for i in Shark.MAX:
		var card := _beast_card(shark_row, "shark", tr("Tiburón %d") % (i + 1), Shark.PRICE, Shark.SACRIFICES)
		(card.btn as Button).pressed.connect(func():
			if Game.shark_owned[i]:
				Game.set_shark_on(i, not Game.shark_on[i])
			else:
				Game.buy_shark()
			_sync())
		_sharks.append(card)

	var kraken_col := VBoxContainer.new()
	kraken_col.add_theme_constant_override("separation", 10)
	page.add_child(kraken_col)
	kraken_col.add_child(_section("Kraken"))
	_kraken = _beast_card(_row(kraken_col), "kraken", "Kraken", Kraken.PRICE, Kraken.SACRIFICES)
	(_kraken.btn as Button).tooltip_text = "Saca los tentáculos del agua y agarra a los que flotan o andan por la orilla. Rescatalos agarrándolos, o lastimalo para que los suelte."
	(_kraken.btn as Button).pressed.connect(func():
		if Game.kraken_owned:
			Game.set_kraken_on(not Game.kraken_on)
		else:
			Game.buy_kraken()
		_sync())

## La tarjeta de un bicho que se compra y después se prende y se apaga: {btn, icon, price, status}.
func _beast_card(row: Control, icon_name: String, title: String, price: int, sacrifice_cost: int) -> Dictionary:
	var icon := CenterContainer.new()
	icon.add_child(HudIcon.make(icon_name, 40))
	var b := _card(row, icon, title, price, "Comprar", sacrifice_cost)
	var card := b.get_parent()
	var price_row: Control = card.get_node("Price")
	var status := UiStyle.label("", 12, UiStyle.C_TEXT)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.add_child(status)
	card.move_child(status, price_row.get_index())
	return {"btn": b, "icon": icon, "price": price_row, "status": status}

## Abre la tienda (en la pestaña tab, o en la última que se miró).
func open(tab := -1) -> void:
	if tab >= 0:
		_set_tab(tab)
	visible = true
	_sync()

func _set_tab(t: Tab) -> void:
	_tab = t
	_desc.text = TABS[t][3]
	for k: Tab in _pages:
		_pages[k].visible = k == t
	for k: Tab in _tab_btns:
		var b: Button = _tab_btns[k]
		var on := k == t
		var c: Color = TABS[k][2]
		var pad := Vector4(10 + TAB_ICON + 7, 2, 14, 2)
		var box := UiStyle.box(Color(c, 0.24), 9, Color(c, 0.8), 2, pad) if on \
				else UiStyle.box(Color(1, 1, 1, 0.06), 9, Color(1, 1, 1, 0.10), 1, pad)
		b.add_theme_stylebox_override("normal", box)
		b.add_theme_stylebox_override("hover", box if on else UiStyle.box(Color(c, 0.14), 9, Color(c, 0.5), 1, pad))
		b.add_theme_stylebox_override("pressed", box)
		for state in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(state, c if on else UiStyle.C_MUTED)
		b.get_meta("icon").modulate = Color.WHITE if on else Color(1, 1, 1, 0.55)

func close() -> void:
	visible = false

func _process(_dt: float) -> void:
	if visible:
		_sync()  # Las ofrendas pueden subir mientras está abierta

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(Controls.BACK):
		close()
		get_viewport().set_input_as_handled()

func _sync() -> void:
	_balance.text = str(Game.offerings)
	_sacrifice_balance.text = str(Game.sacrifices)
	for kind: String in _deco_buttons:
		_deco_buttons[kind].disabled = not Game.can_afford(Decoration.price_of(kind))
	for power: Power in _power_btns:
		_sync_unlock(_power_btns[power], power.unlocked, power.price, power.done, power.sacrifices)
	_sync_unlock(_moon_btn, Game.blood_moon, Moon.PRICE, "Desbloqueada", Moon.SACRIFICES)
	var next := Game.shark_owned.find(false)   # Se compran en orden: el primero que falta
	for i in _sharks.size():
		# (Si matan al primero y el segundo sigue vivo, se recompra el primero)
		_sync_beast(_sharks[i], Game.shark_owned[i], Game.shark_on[i], i == next and Game.can_buy(Shark.PRICE, Shark.SACRIFICES))
	_sync_beast(_kraken, Game.kraken_owned, Game.kraken_on, Game.can_buy(Kraken.PRICE, Kraken.SACRIFICES))

func _sync_beast(s: Dictionary, bought: bool, on: bool, buyable: bool) -> void:
	var b: Button = s.btn
	on = on and bought
	s.price.visible = not bought
	s.status.visible = bought
	s.status.text = "Activo" if on else "Apagado"
	s.status.add_theme_color_override("font_color", UiStyle.C_SHOP if on else UiStyle.C_MUTED)
	s.icon.modulate = Color.WHITE if on or not bought else Color(1, 1, 1, 0.45)
	if bought:
		b.text = "Desactivar" if on else "Activar"
		b.disabled = false
	else:
		b.text = "Comprar"
		b.disabled = not buyable

## done: lo que dice una vez desbloqueado ("Desbloqueada" o "Desbloqueado", según el artículo).
## sacrifice_cost: lo que cuesta en sacrificios (las cosas malas).
func _sync_unlock(b: Button, unlocked: bool, price: int, done: String, sacrifice_cost := 0) -> void:
	b.text = done if unlocked else "Desbloquear"
	b.disabled = unlocked or not Game.can_buy(price, sacrifice_cost)

# ---- Construcción ----
## Tarjeta de algo que se desbloquea una sola vez (armas, poderes, la Luna de Sangre).
func _unlock_card(parent: Control, preview: Control, title: String, price: int, tip: String, unlock: Callable,
		sacrifice_cost := 0) -> Button:
	var b := _card(parent, preview, title, price, "Desbloquear", sacrifice_cost)
	b.tooltip_text = tip
	b.pressed.connect(func():
		unlock.call()
		_sync())
	return b

## Pestaña con su ícono adelante del título.
func _tab_button(parent: Control, t: Tab) -> Button:
	var b := Button.new()
	b.text = TABS[t][0]
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, TAB_H)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(_set_tab.bind(t))
	parent.add_child(b)
	var icon := HudIcon.make(TABS[t][1], TAB_ICON)
	icon.position = Vector2(10, (TAB_H - TAB_ICON) * 0.5)
	b.add_child(icon)
	b.set_meta("icon", icon)
	return b

## Una fila de tarjetas (de su alto, aunque la página sea más alta: si no, se estiran).
func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", CARD_GAP)
	row.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(row)
	return row

## Una fila de tarjetas que muestra de a MAX_CARDS, con flechas si hay más (ver ArrowRow); devuelve
## donde van las tarjetas. Hay que llamar a set_items cuando ya estén todas (ver _ready).
func _arrow_row(parent: Control) -> HBoxContainer:
	var scroll := ArrowRow.new(MAX_CARDS, CARD_GAP)
	scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	parent.add_child(scroll)
	return scroll.row

func _section(title: String) -> Label:
	var l := UiStyle.label(title, 11, UiStyle.C_MUTED)
	l.uppercase = true   # Mayúsculas al mostrar, así el texto sigue siendo la clave de traducción
	return l

## Tarjeta de un artículo; devuelve el botón de comprar. price < 0: sin precio. sacrifice_cost:
## lo que cuesta además en sacrificios (las cosas malas), al lado de las ofrendas.
func _card(parent: Control, preview: Control, title: String, price: int, action: String, sacrifice_cost := 0) -> Button:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_W, 0)
	card.add_theme_stylebox_override("panel", UiStyle.box(Color(1, 1, 1, 0.06), 12, Color(1, 1, 1, 0.10), 1, Vector4(10, 10, 10, 10)))
	parent.add_child(card)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	card.add_child(v)

	preview.custom_minimum_size = PREVIEW_SIZE
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(preview)
	var name_l := UiStyle.label(title, 13, UiStyle.C_TEXT)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Los nombres largos ("Arbusto de bayas") en dos renglones, así la tienda entra a lo ancho
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_l.custom_minimum_size = Vector2(PREVIEW_SIZE.x, 0)
	v.add_child(name_l)

	var price_row := HBoxContainer.new()
	price_row.name = "Price"
	price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	price_row.add_theme_constant_override("separation", 4)
	v.add_child(price_row)
	if price >= 0:
		price_row.add_child(HudIcon.make("coin", 12))
		price_row.add_child(UiStyle.label(str(price), 12, UiStyle.C_OFFERING))
		if sacrifice_cost > 0:
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(3, 0)
			price_row.add_child(gap)
			price_row.add_child(HudIcon.sacrifice(14))
			price_row.add_child(UiStyle.label(str(sacrifice_cost), 12, UiStyle.C_TEXT))
	else:
		price_row.add_child(UiStyle.label("—", 12, UiStyle.C_MUTED))

	var b := Button.new()
	b.text = action
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 28)
	b.add_theme_font_size_override("font_size", 12)
	var ink := Color(0.08, 0.14, 0.08)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.C_SHOP, 8, UiStyle.C_SHOP.lightened(0.3), 1))
	b.add_theme_stylebox_override("hover", UiStyle.box(UiStyle.C_SHOP.lightened(0.15), 8, UiStyle.C_SHOP.lightened(0.5), 1))
	b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.C_SHOP.darkened(0.15), 8, UiStyle.C_SHOP.darkened(0.3), 1))
	b.add_theme_stylebox_override("disabled", UiStyle.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.08), 1))
	v.add_child(b)
	return b

## Vista previa de una decoración, con su mismo dibujo.
class DecorPreview extends Control:
	const DOCK_AT := Vector2(20, 14)   # (El muelle se dibuja de la orilla para abajo, con la canoa al costado)
	var kind := ""

	func _process(_dt: float) -> void:
		if is_visible_in_tree():
			queue_redraw()

	func _draw() -> void:
		var s: float = Decoration.KINDS[kind].icon_scale
		Decoration.paint(self, kind, 0.5, World.anim_time, Decoration.ALL_FRUIT, 1.0, "",
				Vector2(size.x * 0.5, size.y - 6.0) if kind != "dock" else DOCK_AT, s)
