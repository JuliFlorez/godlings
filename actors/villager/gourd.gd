extends Node2D
class_name Gourd
## La calabaza de regar (ver VillagerFarm): una calabaza ahuecada con pico. La lleva en la mano de
## adelante; dónde y cómo la pone RigIdle (gourd). Se dibuja en px de la imagen del aldeano, con la
## manija en el 0, colgando para abajo y el pico para adelante (+x). Regando (pouring) cae el agua.

const C_SKIN := Color(0.86, 0.58, 0.22)
const C_SHADE := Color(0.7, 0.42, 0.14)
const C_LINE := Color(0.16, 0.1, 0.06)
const C_WATER := Color(0.62, 0.85, 1.0, 0.9)
const SPOUT := Vector2(150, 45)   # La punta del pico
const FALL := 420.0               # Lo que cae el agua
const DROPS := 9

var pouring := false:
	set(p):
		if p != pouring:
			queue_redraw()
		pouring = p

func _process(_dt: float) -> void:
	if pouring:
		queue_redraw()

func _draw() -> void:
	if pouring:
		# El agua cae derecho, esté como esté inclinada
		var up := get_global_transform().affine_inverse().basis_xform(Vector2.DOWN).normalized()
		var out := up.orthogonal() if up.orthogonal().x > 0.0 else -up.orthogonal()
		for i in DROPS:
			var k := fposmod(World.anim_time * 2.2 + float(i) / DROPS, 1.0)
			var spread := (fposmod(i * 0.37, 1.0) - 0.3) * 90.0
			var at := SPOUT + out * (spread * k + 30.0 * k) + up * FALL * k * k
			draw_line(at, at + up * 34.0, C_WATER, 15.0, true)
	draw_arc(Vector2(0, 30), 42.0, PI, TAU, 12, C_LINE, 20.0, true)   # La manija
	draw_line(Vector2(55, 95), SPOUT, C_LINE, 46.0, true)
	draw_line(Vector2(55, 95), SPOUT, C_SKIN, 28.0, true)
	draw_circle(Vector2(0, 100), 86.0, C_LINE, true, -1.0, true)
	draw_circle(Vector2(0, 100), 74.0, C_SKIN, true, -1.0, true)
	draw_arc(Vector2(0, 100), 55.0, 0.4, 2.4, 14, C_SHADE, 18.0, true)
	draw_circle(Vector2(-24, 72), 15.0, C_SKIN.lightened(0.4), true, -1.0, true)
