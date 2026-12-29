extends Power
class_name Gust
## Ráfaga de viento: se desbloquea en la tienda; se saca desde el HUD o con su tecla (Esc o click derecho
## la guardan). Cada click sopla una ráfaga a lo ancho de la isla, desde el mouse para el lado que marca la
## flecha (el borde que le queda más cerca). Empuja a los que agarra, que se tambalean para ese lado (y los
## que llegan al borde se caen al agua, ver Villager.get_shoved), corre las canoas y a los que flotan, y
## a las chozas les vuela la paja: hay que volver a techarlas (ver Hut.unroof).

const COOLDOWN := 2.5
const SPEED := 850.0             # A lo que avanza el frente (px/s)
const RANGE := 430.0             # Hasta dónde llega...
const BEHIND := 70.0             # ...y desde dónde arranca, atrás del mouse
const BAND := 62.0               # Medio alto de la franja que agarra
const PUSH := Vector2(440.0, 230.0)      # Con qué fuerza empuja, de cerca y en la punta (px/s)...
const PUSH_TIME := 0.42          # ...durante esto
const ROOF_RANGE := 300.0        # A las chozas les vuela la paja hasta acá
const LIFE := 1.3
const FEAR := 6.0
const DRIFT := 90.0              # Lo que corre a los que flotan y a las canoas (px/s)
const C_AIR := Color(0.93, 0.98, 1.0)
const C_OUTLINE := Color(0.06, 0.06, 0.1)

var _cooldown := 0.0
var _gusts: Array[Dictionary] = []   # {at, dir, t, seen: {quién: true}, seed}
static var _wav: AudioStreamWAV

func _init() -> void:
	id = "gust"
	title = "Ráfaga"
	accent = UiStyle.C_GUST
	price = 140
	sacrifices = 3
	tooltip = "Sacar o guardar la ráfaga de viento"
	locked_tooltip = "Desbloqueala en la tienda (%d ofrendas y %d sacrificios)"
	need = "Desbloqueá la ráfaga de viento en la tienda"
	unlocked_text = "¡Ráfaga de viento desbloqueada! Sacala con %s"
	done = "Desbloqueada"
	shop = "Empuja a los que agarra (y capaz que los tira al agua) y les vuela la paja a las chozas: hay que volver a techarlas."
	hint = "Click para soplar hacia donde marca la flecha · click derecho, %s o %s para guardarla."

func _ready() -> void:
	z_index = 30   # Encima de los aldeanos

func _on_armed(_on: bool) -> void:
	queue_redraw()   # Al guardarla, que se borre la flecha

func recharge() -> float:
	return 1.0 - maxf(0.0, _cooldown) / COOLDOWN

func _use(at: Vector2) -> void:
	if _cooldown <= 0.0:
		blow(at, _dir_at(at))

## Para qué lado sopla desde ahí: hacia el borde de la isla que queda más cerca.
func _dir_at(at: Vector2) -> float:
	var poly: Variant = get_parent().get("island_poly_global")
	if not (poly is PackedVector2Array) or (poly as PackedVector2Array).is_empty():
		return 1.0
	var mid := (Wave._left(poly) + Wave._right(poly)) * 0.5
	return 1.0 if at.x >= mid else -1.0

func blow(at: Vector2, dir: float) -> void:
	_cooldown = COOLDOWN
	_gusts.append({"at": at, "dir": dir, "t": 0.0, "seen": {}, "seed": randf() * 10.0})
	if _wav == null:
		_wav = _make_sound()
	var s := AudioStreamPlayer.new()
	s.stream = _wav
	s.volume_db = -7.0
	s.pitch_scale = randf_range(0.92, 1.08)
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)

func _process(dt: float) -> void:
	_cooldown -= dt
	var wind := 0.0
	for g in _gusts:
		g.t += dt
		wind += g.dir * (1.0 - smoothstep(0.3, 1.0, g.t / LIFE))
		_push(g, dt)
	if not _gusts.is_empty():
		_gusts = _gusts.filter(func(g: Dictionary) -> bool: return g.t < LIFE)
		Wind.gust = clampf(wind, -1.0, 1.0) if not _gusts.is_empty() else 0.0   # Las palmeras se doblan
		queue_redraw()
	elif armed:
		queue_redraw()

func _exit_tree() -> void:
	Wind.gust = 0.0

## Hace cuánto que el frente de la ráfaga g pasó por p (negativo: todavía no llegó, o no lo agarra).
static func _passed(g: Dictionary, p: Vector2, reach := RANGE) -> float:
	var along: float = (p.x - g.at.x) * g.dir + BEHIND
	if along < 0.0 or along > reach + BEHIND or absf(p.y - g.at.y) > BAND:
		return -1.0
	return g.t - along / SPEED

func _push(g: Dictionary, dt: float) -> void:
	for node in get_tree().get_nodes_in_group("villager"):
		var v := node as Villager
		if v == null or v.inside or v.dragging or v.falling or v.eaten or v.tornado or v.altar or v.boat or v.is_frozen() \
				or is_instance_valid(v.carrier) or v.is_rising():
			continue
		var ago := _passed(g, v.body_center())
		if g.seen.has(v):   # (Ya lo agarró: que lo siga empujando aunque se corra)
			g.seen[v] += dt
			ago = g.seen[v]
		elif ago < 0.0:
			continue
		if ago > PUSH_TIME:
			continue
		var k := clampf(absf(v.global_position.x - g.at.x) / RANGE, 0.0, 1.0)
		var push := Vector2(g.dir * lerpf(PUSH.x, PUSH.y, k), 0.0)
		if v.in_water:
			v.global_position.x += g.dir * DRIFT * dt
		else:
			v.get_shoved(Vector2.ZERO, push)
		if not g.seen.has(v):
			g.seen[v] = 0.0
			if v.is_alive():
				v.wake_up()
				v.add_fear(FEAR)
			if v.rig:
				v.rig.hit(v.body_center(), push, 0.8)
	for c: Canoe in get_tree().get_nodes_in_group("canoe"):
		var ago := _passed(g, c.spot)
		if ago >= 0.0 and ago < PUSH_TIME and c.state != Canoe.State.SUNK:
			c.rock(g.dir * 9.0 * dt)
			c.spot.x += g.dir * DRIFT * dt
	for h: Hut in get_tree().get_nodes_in_group("hut"):
		if not g.seen.has(h) and _passed(g, h.door() + Vector2(0, -40), ROOF_RANGE) >= 0.0:
			g.seen[h] = 0.0
			h.unroof(g.dir)

# ---- Dibujo ----
func _draw() -> void:
	for g in _gusts:
		_paint_gust(g)
	if not armed:
		return
	var m := get_global_mouse_position()
	var dir := _dir_at(m)
	var ready := _cooldown <= 0.0
	for pass_i in 2:
		var c := C_OUTLINE if pass_i == 0 else Color(accent, 1.0 if ready else 0.4)
		paint_swirl(self, m, 1.0, dir, c, 5.0 if pass_i == 0 else 2.6)

## Tres rayitas de viento con un rulo en la punta (la mira, y el ícono).
static func paint_swirl(ci: CanvasItem, at: Vector2, s: float, dir: float, color: Color, width: float) -> void:
	for i in 3:
		var y := (-9.0 + i * 9.0) * s
		var reach := [12.0, 20.0, 9.0][i] as float * s
		var r := (4.5 if i != 1 else 5.5) * s
		var up := -1.0 if i < 2 else 1.0
		var pts := PackedVector2Array([at + Vector2(-20.0 * s * dir, y)])
		for j in 10:
			var a := j / 9.0 * PI * 1.4
			pts.append(at + Vector2((reach + sin(a) * r) * dir, y + up * (r - cos(a) * r)))
		ci.draw_polyline(pts, color, width, true)

func _paint_gust(g: Dictionary) -> void:
	var fade := smoothstep(0.0, 0.08, g.t) * (1.0 - smoothstep(0.5, 1.0, g.t / LIFE))
	for i in 11:
		var u := fposmod(i * 0.618 + g.seed, 1.0)
		var y: float = g.at.y + lerpf(-BAND, BAND, (i + 0.5) / 11.0)
		var head := minf(g.t * SPEED * lerpf(0.8, 1.1, u), RANGE + BEHIND + 60.0) - BEHIND
		var length := lerpf(90.0, 190.0, u)
		var pts := PackedVector2Array()
		for j in 13:
			var x := maxf(head - length * (1.0 - j / 12.0), -BEHIND)
			pts.append(Vector2(g.at.x + x * g.dir, y + sin(x * 0.03 + i * 1.7 + g.t * 5.0) * 5.0))
		draw_polyline(pts, Color(C_AIR, 0.6 * fade * lerpf(0.5, 1.0, u)), lerpf(1.6, 3.4, u), true)
	for i in 9:   # Hojitas y arena que se lleva
		var u := fposmod(i * 0.377 + g.seed, 1.0)
		var x: float = g.t * SPEED * lerpf(0.35, 0.85, u) - BEHIND
		if x > RANGE + 40.0:
			continue
		var p := Vector2(g.at.x + x * g.dir, g.at.y + lerpf(-BAND, BAND, fposmod(i * 0.71, 1.0)) + sin(g.t * 9.0 + i) * 8.0)
		var d := Vector2.from_angle(g.t * 14.0 + i) * 4.0
		draw_line(p - d, p + d, Color(0.45, 0.66, 0.3, fade) if i % 3 else Color(0.92, 0.78, 0.45, fade), 3.0, true)

# ---- Sonido ----
## Un soplido: ruido que se abre y se cierra, con un silbido.
static func _make_sound() -> AudioStreamWAV:
	var rate := 22050
	var dur := 1.3
	var n := int(rate * dur)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var low := 0.0
	var low2 := 0.0
	var phase := 0.0
	var peak := 0.0
	for i in n:
		var t := float(i) / rate
		var env := minf(1.0, t * 7.0) * pow(1.0 - t / dur, 1.6)
		low = lerpf(low, randf_range(-1.0, 1.0), 0.05 + 0.25 * env)
		low2 = lerpf(low2, low, 0.3)
		phase += TAU * (420.0 + 240.0 * env) / rate
		buf[i] = (low2 * 2.0 + sin(phase) * 0.06) * env
		peak = maxf(peak, absf(buf[i]))
	return Synth.wav(buf, rate, 0.9 / maxf(peak, 0.001))
