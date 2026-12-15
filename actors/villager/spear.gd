extends Node2D
class_name Spear
## La lanza de pescar (ver VillagerFish): un palo con una punta de piedra atada. La lleva en la
## mano de adelante; dónde y cómo la pone RigIdle (spear). Se dibuja en px de la imagen del
## aldeano, a lo largo de +x: la mano la agarra en el 0, la punta queda en TIP. Con un pez
## ensartado (fish), el pez coletea.

const TIP := 560.0                # px de la imagen, de la mano a la punta...
const BUTT := 220.0               # ...y a la otra punta
const WIDTH := 22.0
const C_WOOD := Color(0.6, 0.4, 0.2)
const C_WOOD_DARK := Color(0.42, 0.26, 0.12)
const C_STONE := Color(0.62, 0.62, 0.66)
const C_TIE := Color(0.83, 0.74, 0.5)
const C_LINE := Color(0.16, 0.1, 0.06)
const FISH_AT := TIP - 150.0      # Dónde queda el pez ensartado
const FISH_SIZE := 13.0           # (El pez en px de la imagen: veces Fish.LEN)

var fish := false

func _process(_dt: float) -> void:
	if fish:
		queue_redraw()

func _draw() -> void:
	var w := WIDTH
	var a := Vector2(-BUTT, 0)
	var b := Vector2(TIP - 90.0, 0)
	draw_line(a, b, C_LINE, w + 12.0, true)
	draw_line(a, b, C_WOOD, w, true)
	draw_line(a + Vector2(0, w * 0.25), b + Vector2(0, w * 0.25), C_WOOD_DARK, w * 0.3, true)
	# La punta de piedra, atada
	var point := PackedVector2Array([Vector2(TIP - 120.0, -w * 1.3), Vector2(TIP, 0), Vector2(TIP - 120.0, w * 1.3),
			Vector2(TIP - 140.0, 0)])
	var outline := point.duplicate()
	outline.append(point[0])
	draw_colored_polygon(point, C_STONE)
	draw_polyline(outline, C_LINE, 10.0, true)
	for i in 3:
		var x := TIP - 175.0 + i * 16.0
		draw_line(Vector2(x, -w * 0.75), Vector2(x + 8.0, w * 0.75), C_TIE, 9.0, true)
	if fish:
		var t := World.anim_time * 11.0
		Fish.paint(self, Vector2(FISH_AT, 0), FISH_SIZE, PI * 0.5 + sin(t) * 0.25, sin(t * 1.3))
