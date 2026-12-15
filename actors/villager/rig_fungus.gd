extends Node2D
class_name RigFungus
## Hongos que le crecen en la cabeza con la espora zombi (ver Villager.spore_look), en px de
## villager.png relativos al pivote del hueso Head: hongos de sombrerito que van brotando en el
## pelo y, ya casi zombi, tallos de cordyceps anaranjados con la punta engrosada y llena de
## puntitos. Brotando, le sale de la coronilla un tallo enorme con una bola de esporas que se
## hincha y late cada vez más rápido hasta reventar (y queda abierta). Cada aldeano los tiene en
## otro lugar (layout_seed). Se dibuja con el material del rig (ver waterline.gdshader): se corta
## en la línea del agua, se carboniza y se hace cenizas con el cuerpo.
const DOME_C := Vector2(-15, -262)     # Centro de la cabeza...
const DOME_R := Vector2(300, 225)      # ...y radios hasta el borde del pelo
const INK := Color(0.28, 0.13, 0.06)   # Contorno (como el del dibujo)
const LINE := 9.0
const CAP := Color(0.86, 0.6, 0.3)     # Sombrerito...
const CAP_SPOT := Color(0.97, 0.92, 0.78)
const STEM := Color(0.95, 0.9, 0.76)   # ...y pie
const CLUB := Color(0.95, 0.52, 0.16)  # Cordyceps: el tallo anaranjado...
const CLUB_TIP := Color(1.0, 0.7, 0.32)   # ...la punta más clara...
const CLUB_DOT := Color(0.5, 0.24, 0.08)  # ...y llena de puntitos
const CLUB_W := 22.0
const BULB := Color(0.84, 0.6, 0.3)    # La bola de esporas del brote...
const BULB_OPEN := Color(0.36, 0.18, 0.08)   # ...y abierta, después de reventar
const GROW := 0.12                     # Lo que tarda cada uno en crecer (en espora)
const CAP_SPOTS := [-1.1, -0.7, -0.3, 0.15, 0.55, 0.95]   # Dónde salen (ángulo desde arriba)...
const CAP_WHEN := [0.16, 0.26, 0.36, 0.46, 0.56, 0.68]    # ...y cuándo (en espora)
const CLUBS := 4
const CLUB_WHEN := 0.46                # El primer tallo, y uno más cada CLUB_GAP
const CLUB_GAP := 0.11
const STALK_ANGLE := 0.12              # El tallo del brote: casi en la coronilla...
const STALK_LEN := 430.0               # ...así de largo...
const STALK_W := 34.0
const STALK_BEND := 0.12
const BULB_R := 74.0                   # ...y la bola de la punta

var layout_seed := 0:
	set(v):
		layout_seed = v
		_layout()
var amount := 0.0    # Lo que lo domina la espora (0..1)
var bloom := 0.0     # Lo que creció el tallo del brote (0..1)
var burst := false   # Ya reventó
var _caps: Array[Vector4] = []    # Ángulo, tamaño, cuándo sale, (sin usar)
var _clubs: Array[Vector4] = []   # Ángulo, largo, cuándo sale, curva
var _t := 0.0

func _ready() -> void:
	if _caps.is_empty():
		_layout()

## Para la foto del carnet: los mismos hongos que el aldeano.
func copy_from(o: RigFungus) -> void:
	if o.layout_seed != layout_seed:
		layout_seed = o.layout_seed
	amount = o.amount
	bloom = o.bloom
	burst = o.burst

func _layout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout_seed
	_caps.clear()
	_clubs.clear()
	var order := range(CAP_SPOTS.size())
	for i in range(order.size() - 1, 0, -1):   # Barajados: cada uno los tiene en otro orden
		var j := rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	for i in order.size():
		var a: float = CAP_SPOTS[order[i]]
		var when: float = CAP_WHEN[i]
		_caps.append(Vector4(a + rng.randf_range(-0.12, 0.12), rng.randf_range(44.0, 70.0), when, 0.0))
	for i in CLUBS:
		_clubs.append(Vector4(rng.randf_range(-0.95, 0.95), rng.randf_range(150.0, 240.0),
				CLUB_WHEN + i * CLUB_GAP, rng.randf_range(-0.5, 0.5)))

func _process(dt: float) -> void:
	visible = amount > 0.01 or bloom > 0.0
	if visible:
		_t += dt
		queue_redraw()

func _draw() -> void:
	# Los tallos primero: los hongos tapan donde salen
	for c in _clubs:
		var g := _grow(c.z)
		if g > 0.0:
			var sway := sin(_t * 1.4 + c.w * 5.0) * 0.08
			_club(_on_dome(c.x, 0.9), c.x, c.y * g, CLUB_W * (0.4 + 0.6 * g), c.w + sway)
	for cap in _caps:
		var g := _grow(cap.z)
		if g > 0.0:
			_cap(_on_dome(cap.x, 0.92), cap.x, cap.y * _pop(g))
	if bloom > 0.0:
		_stalk()

## Cuánto creció uno que sale con la espora en at (0..1).
func _grow(at: float) -> float:
	return clampf((amount - at) / GROW, 0.0, 1.0)

## Un punto del borde del pelo (a: ángulo desde arriba; k: 1 el borde, menos más adentro).
func _on_dome(a: float, k: float) -> Vector2:
	return DOME_C + Vector2(sin(a) * DOME_R.x, -cos(a) * DOME_R.y) * k

## Para dónde crece lo que sale del borde del pelo en a: casi derecho para afuera.
func _tilt(a: float) -> float:
	return atan2(sin(a) * DOME_R.y, cos(a) * DOME_R.x) * 0.8

## Pasa un poco de largo y vuelve (el hongo que brota de golpe).
static func _pop(t: float) -> float:
	const C := 1.70158
	return 1.0 + (C + 1.0) * pow(t - 1.0, 3.0) + C * pow(t - 1.0, 2.0)

## Relleno con contorno.
func _outlined(poly: PackedVector2Array, col: Color) -> void:
	draw_colored_polygon(poly, col)
	var closed := poly.duplicate()
	closed.append(poly[0])
	draw_polyline(closed, INK, LINE, true)

## Hongo de sombrerito parado en base, inclinado para afuera desde a, de tamaño s.
func _cap(base: Vector2, a: float, s: float) -> void:
	if s < 4.0:
		return
	draw_set_transform(base, _tilt(a))
	var h := s * 1.1   # Alto del pie...
	var w := s * 0.38  # ...y ancho
	_outlined(PackedVector2Array([Vector2(-w * 0.5, 0.0), Vector2(w * 0.5, 0.0), Vector2(w * 0.4, -h),
			Vector2(-w * 0.4, -h)]), STEM)
	# El sombrerito: media cúpula con el borde de abajo apenas curvo
	var cap := PackedVector2Array()
	for i in 13:
		var t := PI + PI * i / 12.0
		cap.append(Vector2(cos(t) * s, -h + sin(t) * s * 0.7))
	cap.append(Vector2(s * 0.5, -h + s * 0.14))
	cap.append(Vector2(-s * 0.5, -h + s * 0.14))
	_outlined(cap, CAP)
	for sp: Vector3 in [Vector3(-0.42, -0.4, 0.15), Vector3(0.16, -0.5, 0.12), Vector3(0.5, -0.22, 0.1)]:
		draw_circle(Vector2(sp.x * s, -h + sp.y * s), sp.z * s, CAP_SPOT, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

## Tallo de cordyceps: sale de base para afuera desde a, largo length, se curva (curve) y
## termina en una punta engrosada llena de puntitos.
func _club(base: Vector2, a: float, length: float, w: float, curve: float) -> void:
	if length < 6.0:
		return
	draw_set_transform(base, _tilt(a))
	var pts := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		pts.append(Vector2(curve * length * u * u * 0.5, -length * u))
	var tip := pts.slice(5)
	# Primero el contorno de todo, después el tallo y la punta encima
	draw_polyline(pts, INK, w + LINE * 2.0, true)
	draw_polyline(tip, INK, w * 1.7 + LINE * 2.0, true)
	draw_circle(pts[8], w * 0.85 + LINE, INK, true, -1.0, true)
	draw_polyline(pts, CLUB, w, true)
	draw_polyline(tip, CLUB_TIP, w * 1.7, true)
	draw_circle(pts[8], w * 0.85, CLUB_TIP, true, -1.0, true)
	for i in range(5, 9):
		draw_circle(pts[i] + Vector2(w * 0.35 * (1.0 if i % 2 == 0 else -1.0), 0.0), w * 0.16, CLUB_DOT, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

## Lo largo que está el tallo del brote: sale rápido y después crece despacio.
func _stalk_len() -> float:
	return STALK_LEN * ease(clampf(bloom, 0.0, 1.0), 0.5)

## La punta del tallo del brote (donde está la bola), en coords del hueso de la cabeza.
func stalk_tip() -> Vector2:
	var length := _stalk_len()
	return _on_dome(STALK_ANGLE, 0.85) + Vector2(STALK_BEND * length, -length).rotated(_tilt(STALK_ANGLE))

## El tallo del brote con la bola de esporas en la punta, que se hincha y late cada vez más
## rápido; al reventar queda abierta, con los pedazos para afuera.
func _stalk() -> void:
	var length := _stalk_len()
	if length < 6.0:
		return
	draw_set_transform(_on_dome(STALK_ANGLE, 0.85), _tilt(STALK_ANGLE))
	var bend := STALK_BEND + (0.0 if burst else sin(_t * 1.1) * 0.05)
	var pts := PackedVector2Array()
	for i in 11:
		var u := i / 10.0
		pts.append(Vector2(bend * length * u * u, -length * u))
	var w := STALK_W * (0.5 + 0.5 * minf(1.0, bloom * 2.0))
	draw_polyline(pts, INK, w + LINE * 2.0, true)
	draw_polyline(pts, CLUB, w, true)
	var top := pts[10]
	var r := BULB_R * smoothstep(0.15, 0.7, bloom)
	if not burst:
		r *= 1.0 + 0.08 * sin(_t * lerpf(3.0, 16.0, bloom)) * bloom
	if r > 3.0:
		draw_circle(top, r + LINE, INK, true, -1.0, true)
		if not burst:
			draw_circle(top, r, BULB, true, -1.0, true)
			for i in 7:
				var d := Vector2.from_angle(TAU * i / 7.0 + 0.4) * r * 0.6
				draw_circle(top + d, r * 0.12, CLUB_DOT, true, -1.0, true)
		else:
			# Abierta: los pedazos de la bola para afuera y el hueco oscuro
			for i in 6:
				var d := Vector2.from_angle(TAU * i / 6.0)
				var side := d.orthogonal() * r * 0.3
				var petal := PackedVector2Array([top + d * r * 0.5 + side, top + d * r * 1.35, top + d * r * 0.5 - side])
				draw_colored_polygon(petal, BULB)
			draw_circle(top, r, BULB, true, -1.0, true)
			draw_circle(top, r * 0.7, BULB_OPEN, true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
