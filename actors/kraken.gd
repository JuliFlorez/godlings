extends Node2D
class_name Kraken
## El kraken: se compra en la tienda, como los tiburones (y se prende y se apaga; ver Game.kraken_on).
## Vive en el fondo, adelante de la isla, y cada tanto saca los tentáculos: agarra a los que flotan en el
## mar, a los que salen en la canoa y, cada bastante, a uno que ande cerca de la orilla. Lo levanta, lo
## zamarrea y se lo lleva para abajo. Mientras lo tiene se lo puede rescatar agarrándolo, o lastimando
## al kraken con la pistola, el rayo o el meteorito (ver hurt_near): lo suelta y por un buen rato no
## aparece. No se muere: no hay que volver a comprarlo. El que está en la orilla puede verlo salir y
## escaparse corriendo.
## Al que tiene lo mueve él (ver Villager.carrier). Se dibuja en coordenadas del mundo.

enum State { HIDDEN, RISING, REACHING, HOLDING, DRAGGING, SINKING }

const PRICE := 240
const SACRIFICES := 6             # Las cosas malas cuestan también sacrificios (ver Game.buy)

const FIRST := Vector2(3.0, 6.0)  # Recién comprado (o prendido), lo que tarda en buscar a alguien
const COOL := Vector2(6.0, 11.0)  # Entre uno y otro
const SHORE_COOL := Vector2(35.0, 60.0)   # Para los de la orilla, bastante más
const HURT_COOL := 40.0           # Lastimado
const LOOK := 0.4
const SHORE := 40.0               # Los que están así de cerca del borde de adelante (px)
const REACH := 105.0              # Hasta dónde llega el tentáculo
const SEE := 0.5                  # El de la orilla lo ve salir y corre
const RUN_TIME := 1.6
const FEAR := 25.0
const RISE_TIME := 0.8
const REACH_TIME := 0.4
const HOLD_TIME := 1.6
const DRAG_TIME := 0.7
const SINK_TIME := 0.7
const LIFT := 62.0                # Lo alto que lo levanta
const ARMS := 3                   # Los otros tentáculos, que se mueven alrededor
const STEPS := 16

const C_SKIN := Color(0.52, 0.24, 0.5)
const C_BELLY := Color(0.86, 0.58, 0.72)
const C_INK := Color(0.17, 0.06, 0.18)

var active := false
var state := State.HIDDEN
var prey: Villager
var spot := Vector2.ZERO          # Dónde salió (en el agua)
var _side := 1.0                  # Para qué lado del kraken quedó la presa
var _tip := Vector2.ZERO          # La punta del tentáculo que agarra
var _from := Vector2.ZERO
var _t := 0.0                     # Segundos en este estado
var _cool := 0.0
var _shore_cool := 0.0
var _up := 0.0                    # 0 abajo del agua .. 1 afuera
var _sound: AudioStreamPlayer
static var _groan_wav: AudioStreamWAV

func _ready() -> void:
	add_to_group("kraken")
	z_index = 8   # Por delante de los aldeanos: el tentáculo los envuelve
	_sound = AudioStreamPlayer.new()
	_sound.volume_db = -8.0
	add_child(_sound)

func set_active(on: bool) -> void:
	active = on
	if on:
		_cool = randf_range(FIRST.x, FIRST.y)
		_shore_cool = 0.0
	elif state != State.HIDDEN:
		_let_go()
		_go(State.SINKING)

func _go(s: State) -> void:
	state = s
	_t = 0.0

func _process(dt: float) -> void:
	if state == State.HIDDEN:
		if not active:
			return
		_cool -= dt
		_shore_cool -= dt
		if _cool <= 0.0:
			_cool = LOOK
			var p := _find_prey()
			if p:
				emerge(p)
		return
	_t += dt
	match state:
		State.RISING:
			_up = smoothstep(0.0, 1.0, _t / RISE_TIME)
			_tip = spot + Vector2(_side * 16.0, -78.0 * _up + sin(_t * 7.0) * 4.0)
			if _t >= RISE_TIME:
				_from = _tip
				_go(State.REACHING)
		State.REACHING:
			if not _can_grab(prey) or prey.body_center().distance_to(spot) > REACH + 30.0:
				_miss()
			else:
				var k := minf(1.0, _t / REACH_TIME)
				_tip = _from.lerp(prey.body_center(), k * k)
				if k >= 1.0:
					_grab()
		State.HOLDING:
			if _has_prey():
				var k := smoothstep(0.0, 0.5, _t)
				var up := spot + Vector2(_side * 24.0, -LIFT - 10.0) + Vector2(sin(_t * 8.0) * 13.0, cos(_t * 6.0) * 6.0) * k
				_move_prey(_from.lerp(up, k))
				if _t >= HOLD_TIME:
					_from = _tip
					_go(State.DRAGGING)
		State.DRAGGING:
			if _has_prey():
				var k := minf(1.0, _t / DRAG_TIME)
				_move_prey(_from.lerp(spot + Vector2(_side * 6.0, 12.0), k * k))
				if k >= 1.0:
					_swallow()
		State.SINKING:
			_up = 1.0 - smoothstep(0.0, 1.0, _t / SINK_TIME)
			_tip = _tip.lerp(spot + Vector2(_side * 8.0, 10.0), 1.0 - exp(-6.0 * dt))
			if _t >= SINK_TIME:
				_up = 0.0
				_go(State.HIDDEN)
	queue_redraw()

# ---- A quién ----
## Lo puede agarrar: flotando en el mar, en la canoa o parado en la isla.
func _can_grab(v: Villager) -> bool:
	if not is_instance_valid(v) or v.is_queued_for_deletion() or v.eaten or v.dragging or v.falling or v.inside \
			or v.tornado or v.altar or v.is_rising() or v.drowning or v.flooded or v.zap_state != VillagerBurn.Zap.NONE \
			or is_instance_valid(v.carrier):
		return false
	return true

## Los que flotan (o van en la canoa) primero; si no hay, cada tanto uno de la orilla.
func _find_prey() -> Villager:
	var view := get_viewport_rect().size.x
	var wet: Array[Villager] = []
	var shore: Array[Villager] = []
	for node in get_tree().get_nodes_in_group("villager"):
		var v := node as Villager
		if v == null or not _can_grab(v) or v.global_position.x < 0.0 or v.global_position.x > view:
			continue
		if v.in_water or (v.boat and v.boat.at_sea()):
			wet.append(v)
		elif not v.boat and v.is_alive() and not v.is_frozen() and _to_shore(v) < SHORE:
			shore.append(v)
	if not wet.is_empty():
		return wet.pick_random()
	if _shore_cool > 0.0 or shore.is_empty():
		return null
	return shore.pick_random()

## Lo que le falta a v para llegar al borde de adelante de la isla.
func _to_shore(v: Villager) -> float:
	return Dock.front_y(v.island_poly, v.global_position.x) - v.global_position.y if v.island_poly.size() > 2 else INF

## Sale del agua al lado de v y va a buscarlo.
func emerge(v: Villager) -> void:
	prey = v
	_side = 1.0 if randf() < 0.5 else -1.0
	var at := v.global_position
	if v.in_water:
		spot = Vector2(at.x, v.water_surface_y + 26.0)
	elif v.boat:
		spot = v.boat.spot + Vector2(0, 30.0)
	else:
		spot = Vector2(at.x, Dock.front_y(v.island_poly, at.x) + Villager.FEET + 24.0)
		_shore_cool = randf_range(SHORE_COOL.x, SHORE_COOL.y)
		if randf() < SEE:
			v.run_from(spot, RUN_TIME)
	spot.x -= _side * 34.0
	_tip = spot
	_up = 0.0
	_go(State.RISING)
	for node in get_tree().get_nodes_in_group("villager"):
		var o := node as Villager
		if o and o.is_alive() and not o.is_zombie():
			var seen := o.witness(spot)
			if seen > 0.0:
				o.add_fear(FEAR * seen)
				if o != v:
					o.scare(1.5, spot)
	Sea.ripple_at(self, spot, 1.8)
	_splash(spot, 24)
	if _groan_wav == null:
		_groan_wav = _make_groan()
	_sound.stream = _groan_wav
	_sound.pitch_scale = randf_range(0.9, 1.1)
	_sound.play()

func _grab() -> void:
	if prey.boat:
		prey.overboard()   # La canoa se da vuelta
	var at := prey.global_position
	prey.swept_away(self)
	prey.global_position = at
	prey.z_index = 0
	_from = prey.body_center()
	_tip = _from
	_splash(_from, 8)
	_go(State.HOLDING)

## Todavía lo tiene; si no (lo agarraste, se lo llevó otra cosa), se va.
func _has_prey() -> bool:
	if is_instance_valid(prey) and prey.carrier == self and prey.in_water and not prey.dragging and not prey.eaten:
		return true
	if is_instance_valid(prey) and prey.carrier == self:
		prey.carrier = null
		if prey.dragging and prey.is_alive():
			prey.add_mood(VillagerMood.MOOD_KRAKEN, "Lo agarró el kraken")
	_miss()
	return false

func _move_prey(at: Vector2) -> void:
	_tip = at
	prey.global_position += at - prey.body_center()
	prey.water_surface_y = prey.global_position.y
	prey.rotation = sin(_t * 9.0) * 0.45

func _swallow() -> void:
	prey.carrier = null
	prey.get_eaten(spot + Vector2(0, 16.0))
	prey = null
	_splash(spot, 26)
	Sea.ripple_at(self, spot, 1.6)
	_cool = randf_range(COOL.x, COOL.y)
	_go(State.SINKING)

func _miss() -> void:
	prey = null
	_cool = randf_range(COOL.x, COOL.y)
	_go(State.SINKING)

## Lo suelta en el aire: cae al agua (o a la isla).
func _let_go() -> void:
	if is_instance_valid(prey) and prey.carrier == self:
		prey.add_mood(VillagerMood.MOOD_KRAKEN, "Lo agarró el kraken")
		prey._launch(Vector2(0, -60.0), false)
	prey = null

# ---- Lastimarlo ----
## Le pegaron en at (la pistola, el rayo) o explotó algo cerca (radius): suelta al que tiene y se va por
## un buen rato. true si había un kraken ahí.
static func hurt_near(tree: SceneTree, at: Vector2, radius: float) -> bool:
	for k: Kraken in tree.get_nodes_in_group("kraken"):
		if k.is_hit(at, radius):
			k.hurt()
			return true
	return false

func is_hit(at: Vector2, radius: float) -> bool:
	if state == State.HIDDEN or state == State.SINKING or _up < 0.3:
		return false
	if at.distance_to(spot + Vector2(0, -8.0)) <= 26.0 + radius:
		return true
	for p in _curve(spot, _tip, _side):
		if p.distance_to(at) <= 9.0 + radius:
			return true
	return false

func hurt() -> void:
	_let_go()
	_splash(spot + Vector2(0, -20), 22, Color(0.25, 0.1, 0.35))   # Tinta
	_go(State.SINKING)
	_cool = HURT_COOL
	Game.announce("¡El kraken se fue lastimado!", UiStyle.C_KRAKEN)

# ---- Dibujo ----
## El tentáculo, de base a tip: sale para arriba y se dobla.
static func _curve(base: Vector2, tip: Vector2, side: float) -> PackedVector2Array:
	var mid := base.lerp(tip, 0.45) + Vector2(-side * 30.0, -22.0)
	var pts := PackedVector2Array()
	for i in STEPS + 1:
		var u := float(i) / STEPS
		pts.append(base.lerp(mid, u).lerp(mid.lerp(tip, u), u))
	return pts

func _draw() -> void:
	if state == State.HIDDEN or _up <= 0.01:
		return
	paint(self, spot, _up, World.anim_time, _side)
	var arm := _curve(spot + Vector2(_side * 8.0, 0), _tip, _side)
	_paint_arm(self, arm, 10.0, _side)
	if state == State.HOLDING or state == State.DRAGGING:
		# La punta lo envuelve: dos vueltas por delante del cuerpo
		for i in 2:
			var y := 2.0 + i * 11.0
			var loop := PackedVector2Array()
			for j in 9:
				var a := PI * j / 8.0
				loop.append(_tip + Vector2(cos(a) * 13.0 * _side, y - 6.0 + sin(a) * 5.0))
			draw_polyline(loop, C_INK, 8.6, true)
			draw_polyline(loop, C_SKIN.lightened(0.06), 6.0, true)
	_paint_foam(self, spot, _up, World.anim_time)

## La cabeza, asomando, y los tentáculos que se mueven alrededor (también para la tienda). up: 0..1.
static func paint(ci: CanvasItem, at: Vector2, up: float, t: float, side: float) -> void:
	for i in ARMS:
		var s := -side if i % 2 == 0 else side
		var x := s * (30.0 + i * 11.0)
		var sway := sin(t * 2.6 + i * 2.1) * 13.0
		var base := at + Vector2(x, 2.0 - i * 2.0)
		_paint_arm(ci, _curve(base, base + Vector2(s * 12.0 + sway, (-46.0 - i * 7.0) * up), s), 7.5 - i, s)
	# La cabeza: un domo que asoma, con dos ojos amarillos
	var h := 30.0 * up
	var dome := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		dome.append(at + Vector2(cos(a) * 23.0, 4.0 + sin(a) * h))
	ci.draw_colored_polygon(dome, C_SKIN)
	ci.draw_polyline(dome, C_INK, 2.2, true)
	for p: Vector3 in [Vector3(-9, 0.86, 2.6), Vector3(3, 0.93, 1.9), Vector3(11, 0.8, 2.3)]:
		ci.draw_circle(at + Vector2(p.x, 5.0 - h * p.y + 3.0), p.z * up, C_SKIN.darkened(0.2), true, -1.0, true)
	for s: float in [-1.0, 1.0]:
		var eye := at + Vector2(s * 9.5, 4.0 - h * 0.42)
		ci.draw_circle(eye, 5.6 * up, C_INK, true, -1.0, true)
		ci.draw_circle(eye, 4.5 * up, Color(1.0, 0.86, 0.3), true, -1.0, true)
		ci.draw_line(eye - Vector2(0, 3.2 * up), eye + Vector2(0, 3.2 * up), C_INK, 2.0, true)
		ci.draw_line(eye + Vector2(s * 6.5, -7.0 * up), eye + Vector2(-s * 4.0, -4.0 * up), C_INK, 2.4, true)   # Enojado

## La espuma alrededor de donde sale (tapa la base).
static func _paint_foam(ci: CanvasItem, at: Vector2, up: float, t: float) -> void:
	for i in 11:
		var x := -62.0 + i * 12.4
		var y := 5.0 + sin(i * 1.9 + t * 4.0) * 1.5
		ci.draw_line(at + Vector2(x - 6.0, y), at + Vector2(x + 6.0, y), Color(1, 1, 1, 0.75 * up), 3.0, true)

static func _paint_arm(ci: CanvasItem, pts: PackedVector2Array, width: float, side: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in pts.size():
		var d := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized().orthogonal()
		var w := lerpf(width, 3.0, float(i) / (pts.size() - 1))
		left.append(pts[i] + d * w)
		right.append(pts[i] - d * w)
	# De a tramos (y con bolitas en las uniones): así no importa cuánto se doble
	for pass_i in 2:
		var grow := 1.3 if pass_i == 0 else 0.0
		var col := C_INK if pass_i == 0 else C_SKIN
		for i in pts.size() - 1:
			var w := lerpf(width, 3.0, float(i) / (pts.size() - 1))
			ci.draw_line(pts[i], pts[i + 1], col, (w + grow) * 2.0, true)
			ci.draw_circle(pts[i], w + grow, col, true, -1.0, true)
		ci.draw_circle(pts[-1], 3.0 + grow, col, true, -1.0, true)
	var inner := left if side > 0.0 else right
	for i in range(1, pts.size() - 1, 2):   # Las ventosas, del lado de adentro
		var w := lerpf(width, 3.0, float(i) / (pts.size() - 1))
		ci.draw_circle(pts[i].lerp(inner[i], 0.55), w * 0.34, C_BELLY, true, -1.0, true)

func _splash(at: Vector2, amount: int, color := Color(0.85, 0.95, 1.0)) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = 0.7
	p.direction = Vector2.UP
	p.spread = 55.0
	p.initial_velocity_min = 90.0
	p.initial_velocity_max = 260.0
	p.gravity = Vector2(0, 700)
	p.scale_amount_min = 2.5
	p.scale_amount_max = 5.0
	p.color = color
	p.z_index = 15
	get_parent().add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

# ---- Sonido ----
## Un gruñido grave y burbujeante, que sube y baja.
static func _make_groan() -> AudioStreamWAV:
	var rate := 22050
	var dur := 1.5
	var n := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var phase := 0.0
	var low := 0.0
	for i in n:
		var t := float(i) / rate
		var f := 62.0 + 26.0 * sin(t / dur * PI) + 5.0 * sin(t * 40.0)
		phase += TAU * f / rate
		low = lerpf(low, randf_range(-1.0, 1.0), 0.05)
		var saw := fposmod(phase / TAU, 1.0) * 2.0 - 1.0
		buf[i] = (saw * 0.22 + sin(phase) * 0.4 + low * 1.2) * sin(t / dur * PI)
	return Synth.wav(buf, rate, 0.9)
