class_name Mist
extends Node2D
## La niebla del amanecer: unos bancos blancos y suaves sobre el mar y la isla, que se forman al
## final de la noche, se quedan cuando sale el sol y se van levantando. Se van corriendo despacio.

const NIGHT_LEAD := 25.0          # Empieza a formarse estos segundos antes de que amanezca...
const DAY_STAYS := 15.0           # ...de día se queda así este rato...
const DAY_GONE := 55.0            # ...y a esta hora ya no queda nada
const ALPHA := 0.55
const BANKS := 11
const DRIFT := 7.0                # px/s
const TOP := -14.0                # Entre dónde andan, respecto al horizonte
const BOTTOM := 190.0

var sky: Node
var _banks: Array[Dictionary] = []   # {x, y, size, speed}
var _puff: GradientTexture2D
var _amount := 0.0

func _ready() -> void:
	z_index = 5
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
	_puff = GradientTexture2D.new()
	_puff.gradient = g
	_puff.fill = GradientTexture2D.FILL_RADIAL
	_puff.fill_from = Vector2(0.5, 0.5)
	_puff.fill_to = Vector2(1.0, 0.5)
	_puff.width = 128
	_puff.height = 128
	for i in BANKS:
		_banks.append({"x": randf(), "y": lerpf(TOP, BOTTOM, (i + randf()) / BANKS),
				"size": Vector2(randf_range(260.0, 460.0), randf_range(44.0, 80.0)), "speed": randf_range(0.6, 1.4)})

## Cuánta niebla hay (0..1) a esa hora: clock son los segundos desde que salió el sol (o la luna,
## con is_night, en una noche de night_length).
static func amount(is_night: bool, clock: float, night_length: float) -> float:
	if is_night:
		return smoothstep(night_length - NIGHT_LEAD, night_length, clock)
	return 1.0 - smoothstep(DAY_STAYS, DAY_GONE, clock)

func _process(dt: float) -> void:
	var want := amount(sky.is_night, sky.clock, sky.NIGHT_LENGTH) if sky.running else 0.0
	var before := _amount
	_amount = move_toward(_amount, want, dt * 0.25)   # Adelantando el sol no aparece de golpe
	if _amount <= 0.0:
		if before > 0.0:
			queue_redraw()
		return
	for b in _banks:
		b.x = fposmod(b.x + DRIFT * b.speed * dt / _span(), 1.0)
	queue_redraw()

## Lo ancho por donde pasan: la pantalla y un poco más a cada lado.
func _span() -> float:
	return get_viewport_rect().size.x * 1.8

func _draw() -> void:
	if _amount <= 0.0:
		return
	var width := get_viewport_rect().size.x
	for b in _banks:
		var size: Vector2 = b.size
		var at := Vector2(-width * 0.4 + b.x * _span(), sky.horizon_y + b.y)
		draw_texture_rect(_puff, Rect2(at - size * 0.5, size), false, Color(1, 1, 1, ALPHA * _amount))
