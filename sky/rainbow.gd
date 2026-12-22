class_name Rainbow
extends Node2D
## El arcoíris que sale cuando para el diluvio (si es de día): aparece de a poco detrás de las
## nubes, se queda un rato y se va. Lo pone Sky, entre las estrellas y las nubes.

const SHOW_TIME := 35.0
const FADE := 5.0                 # Lo que tarda en aparecer y en irse
const RAINED := 0.6               # Llovió en serio si la lluvia pasó de esto...
const CLEARED := 0.15             # ...y paró cuando baja de esto
const DAY_MAX := 0.45             # Con más noche que esto no hay arcoíris
const ALPHA := 0.5
const RADIUS := 370.0             # La banda de afuera
const BAND := 9.0
const COLORS: Array[Color] = [Color(1.0, 0.25, 0.25), Color(1.0, 0.6, 0.15), Color(1.0, 0.92, 0.2), Color(0.3, 0.85, 0.35),
		Color(0.2, 0.7, 1.0), Color(0.35, 0.4, 0.95), Color(0.65, 0.35, 0.9)]

var sky: Node
var _rained := false
var _t := INF                     # Desde que salió (INF: no hay)

func _process(dt: float) -> void:
	if Storm.rain >= RAINED:
		_rained = true
		_t = INF
		queue_redraw()
	elif _rained and Storm.rain <= CLEARED:
		_rained = false
		if sky.night <= DAY_MAX:
			_t = 0.0
	if _t < INF:
		_t += dt
		if _t >= SHOW_TIME:
			_t = INF
		queue_redraw()

## Cuánto se ve ahora (0..1).
func strength() -> float:
	if _t >= SHOW_TIME:
		return 0.0
	return smoothstep(0.0, FADE, _t) * (1.0 - smoothstep(SHOW_TIME - FADE, SHOW_TIME, _t)) \
			* (1.0 - smoothstep(DAY_MAX, DAY_MAX + 0.2, sky.night))

func _draw() -> void:
	var k := strength()
	if k <= 0.0:
		return
	# El centro, abajo del horizonte: lo que queda abajo lo tapa el mar
	var center := Vector2(get_viewport_rect().size.x * 0.36, sky.horizon_y + 40.0)
	for i in COLORS.size():
		draw_arc(center, RADIUS - i * BAND, PI, TAU, 72, Color(COLORS[i], ALPHA * k), BAND + 0.5, true)
