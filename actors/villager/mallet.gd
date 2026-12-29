extends Node2D
class_name Mallet
## Lo que lleva en la mano el que construye una choza (ver VillagerBuild): yendo para la obra, un palo
## (pole), y ahí, la maza. Dónde y cómo lo pone RigIdle (mallet). Se dibuja en px de la imagen del
## aldeano, a lo largo de +x: la mano lo agarra en el 0.

const HANDLE := Vector2(-50, 250)
const HEAD := Rect2(200, -85, 100, 170)
const POLE := Vector2(-330, 520)
const C_WOOD := Color(0.6, 0.4, 0.2)
const C_HEAD := Color(0.5, 0.31, 0.15)
const C_CANE := Color(0.86, 0.79, 0.42)
const C_LINE := Color(0.16, 0.1, 0.06)

var pole := false:
	set(p):
		if p != pole:
			queue_redraw()
		pole = p

func _draw() -> void:
	if pole:
		draw_line(Vector2(POLE.x, 0), Vector2(POLE.y, 0), C_LINE, 50.0, true)
		draw_line(Vector2(POLE.x + 8.0, 0), Vector2(POLE.y - 8.0, 0), C_CANE, 34.0, true)
		for i in 5:   # Los nudos
			var x := lerpf(POLE.x, POLE.y, (i + 0.6) / 5.2)
			draw_line(Vector2(x, -17), Vector2(x, 17), C_CANE.darkened(0.35), 9.0, true)
		return
	draw_line(Vector2(HANDLE.x, 0), Vector2(HANDLE.y, 0), C_LINE, 40.0, true)
	draw_line(Vector2(HANDLE.x + 8.0, 0), Vector2(HANDLE.y, 0), C_WOOD, 26.0, true)
	draw_rect(HEAD.grow(8.0), C_LINE)
	draw_rect(HEAD, C_HEAD)
	draw_rect(Rect2(HEAD.position, Vector2(28, HEAD.size.y)), C_HEAD.lightened(0.2))
