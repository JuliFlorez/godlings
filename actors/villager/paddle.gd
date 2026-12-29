extends Node2D
class_name Paddle
## El remo del que va en la canoa (ver VillagerCanoe). Dónde y cómo lo pone RigIdle (paddle). Se dibuja
## en px de la imagen del aldeano, a lo largo de +x: la mano lo agarra en el 0.

const BUTT := -170.0
const BLADE := Vector2(240, 420)
const C_WOOD := Color(0.66, 0.45, 0.24)
const C_LINE := Color(0.16, 0.1, 0.06)

func _draw() -> void:
	draw_line(Vector2(BUTT, 0), Vector2(BLADE.x, 0), C_LINE, 40.0, true)
	draw_line(Vector2(BUTT + 8.0, 0), Vector2(BLADE.x, 0), C_WOOD, 26.0, true)
	var pts := PackedVector2Array([Vector2(BLADE.x - 30.0, -14), Vector2(BLADE.x + 50.0, -55), Vector2(BLADE.y - 30.0, -50),
			Vector2(BLADE.y, 0), Vector2(BLADE.y - 30.0, 50), Vector2(BLADE.x + 50.0, 55), Vector2(BLADE.x - 30.0, 14)])
	draw_colored_polygon(pts, C_WOOD.lightened(0.1))
	pts.append(pts[0])
	draw_polyline(pts, C_LINE, 10.0, true)
