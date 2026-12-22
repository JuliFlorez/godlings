class_name Fireflies
extends Node2D
## Las luciérnagas de la noche: revolotean cerca de las palmeras, los arbustos y las flores (o por
## cualquier lado de la isla) prendiéndose y apagándose. Con el diluvio no salen.
## Brillan solas: no las oscurece el tinte de la noche.

const COUNT := 18
const NIGHT_FROM := 0.65          # Con esta noche empiezan a verse...
const NIGHT_FULL := 0.92          # ...y con esta, del todo
const NEAR_PLANT := 0.65          # Cuántas andan junto a una planta, si hay
const WANDER := Vector2(34.0, 16.0)
const C_LIGHT := Color(0.86, 1.0, 0.42)

var world: World
var _homes: Array[Vector2] = []
var _phase: Array[float] = []
var _t := 0.0

func _ready() -> void:
	z_index = 6
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat

## Cuánto se ven (0..1) con esa noche y esa lluvia.
static func glow(night: float, rain: float) -> float:
	return smoothstep(NIGHT_FROM, NIGHT_FULL, night) * (1.0 - smoothstep(0.0, 0.5, rain))

func _process(dt: float) -> void:
	_t += dt
	var k := glow(world.get_node("Sky").night, Storm.rain)
	if k <= 0.0:
		if not _homes.is_empty():
			_homes.clear()
			queue_redraw()
		return
	if _homes.is_empty():
		_settle()
	queue_redraw()

## Cada noche se reparten de nuevo (la isla pudo cambiar).
func _settle() -> void:
	if world.island_poly_global.size() < 3:
		return
	var plants: Array[Vector2] = []
	for c in world.props.get_children():
		var d := c as Decoration
		if d and d.kind in ["palm", "berries", "flowers"]:
			plants.append(d.global_position + Vector2(0, Decoration.LIFT))
	_phase.clear()
	for i in COUNT:
		if not plants.is_empty() and randf() < NEAR_PLANT:
			_homes.append(plants.pick_random() + Vector2(randf_range(-30.0, 30.0), randf_range(-10.0, 10.0)))
		else:
			_homes.append(world._island_point())
		_phase.append(randf() * TAU)

func _draw() -> void:
	if _homes.is_empty():
		return
	var k := glow(world.get_node("Sky").night, Storm.rain)
	var b := Batch.new()
	for i in _homes.size():
		var p := _phase[i]
		var at := _homes[i] + Vector2(sin(_t * 0.37 + p) + 0.5 * sin(_t * 0.93 + p * 3.0), sin(_t * 0.53 + p * 2.0)) * WANDER \
				+ Vector2(0, -28.0 - 14.0 * sin(_t * 0.21 + p * 5.0))
		var blink := 0.15 + 0.85 * pow(maxf(0.0, sin(_t * (1.1 + fposmod(p, 0.9)) + p * 7.0)), 2.0)
		var a := k * blink
		b.ellipse(at, 6.0, 6.0, Color(C_LIGHT, 0.12 * a), 8)
		b.ellipse(at, 3.0, 3.0, Color(C_LIGHT, 0.3 * a), 8)
		b.ellipse(at, 1.4, 1.4, Color(C_LIGHT, a), 6)
	b.draw(self)
