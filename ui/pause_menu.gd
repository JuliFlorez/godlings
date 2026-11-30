extends Control
class_name PauseMenu
## Menú de pausa (Esc). Tiene dos páginas: la principal (continuar, configuración, volver al
## menú de inicio y salir del juego) y la de configuración (volumen, idioma y pantalla, ver
## SettingsPanel), que se abre con su botón y vuelve con "Volver" o Esc. Mientras está abierto
## el juego queda en pausa. Esc no lo abre si la tienda, la colocación de decoraciones o la
## pistola están usando esa tecla.

signal locale_changed

var hud: HUD
var _main: Control        # La página principal
var _settings: Control    # La página de configuración
var _options: SettingsPanel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_main = _build_main()
	center.add_child(_main)
	_settings = _build_settings()
	center.add_child(_settings)
	_show(_main)

func open() -> void:
	visible = true
	get_tree().paused = true
	_show(_main)

func close() -> void:
	visible = false
	get_tree().paused = false

## Muestra una de las dos páginas.
func _show(page: Control) -> void:
	_main.visible = page == _main
	_settings.visible = page == _settings
	if page == _settings:
		_options.sync()

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(Controls.BACK):
		return
	if visible and _settings.visible:
		_show(_main)   # Esc en la configuración vuelve a la página principal
	elif visible:
		close()
	elif hud and hud.esc_is_free():
		open()
	else:
		return
	get_viewport().set_input_as_handled()

# ---- Construcción ----
func _panel(width: float) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", UiStyle.window(0.97, Vector4(22, 18, 22, 20)))
	return panel

func _title(col: VBoxContainer, text: String) -> void:
	var title := UiStyle.label(text, 22, UiStyle.C_TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var line := ColorRect.new()
	line.color = UiStyle.C_PANEL_BORDER
	line.custom_minimum_size = Vector2(0, 1)
	col.add_child(line)

func _build_main() -> Control:
	var panel := _panel(300)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	_title(col, "Pausa")

	var resume := UiStyle.button("Continuar", UiStyle.C_SHOP)
	resume.add_theme_color_override("font_color", Color(0.08, 0.14, 0.08))
	resume.add_theme_color_override("font_hover_color", Color(0.08, 0.14, 0.08))
	resume.custom_minimum_size = Vector2(0, 44)
	resume.pressed.connect(close)
	col.add_child(resume)
	var settings := UiStyle.button("Configuración", Color(UiStyle.C_DEVOTION, 0.35))
	settings.pressed.connect(func(): _show(_settings))
	col.add_child(settings)
	# Guarda y vuelve al cielo, a elegir partida (ver World._to_title)
	var menu := UiStyle.button("Menú principal", Color(1, 1, 1, 0.08))
	menu.pressed.connect(func(): hud.menu_requested.emit())
	col.add_child(menu)
	var quit := UiStyle.button("Salir del juego", Color(0.75, 0.25, 0.22))
	quit.pressed.connect(func():
		Settings.save()
		# Igual que cerrar la ventana: así el mundo guarda la partida antes de salir
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		get_tree().quit())
	quit.visible = not OS.has_feature("web")   # En el navegador no se puede cerrar la pestaña
	col.add_child(quit)

	var note := UiStyle.label("La partida se guarda sola.", 12, UiStyle.C_MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	return panel

func _build_settings() -> Control:
	var panel := _panel(380)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	_title(col, "Configuración")

	_options = SettingsPanel.new()
	_options.locale_changed.connect(locale_changed.emit)
	col.add_child(_options)

	var back := UiStyle.button("Volver", Color(1, 1, 1, 0.08))
	back.pressed.connect(func(): _show(_main))
	col.add_child(back)
	return panel
