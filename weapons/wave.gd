extends Power
class_name Wave
## Ola gigante: se desbloquea en la tienda y se desata desde el HUD o con su tecla. Viene del mar, de
## frente, cada vez más alta; sube por la arena hasta más o menos la mitad de la isla y vuelve,
## llevándose al agua a los que agarró (vivos y cadáveres, ver Villager.swept_away y carrier). Los que
## la ven venir corren para el fondo, pero no todos llegan. Da vuelta las canoas y deshace los castillos
## de arena; a las chozas no les hace nada. A los que se lleva se los puede sacar del agua antes de que
## se ahoguen, o agarrarlos mientras los arrastra.
## No se apunta (como el diluvio y el terremoto). La misma tecla otra vez la deshace, si todavía no
## llegó a la isla.

const COOLDOWN := 35.0           # Lo que tarda en recargarse después
const APPROACH := 2.4            # Lo que tarda en llegar a la orilla...
const CLIMB := 0.8               # ...en subir por la arena...
const HOLD := 0.35
const RECEDE := 2.6              # ...y en volver
const FROM := 190.0              # Desde dónde viene: esto más adelante de la orilla
const OUT := 80.0                # Hasta dónde se los lleva, mar adentro
const REACH := 0.55              # Lo que tapa de la isla, de adelante para atrás
const TALL := 58.0               # La cresta, llegando a la orilla...
const THIN := 13.0               # ...y ya desparramada en la arena
const FEET := 30.0               # Los pies van así de abajo del borde caminable (ver Villager.ground_point)
const SEE := 0.8                 # Los que la ven venir y corren
const RUN_TIME := 2.2
const FEAR := 16.0
const C_DEEP := Color(0.06, 0.4, 0.62, 0.95)
const C_FACE := Color(0.16, 0.62, 0.8, 0.88)
const C_THIN := Color(0.5, 0.85, 0.92, 0.55)
const C_FOAM := Color(0.95, 0.99, 1.0, 0.95)

var _t := -1.0                   # Segundos desde que salió (-1: no hay)
var _cooldown := 0.0
var _line := INF                 # Hasta dónde llegó (la y del piso)
var _tall := 0.0
var _taken := {}                 # Villager -> cuánto más adelante del borde va
var _front := 0.0                # La orilla de adelante de la isla...
var _back := 0.0                 # ...y el fondo
var _roar: AudioStreamPlayer
static var _roar_wav: AudioStreamWAV

func _init() -> void:
	id = "wave"
	title = "Ola gigante"
	accent = UiStyle.C_WAVE
	aims = false   # No se apunta: barre toda la orilla de adelante
	price = 320
	sacrifices = 7
	tooltip = "Desatar la ola gigante"
	locked_tooltip = "Desbloqueala en la tienda (%d ofrendas y %d sacrificios)"
	need = "Desbloqueá la ola gigante en la tienda"
	unlocked_text = "¡Ola gigante desbloqueada! Desatala con %s"
	done = "Desbloqueada"
	shop = "Una ola que barre la orilla de adelante y se lleva al agua a los que agarra. También da vuelta las canoas."
	hint = "¡Se viene una ola gigante! Se lleva a los que agarra en la orilla · %s para deshacerla."

func _ready() -> void:
	z_index = 9   # Por delante de los que se lleva
	_roar = AudioStreamPlayer.new()
	_roar.volume_db = -5.0
	add_child(_roar)

func _can_arm() -> bool:
	if _cooldown > 0.0:
		Game.announce(tr("La ola gigante se está recargando (%d s)") % ceili(_cooldown), UiStyle.C_WARN)
		return false
	return not rolling()

func _on_armed(on: bool) -> void:
	if on:
		strike()
		return
	_cooldown = COOLDOWN
	if rolling() and _t < APPROACH:
		_end()   # Todavía no llegó: se deshace

func recharge() -> float:
	return 1.0 - _cooldown / COOLDOWN

## Está pasando.
func rolling() -> bool:
	return _t >= 0.0

func strike() -> void:
	var poly := _island()
	if rolling() or poly.size() < 3:
		return
	_front = -INF
	_back = INF
	for p in poly:
		_front = maxf(_front, p.y)
		_back = minf(_back, p.y)
	_t = 0.0
	_taken.clear()
	if _roar_wav == null:
		_roar_wav = _make_roar()
	_roar.stream = _roar_wav
	_roar.play()
	Game.announce("¡Se viene una ola gigante!", UiStyle.C_WARN)

## Dónde está el borde de la ola (la y del piso) a los t segundos.
func line_at(t: float) -> float:
	var shore := _front + FEET
	var top := lerpf(_front, _back, REACH) + FEET
	if t < APPROACH:
		return lerpf(shore + FROM, shore, t / APPROACH)
	t -= APPROACH
	if t < CLIMB:
		return lerpf(shore, top, sin(t / CLIMB * PI * 0.5))
	t -= CLIMB + HOLD
	if t < 0.0:
		return top
	return lerpf(top, shore + OUT, smoothstep(0.0, 1.0, minf(1.0, t / RECEDE)))

## Lo alta que es la cresta a los t segundos.
func _height_at(t: float) -> float:
	if t < APPROACH:
		return lerpf(14.0, TALL, smoothstep(0.0, 1.0, t / APPROACH))
	t -= APPROACH
	if t < CLIMB:
		return lerpf(TALL, THIN, smoothstep(0.0, 1.0, t / CLIMB))
	t -= CLIMB + HOLD
	return lerpf(THIN, 3.0, clampf(t / RECEDE, 0.0, 1.0))

func _process(dt: float) -> void:
	if not armed:
		_cooldown = maxf(0.0, _cooldown - dt)
	if not rolling():
		return
	var before := _t
	_t += dt
	_line = line_at(_t)
	_tall = _height_at(_t)
	if before < APPROACH * 0.35 and _t >= APPROACH * 0.35:
		_scare()
	if before < APPROACH and _t >= APPROACH:
		_shake()
	if _t < APPROACH + CLIMB + HOLD:
		_sweep()
	_drag_along(dt)
	if _t >= APPROACH + CLIMB + HOLD + RECEDE:
		_end()
		if armed:
			set_armed(false)   # Empieza a recargarse
	queue_redraw()

## La ven venir: casi todos los que están en la isla corren para el fondo.
func _scare() -> void:
	for node in get_tree().get_nodes_in_group("villager"):
		var v := node as Villager
		if v == null or not v.is_alive() or v.is_zombie() or v.inside:
			continue
		v.add_fear(FEAR)
		if randf() < SEE:
			v.run_from(v.global_position + Vector2(randf_range(-30.0, 30.0), 100.0), RUN_TIME * randf_range(0.7, 1.2))

## Se lleva a los que ya tapó.
func _sweep() -> void:
	for node in get_tree().get_nodes_in_group("villager"):
		var v := node as Villager
		if v and not _taken.has(v) and v.can_be_swept() and v.ground_point().y >= _line:
			_taken[v] = randf_range(8.0, 26.0)
			v.swept_away(self)
			v.add_mood(VillagerMood.MOOD_WAVE, "Se lo llevó una ola")
			_splash(v.global_position, 10)
	for c: Canoe in get_tree().get_nodes_in_group("canoe"):
		if c.state != Canoe.State.SUNK and c.spot.y >= _line:
			if is_instance_valid(c.rower):
				c.rower.overboard()
			c.capsize()
	for s: SandCastle in get_tree().get_nodes_in_group("sandcastle"):
		if s.global_position.y >= _line:
			s.wash()

## Los que agarró van flotando en la resaca, mar adentro.
func _drag_along(dt: float) -> void:
	for key: Variant in _taken.keys():
		var v: Villager = key if is_instance_valid(key) else null
		if v == null or v.carrier != self or not v.in_water or v.dragging or v.eaten:
			if v and v.carrier == self:
				v.carrier = null   # Lo rescataste, se lo comieron...
			_taken.erase(key)
			continue
		var center: float = _line + _taken[key] - Villager.WATERLINE_DEPTH
		if v.global_position.y < center:
			v.global_position.y = center   # El borde que vuelve lo empuja
		v.global_position.x += sin(_t * 3.0 + v.id_number) * 22.0 * dt
		v.rotation = sin(_t * 5.0 + v.id_number) * 0.35
		v.water_surface_y = v.global_position.y

func _end() -> void:
	for key: Variant in _taken.keys():
		if is_instance_valid(key) and (key as Villager).carrier == self:
			(key as Villager).carrier = null   # Desde acá flota solo (y se ahoga, como cualquiera)
	_taken.clear()
	_t = -1.0
	_line = INF
	queue_redraw()

func _shake() -> void:
	var world := get_parent()
	if world and "shake" in world:
		var tw := create_tween()
		for i in 7:
			tw.tween_property(world, "shake", Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * (7.0 - i), 0.05)
		tw.tween_property(world, "shake", Vector2.ZERO, 0.05)
	var poly := _island()
	for i in 6:
		_splash(Vector2(lerpf(_left(poly), _right(poly), (i + 0.5) / 6.0), _front + FEET), 14)

func _island() -> PackedVector2Array:
	var poly: Variant = get_parent().get("island_poly_global") if get_parent() else null
	return poly if poly is PackedVector2Array else PackedVector2Array()

static func _left(poly: PackedVector2Array) -> float:
	var x := INF
	for p in poly:
		x = minf(x, p.x)
	return x

static func _right(poly: PackedVector2Array) -> float:
	var x := -INF
	for p in poly:
		x = maxf(x, p.x)
	return x

func _splash(at: Vector2, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = amount
	p.lifetime = 0.7
	p.direction = Vector2.UP
	p.spread = 60.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 240.0
	p.gravity = Vector2(0, 600)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.5
	p.color = Color(C_FOAM, 0.85)
	p.z_index = 15
	get_parent().add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

# ---- Dibujo ----
## El borde del agua en la columna x: ondulado (y con unas lenguas que se adelantan en la arena).
func _edge(x: float) -> float:
	return _line + sin(x * 0.021 + _t * 1.7) * 5.0 + sin(x * 0.057 - _t * 2.3) * 2.5

## La cresta en la columna x: más alta en el medio.
func _crest(x: float, mid: float) -> float:
	var k := 1.0 - 0.35 * minf(1.0, absf(x - mid) / 700.0)
	return _tall * k * (1.0 + 0.1 * sin(x * 0.03 - _t * 4.0))

func _draw() -> void:
	if not rolling():
		return
	var view := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var mid := view.get_center().x
	var fade := smoothstep(0.0, 0.5, _t) * (1.0 - smoothstep(0.75, 1.0, (_t - APPROACH - CLIMB - HOLD) / RECEDE))
	var thin := smoothstep(TALL * 0.8, THIN, _tall)   # 0 una pared de agua .. 1 una lámina sobre la arena
	var face := C_FACE.lerp(C_THIN, thin)
	var deep := C_DEEP.lerp(C_THIN, thin)
	var bottom := maxf(_line + 40.0, _front + FEET + 26.0)
	const STEP := 14.0
	var n := ceili(view.size.x / STEP) + 2
	var top := PackedVector2Array()
	var verts := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in n + 1:
		var x := view.position.x - STEP + i * STEP
		var y := _edge(x)
		var h := _crest(x, mid)
		top.append(Vector2(x, y - h))
		# De arriba para abajo: la cresta, la pared, el pie, y se pierde en el mar
		for row: Array in [[y - h, face], [y - h * 0.45, face.lerp(deep, 0.5)], [y + 6.0, deep], [bottom, Color(deep, deep.a * 0.75)], [bottom + 60.0, Color(deep, 0.0)]]:
			verts.append(Vector2(x, row[0]))
			cols.append(Color(row[1], row[1].a * fade))
		if i == 0:
			continue
		for r in 4:
			var a := (i - 1) * 5 + r
			idx.append_array(PackedInt32Array([a, a + 5, a + 1, a + 1, a + 5, a + 6]))
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, verts, cols)
	# Rayas de la pared de agua
	for i in range(0, n, 3):
		var p := top[i]
		var h := _crest(p.x, mid)
		if h > 18.0:
			draw_polyline(PackedVector2Array([p + Vector2(0, h * 0.15), p + Vector2(4, h * 0.5), p + Vector2(2, h * 0.85)]),
					Color(1, 1, 1, 0.22 * fade), 1.6, true)
	# La espuma de la cresta: una banda y bollitos que se mueven
	var foam := Color(C_FOAM, C_FOAM.a * fade)
	draw_polyline(top, foam, lerpf(7.0, 4.0, thin), true)
	for i in n:
		var p := top[i]
		var r := lerpf(6.5, 3.2, thin) * (0.65 + 0.35 * sin(i * 2.4 + _t * 6.0))
		draw_circle(p + Vector2(sin(i * 1.7) * 3.0, 2.0), r, foam, true, -1.0, true)
	# Y manchitas de espuma que quedan atrás
	for i in range(0, n, 2):
		var x := top[i].x + sin(i * 5.1) * 9.0
		var y := _edge(x) + 14.0 + fposmod(i * 7.3, 22.0)
		draw_line(Vector2(x - 6.0, y), Vector2(x + 7.0, y), Color(1, 1, 1, 0.4 * fade), 1.8, true)

# ---- Sonido ----
## El mar que crece, rompe al llegar a la orilla y se va.
static func _make_roar() -> AudioStreamWAV:
	var rate := 22050
	var dur := APPROACH + CLIMB + HOLD + RECEDE
	var n := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var low := 0.0
	var mid := 0.0
	var peak := 0.0
	for i in n:
		var t := float(i) / rate
		var noise := randf_range(-1.0, 1.0)
		low = lerpf(low, noise, 0.03)
		mid = lerpf(mid, noise, 0.25)
		var grow := pow(minf(1.0, t / APPROACH), 2.0)
		var after := maxf(0.0, t - APPROACH)
		var env := grow if t < APPROACH else exp(-after * 0.9) * minf(1.0, (dur - t) * 2.0)
		var hiss := exp(-after * 1.6) if t >= APPROACH else grow * 0.15
		buf[i] = low * 3.5 * env + mid * 0.5 * hiss * env
		peak = maxf(peak, absf(buf[i]))
	return Synth.wav(buf, rate, 0.95 / maxf(peak, 0.001))
