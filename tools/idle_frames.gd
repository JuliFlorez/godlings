extends SceneTree
## Tiras de cuadros de los ratos libres (ver VillagerIdle y RigIdle), de cerca: para ver cómo queda
## una pose sin abrir el juego. Arranca una partida en la ranura de prueba, deja un aldeano solo en
## el medio de la isla (y otro, amigo, para el saludo), le hace hacer cada cosa y guarda una imagen
## por cada una (idle_sit.png...) con un cuadro cada step segundos, de izquierda a derecha y de
## arriba abajo. Necesita dibujar de verdad (no --headless), y el mouse no puede quedar encima del
## aldeano (lo toma como tu mano y se pone a rezar): lo manda a una esquina.
## Correr con: godot --path . --fixed-fps 60 --script res://tools/idle_frames.gd -- --out=carpeta
##     [--acts=SIT,DANCE] [--step=0.12] [--zoom=3]

const SLOT := 9               # La ranura de prueba (ver tools/ci/screenshots.gd)
const COLS := 8
const MAX_WIDTH := 2400
const CROP := Vector2(72.0, 104.0)   # Lo que se recorta alrededor del aldeano (px del mundo)...
const CROP_UP := 0.62                # ...con su posición a esta altura
const MAX_LENGTH := 3.5              # Los que se repiten (sentado, bailando...), así de largos

var _out := ""
var _acts: PackedStringArray = []
var _step := 0.12
var _zoom := 3.0
var _world: World
var _v: Villager
var _friend: Villager

func _initialize() -> void:
	seed(7)
	SaveSlots.delete(SLOT)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--acts="):
			_acts = a.trim_prefix("--acts=").split(",")
		elif a.begins_with("--step="):
			_step = float(a.trim_prefix("--step="))
		elif a.begins_with("--zoom="):
			_zoom = float(a.trim_prefix("--zoom="))
	if _out == "":
		_out = OS.get_user_data_dir().path_join("ratos_libres")
	if _acts.is_empty():
		_acts = VillagerIdle.Act.keys().slice(1)
	DirAccess.make_dir_recursive_absolute(_out)
	Settings.random_events = false
	change_scene_to_file("res://world/world.tscn")
	_run()

## Espera n cuadros con la cámara encima del aldeano (y el mouse lejos).
func _frames(n: int) -> void:
	for i in n:
		root.warp_mouse(Vector2(4, 4))
		if _world and is_instance_valid(_v):
			_world.zoom = _zoom
			_world._zoom_target = _zoom
			var mid := root.get_visible_rect().size * 0.5
			_world._view = mid - _v.global_position * _zoom - Vector2(0.0, _world.lift)
			_world._apply_view()
		await process_frame

func _run() -> void:
	await _frames(10)
	_world = current_scene as World
	await _frames(int((TitleMenu.OPEN_FADE + 0.3) * 60))
	_world._start_slot(SLOT)
	_world._descent.set_speed_scale(40.0)
	while not _world.playing:
		await _frames(1)
	await _frames(60)
	var vs := get_nodes_in_group("villager")
	_v = vs[0]
	_friend = vs[1] if vs.size() > 1 else null
	for o in vs:
		if o != _v and o != _friend:
			o.queue_free()
	_park_friend()
	var center := _v.island_center
	for act_name in _acts:
		var act: int = VillagerIdle.Act[act_name]
		_v.activity.stop()
		_v.hunger = 0.0
		_v.tiredness = 0.0
		_v.global_position = center
		_v.velocity = Vector2.ZERO
		_v.rig.set_facing_left(false)
		await _frames(40)
		if act == VillagerIdle.Act.WAVE and _friend:
			_friend.visible = true
			_friend.process_mode = Node.PROCESS_MODE_INHERIT
			_friend.global_position = center + Vector2(110, 0)
			Relations.make(_v, _friend, Relations.Kind.FRIEND)
			_friend.activity.stop()
			_v.activity._wave_cool = 0.0
			_friend.activity._wave_cool = 0.0
			_v.activity._look_for_friend()
		else:
			_v.activity._begin(act)
			_v.activity.length = minf(_v.activity.length, MAX_LENGTH)
		var shots: Array[Image] = []
		while _v.activity.act != VillagerIdle.Act.NONE and shots.size() < 80:
			shots.append(_crop())
			await _frames(int(_step * 60))
		for k in 3:   # Y cómo queda después
			shots.append(_crop())
			await _frames(int(_step * 60))
		_sheet(shots, _out.path_join("idle_%s.png" % act_name.to_lower()))
		_park_friend()
	quit()

## El amigo (para el saludo) queda quieto y escondido mientras tanto.
func _park_friend() -> void:
	if _friend:
		_friend.visible = false
		_friend.process_mode = Node.PROCESS_MODE_DISABLED

func _crop() -> Image:
	var img := root.get_texture().get_image()
	var k := Vector2(img.get_size()) / root.get_visible_rect().size   # La ventana puede ser más grande que la vista
	var p := _v.get_global_transform_with_canvas().origin * k
	var size := Vector2i(CROP * _zoom * k)
	var r := Rect2i(Vector2i(p) - Vector2i(int(size.x * 0.5), int(size.y * CROP_UP)), size)
	return img.get_region(r.intersection(Rect2i(Vector2i.ZERO, img.get_size())))

func _sheet(shots: Array[Image], path: String) -> void:
	var cw := shots[0].get_width()
	var ch := shots[0].get_height()
	var sheet := Image.create(cw * COLS, ch * ceili(shots.size() / float(COLS)), false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.1, 0.1, 0.1))
	for i in shots.size():
		var s := shots[i]
		s.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i((i % COLS) * cw, floori(i / float(COLS)) * ch))
	if sheet.get_width() > MAX_WIDTH:
		sheet.resize(MAX_WIDTH, int(sheet.get_height() * float(MAX_WIDTH) / sheet.get_width()))
	sheet.save_png(path)
	print("Guardé %s (%d cuadros)" % [path, shots.size()])
